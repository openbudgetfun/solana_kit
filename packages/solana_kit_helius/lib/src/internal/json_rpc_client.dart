import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/internal/http_request.dart';
import 'package:solana_kit_helius/src/internal/redact_url.dart';

/// Internal JSON-RPC 2.0 caller for Helius RPC endpoints.
///
/// Sends `POST` requests with a JSON-RPC 2.0 envelope and returns the
/// `result` field on success, or throws a [SolanaError] on failure.
class JsonRpcClient {
  /// Creates a JsonRpcClient for the given RPC URL and HTTP client.
  JsonRpcClient({
    required this.url,
    required this._client,
    this.requireApiKey = false,
  });

  /// Base URL for the JSON-RPC endpoint.
  final String url;
  final http.Client _client;

  /// When true, rejects all RPC calls with
  /// [SolanaErrorCode.heliusApiKeyRequired] before any network request.
  final bool requireApiKey;
  int _nextId = 1;

  /// Throws [SolanaError] with [SolanaErrorCode.heliusApiKeyRequired] when
  /// this client was created without an API key.
  void assertApiKey() {
    if (requireApiKey) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }
  }

  /// Calls a JSON-RPC method with the given [params].
  ///
  /// Returns the `result` field of the response, or throws a [SolanaError]
  /// with [SolanaErrorCode.heliusRpcError] if the response contains an error.
  Future<Object?> call(String method, [Object? params]) async {
    assertApiKey();
    final id = _nextId++;
    final body = jsonEncode({
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      'params': ?params,
    });

    final uri = Uri.parse(url);
    final response = await sendHeliusRequest(
      uri,
      () => _client.post(
        uri,
        headers: {
          'accept': 'application/json',
          'content-type': 'application/json; charset=utf-8',
        },
        body: body,
      ),
    );

    if (response.statusCode != 200) {
      throw createSolanaError(
        SolanaErrorCode.heliusRpcError,
        context: {
          SolanaErrorContextKeys.methodName: method,
          SolanaErrorContextKeys.operation: 'heliusJsonRpc',
          SolanaErrorContextKeys.statusCode: response.statusCode,
          SolanaErrorContextKeys.url: redactUrl(url),
          'message':
              'HTTP ${response.statusCode}: ${response.reasonPhrase ?? 'Unknown error'}',
        },
      );
    }

    final decoded = decodeJsonRedacted(response.body);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException(
        'Invalid JSON-RPC response: expected a JSON object',
      );
    }
    final json = decoded;

    if (json.containsKey('error')) {
      final error = json['error']! as Map<String, Object?>;
      final message = error['message'];
      throw createSolanaError(
        SolanaErrorCode.heliusRpcError,
        context: {
          SolanaErrorContextKeys.methodName: method,
          SolanaErrorContextKeys.operation: 'heliusJsonRpc',
          SolanaErrorContextKeys.url: redactUrl(url),
          'message': message != null
              ? redactUrlCredentials('$message')
              : 'Unknown RPC error',
        },
      );
    }

    return json['result'];
  }
}
