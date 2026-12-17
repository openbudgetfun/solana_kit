import 'dart:async';
import 'dart:convert';

import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/internal/redact_url.dart';
import 'package:solana_kit_rpc_subscriptions_channel_websocket/solana_kit_rpc_subscriptions_channel_websocket.dart'
    show validateWebSocketUrl;
import 'package:web_socket_channel/web_socket_channel.dart';

/// WebSocket client for Helius real-time subscriptions.
///
/// Provides a streaming interface for subscribing to Solana events through
/// the Helius WebSocket endpoint. Each subscription returns a broadcast
/// [Stream] of notification payloads.
class HeliusWebSocket {
  /// Creates a new [HeliusWebSocket] with the given WebSocket [url].
  HeliusWebSocket({
    required this.url,
    this.allowInsecureWs = false,
    this.allowPrivateHosts = false,
    this.requireApiKey = false,
  });

  /// The Helius WebSocket endpoint URL.
  final String url;

  /// Whether to allow insecure `ws://` URLs.
  ///
  /// Defaults to `false`, which enforces `wss://` URLs. Set to `true` only
  /// for local development and controlled tests.
  final bool allowInsecureWs;

  /// Whether to allow localhost and private or non-public IP literals.
  ///
  /// Defaults to `false`. Enable this only for controlled local development.
  /// Hostnames are not DNS-resolved by this best-effort SSRF protection.
  final bool allowPrivateHosts;

  /// When true, rejects [connect] with [SolanaErrorCode.heliusApiKeyRequired]
  /// before opening a socket.
  final bool requireApiKey;

  WebSocketChannel? _channel;
  // The WebSocket stream subscription is cancelled by close() and _onDone().
  // ignore: cancel_subscriptions
  StreamSubscription<Object?>? _subscription;
  final _controllers = <int, StreamController<Map<String, Object?>>>{};
  final _subscriptionIds = <int, int>{};
  final _subscriptionMethods = <int, String>{};
  // Subscribe request ids whose local subscription was cancelled before the
  // server acknowledged it; the unsubscribe is deferred until the ack names
  // the server-side subscription id.
  final _cancellationsPendingAck = <int>{};
  int _nextId = 1;
  bool _isConnected = false;

  /// Whether the WebSocket connection is currently established.
  bool get isConnected => _isConnected;

  /// Connects to the Helius WebSocket endpoint.
  ///
  /// Must be called before [subscribe]. Throws if the connection fails.
  Future<void> connect() async {
    if (requireApiKey) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }
    if (_isConnected) return;

    final uri = _validateAndNormalizeWebSocketUrl(
      url,
      allowInsecureWs: allowInsecureWs,
      allowPrivateHosts: allowPrivateHosts,
    );

