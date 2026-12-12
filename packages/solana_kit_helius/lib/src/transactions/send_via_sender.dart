import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:solana_kit_helius/src/transactions/sender.dart';

/// POSTs a base64 transaction to Sender — the mainnet gateway
/// (`https://mainnet.helius-rpc.com/fast` with the client's API key), or a
/// proxy via [target]'s `url` (upstream v5.0.0 #421).
///
/// `skipPreflight` is a caller-controlled passthrough (Sender no longer
/// requires it to be `true`); it defaults to `true` for backward
/// compatibility. `maxRetries` is fixed at 0. [swqosOnly] adds
/// `swqos_only=true`, [mevProtect] adds `mev-protect=true`.
Future<String> sendViaSender(
  String transaction, {
  required SenderTarget target,
  bool swqosOnly = false,
  bool skipPreflight = true,
  bool mevProtect = false,
  http.Client? client,
}) async {
  final fastUrl = senderFastUrl(
    apiKey: target.apiKey,
    url: target.url,
    swqosOnly: swqosOnly,
    mevProtect: mevProtect,
  );
  final effectiveClient = client ?? http.Client(); // coverage:ignore-line
  final shouldClose = client == null; // coverage:ignore-line

  try {
    final response = await effectiveClient.post(
      Uri.parse(fastUrl),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({
        'jsonrpc': '2.0',
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'method': 'sendTransaction',
        'params': [
          transaction,
          {
            'encoding': 'base64',
            'skipPreflight': skipPreflight,
            'maxRetries': 0,
          },
        ],
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = response.body.length > 200
          ? response.body.substring(0, 200)
          : response.body; // coverage:ignore-line
      throw Exception('Sender HTTP ${response.statusCode}: $message');
    }

    return _readSenderSignature(jsonDecode(response.body));
  } finally {
    if (shouldClose) effectiveClient.close(); // coverage:ignore-line
  }
}

String _readSenderSignature(Object? body) {
  if (body case final String signature) return signature;

  if (body case final Map<String, Object?> response) {
    final error = response['error'];

    if (error != null) throw Exception(jsonEncode(error));

    if (response['result'] case final String signature) return signature;
  }

  throw Exception('Unexpected Sender response: ${jsonEncode(body)}');
}
