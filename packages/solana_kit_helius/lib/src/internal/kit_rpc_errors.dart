import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/internal/redact_url.dart';
import 'package:solana_kit_rpc_subscriptions/solana_kit_rpc_subscriptions.dart';
import 'package:solana_kit_subscribable/solana_kit_subscribable.dart';

/// Providers can echo the authenticated URL in messages or nested error data.
Object sanitizeKitError(Object error, String apiKey) {
  // FormatException.toString() can omit most of the original response.
  if (error is FormatException && error.source != null) {
    return const FormatException('Invalid RPC response.');
  }
  final details = error is SolanaError
      ? '$error ${error.context}'
      : error.toString();
  if (details.contains(apiKey) ||
      details.contains(Uri.encodeQueryComponent(apiKey)) ||
      redactUrlCredentials(details) != details) {
    return SolanaError(SolanaErrorCode.heliusRpcError, {
      'message': 'Authenticated RPC operation failed.',
    });
  }
  return error;
}

/// Protects both the subscription handshake and subsequent stream errors.
/// Keep Kit's pooling, coalescing, and cancellation on the original transport.
RpcSubscriptions protectSubscriptionErrors(
  RpcSubscriptions subscriptions,
  String apiKey,
) {
  Never fail(Object error, StackTrace stack) =>
      Error.throwWithStackTrace(sanitizeKitError(error, apiKey), stack);

  return RpcSubscriptions(
    api: subscriptions.api,
    transport: (config) async {
      try {
        final streams = await subscriptions.transport(config);
        return NotificationStreams(
          notifications: streams.notifications.handleError(fail),
          errors: streams.errors
              .map(
                (error) =>
                    error == null ? null : sanitizeKitError(error, apiKey),
              )
              .handleError(fail),
        );
      } on Object catch (error, stack) {
        fail(error, stack);
      }
    },
  );
}