    try {
      final channel = WebSocketChannel.connect(uri);
      await channel.ready;
      _channel = channel;
      _isConnected = true;
      _subscription = channel.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );
    } on Object {
      _channel = null;
      _subscription = null;

      _isConnected = false;
      throw SolanaError(SolanaErrorCode.heliusWebSocketError, {
        'message': 'Failed to connect to ${redactUrl(uri.toString())}.',
      });
    }
  }

  /// Subscribes to a JSON-RPC [method] with the given [params].
  ///
  /// Returns a broadcast [Stream] of notification payloads. The subscription
  /// is automatically unsubscribed when the stream is cancelled.
  ///
  /// Throws a [SolanaError] with [SolanaErrorCode.heliusWebSocketError] if
  /// the WebSocket is not connected.
  Stream<Map<String, Object?>> subscribe(String method, [Object? params]) {
    if (!_isConnected || _channel == null) {
      throw SolanaError(SolanaErrorCode.heliusWebSocketError, {
        'message': 'WebSocket not connected. Call connect() first.',
      });
    }

    final id = _nextId++;
    final controller = StreamController<Map<String, Object?>>.broadcast(
      onCancel: () => _unsubscribe(id),
    );
    _controllers[id] = controller;
    _subscriptionMethods[id] = method;

    _channel!.sink.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': ?params,
      }),
    );

    return controller.stream;
  }

  /// Closes the WebSocket connection and all active subscriptions.
  Future<void> close() async {
    final subscription = _subscription;
    final channel = _channel;

    _subscription = null;
    _channel = null;
    _isConnected = false;

    await subscription?.cancel();
    await channel?.sink.close();
    await _closeControllers();

    _subscriptionIds.clear();
    _subscriptionMethods.clear();
    _cancellationsPendingAck.clear();
    _nextId = 1;
  }

  void _unsubscribe(int requestId) {
    final controller = _controllers.remove(requestId);
    if (controller != null && !controller.isClosed) {
      unawaited(controller.close());
    }

    final subId = _subscriptionIds.remove(requestId);
    if (subId != null) {
      _sendUnsubscribe(subId, _subscriptionMethods.remove(requestId));
      return;
    }
    // The server has not acknowledged the subscribe request yet. Remember the
    // cancellation so the subscription is released as soon as the ack arrives;
    // otherwise the server-side subscription would leak until the socket
    // closes.
    _cancellationsPendingAck.add(requestId);
  }

  void _sendUnsubscribe(int subscriptionId, String? subscribeMethod) {
    final channel = _channel;
    if (channel == null || !_isConnected) return;
    channel.sink.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': _nextId++,
        'method': _unsubscribeMethodFor(subscribeMethod),
        'params': [subscriptionId],
      }),
    );
  }

  void _onMessage(Object? data) {
    if (data is! String) return;

    final json = _tryParseMessage(data);

    if (json == null) return;

    // Subscription confirmation response.
    if (json.containsKey('id') && json.containsKey('result')) {
      final id = json['id'];
      final result = json['result'];

      if (id is int && result is int) {
        if (_cancellationsPendingAck.remove(id)) {
          // The local subscription was cancelled before this ack arrived;
          // release the server-side subscription immediately.
          _sendUnsubscribe(result, _subscriptionMethods.remove(id));
        } else {
          _subscriptionIds[id] = result;
        }
      }

      return;
    }

    // Subscription error response.
    if (json.containsKey('id') && json.containsKey('error')) {
      final id = json['id'];

      if (id is int) {
        // The subscribe failed, so there is no server-side subscription to
        // release for any deferred cancellation of this request.
        _cancellationsPendingAck.remove(id);
        _controllers[id]?.addError(
          SolanaError(SolanaErrorCode.heliusWebSocketError, {
            'message': 'Helius subscription error: ${json['error']}',
          }),
        );
      }

      return;
    }

    // Notification message.
    if (json.containsKey('method') && json.containsKey('params')) {
      final params = json['params'];

      if (params is! Map) return;

      final subscription = params['subscription'] as int?;

      if (subscription == null) return;

      final result = params['result'];

      if (result is! Map) return;

      // The server coalesces identical subscriptions and reuses one
      // server-side subscription id for them, so every local subscription
      // mapped to that id must receive the notification.
      final typedResult = result.cast<String, Object?>();

      for (final entry in _subscriptionIds.entries) {
        if (entry.value == subscription) {
          _controllers[entry.key]?.add(typedResult);
        }
      }
    }
  }

  Map<String, Object?>? _tryParseMessage(String data) {
    try {
      final decoded = jsonDecode(data);

      if (decoded is! Map) {
        _broadcastError(
          SolanaError(SolanaErrorCode.heliusWebSocketError, {
            'message': 'Received non-object WebSocket payload from Helius.',
          }),
        );

        return null;
      }

      return decoded.cast<String, Object?>();
    } on FormatException catch (error) {
      _broadcastError(
        SolanaError(SolanaErrorCode.heliusWebSocketError, {
          'message': 'Failed to decode Helius WebSocket payload: $error',
        }),
      );

      return null;
    }
  }

  // coverage:ignore-start
  void _onError(Object error) {
    _broadcastError(
      SolanaError(SolanaErrorCode.heliusWebSocketError, {
        'message': error.toString(),
      }),
    );
  }

  // coverage:ignore-end
  void _onDone() {
    final subscription = _subscription;
    _channel = null;
    _subscription = null;
    _isConnected = false;
    _subscriptionIds.clear();
    _subscriptionMethods.clear();
    _cancellationsPendingAck.clear();
    _nextId = 1;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    unawaited(_closeControllers());
  }

  void _broadcastError(Object error) {
    for (final controller in _controllers.values) {
      controller.addError(error);
    }
  }

  Future<void> _closeControllers() async {
    final controllers = _controllers.values.toList(growable: false);
    _controllers.clear();

    for (final controller in controllers) {
      await controller.close();
    }
  }
}

String _unsubscribeMethodFor(String? subscribeMethod) {
  if (subscribeMethod == null) return 'unsubscribe';
  const suffix = 'Subscribe';

  if (!subscribeMethod.endsWith(suffix)) return 'unsubscribe';
  return '${subscribeMethod.substring(0, subscribeMethod.length - suffix.length)}Unsubscribe';
}

Uri _validateAndNormalizeWebSocketUrl(
  String url, {
  required bool allowInsecureWs,
  required bool allowPrivateHosts,
}) {
  final parsedUrl = Uri.parse(url);
  return validateWebSocketUrl(
    parsedUrl,
    allowInsecureWs: allowInsecureWs,
    allowPrivateHosts: allowPrivateHosts,
  );
}
