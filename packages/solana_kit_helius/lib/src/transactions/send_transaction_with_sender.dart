import 'package:solana_kit_helius/src/internal/redact_url.dart';
import 'package:solana_kit_helius/src/internal/rest_client.dart';
import 'package:solana_kit_helius/src/transactions/sender.dart';
import 'package:solana_kit_helius/src/types/smart_transaction_types.dart';

/// Sends a transaction via the Helius sender by posting a `sendTransaction`
/// JSON-RPC request with base64 encoding.
///
/// [senderAccess] must be available (mainnet client with an API key, or an
/// HTTPS `senderUrl` proxy — upstream v5.0.0 #421); the check runs before the
/// request, so an unavailable client never spends a round trip. [swqosOnly]
/// routes only through SWQOS (`swqos_only=true`). `skipPreflight` is a
/// caller-controlled passthrough (Sender no longer requires it to be `true`);
/// it defaults to `true` for backward compatibility.
Future<String> txSendTransactionWithSender(
  RestClient restClient,
  BroadcastTransactionRequest request, {
  required SenderAccess senderAccess,
  bool swqosOnly = false,
  bool skipPreflight = true,
  bool mevProtect = false,
}) async {
  // Before sending: a client that can't use Sender must not spend the
  // request (upstream v5.0.0 #421).
  final target = requireSenderTarget(senderAccess);
  final fastUrl = senderFastUrl(
    apiKey: target.apiKey,
    url: target.url,
    swqosOnly: swqosOnly,
    mevProtect: mevProtect,
  );
  final result = await restClient.postUri(
    Uri.parse(fastUrl),
    body: {
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'sendTransaction',
      'params': [
        request.transaction,
        {'encoding': 'base64', 'skipPreflight': skipPreflight, 'maxRetries': 0},
      ],
    },
  );
  return _readSenderSignature(result);
}

String _readSenderSignature(Object? result) {
  if (result case final String signature) return signature;

  if (result case final Map<String, Object?> response) {
    final error = response['error'];

    if (error != null) throw Exception(redactUrlCredentials('$error'));

    if (response['result'] case final String signature) return signature;
  }

  throw Exception(
    'Unexpected Sender response: ${redactUrlCredentials('$result')}',
  );
}
