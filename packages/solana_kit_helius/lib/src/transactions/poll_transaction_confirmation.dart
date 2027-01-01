import 'dart:math' as math;

import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/internal/json_rpc_client.dart';
import 'package:solana_kit_helius/src/types/smart_transaction_types.dart';

/// Polls `getSignatureStatuses` in a loop until the transaction reaches
/// the desired commitment level or the timeout is exceeded.
///
/// Defaults to a 60-second timeout with a 5-second polling interval and
/// `confirmed` commitment level.
///
/// Throws a [SolanaError] with
/// [SolanaErrorCode.heliusTransactionConfirmationTimeout] if the timeout
/// is reached before confirmation. Failed on-chain transactions throw their
/// transaction or instruction [SolanaError] instead of returning success.
Future<SmartTransactionResult> txPollTransactionConfirmation(
  JsonRpcClient rpcClient,
  PollTransactionConfirmationRequest request,
) async {
  final timeoutMs = request.timeoutMs ?? 60000;
  final intervalMs = request.intervalMs ?? 5000;
  final commitment = request.commitment?.toJson() ?? 'confirmed';
  final stopwatch = Stopwatch()..start();
  var lastRead = false;

  while (true) {
    // The status read happens before the deadline check, so a transaction
    // that confirmed (or failed on-chain) during the last wait is reported
    // as such instead of as a timeout (upstream #407).
    final result = await rpcClient.call('getSignatureStatuses', [
      [request.signature],
      {'searchTransactionHistory': true},
    ]);
    final response = result as Map<String, Object?>?;

    if (response != null) {
      final value = response['value'] as List<Object?>?;

      if (value != null && value.isNotEmpty && value[0] != null) {
        final status = value[0]! as Map<String, Object?>;
        final error = status['err'];

        if (error != null) throw getSolanaErrorFromTransactionError(error);

        final confirmationStatus = status['confirmationStatus'] as String?;

        if (confirmationStatus != null) {
          if (confirmationStatus == commitment ||
              confirmationStatus == 'finalized' ||
              (commitment == 'processed' &&
                  confirmationStatus == 'confirmed')) {
            return SmartTransactionResult(
              signature: request.signature,
              confirmationStatus: confirmationStatus,
            );
          }
        }
      }
    }

    // Check the deadline after the status read. The wait stops at the
    // deadline, so the last read lands there rather than up to a full
    // interval past it.
    final remainingMs = timeoutMs - stopwatch.elapsedMilliseconds;

    // A wait capped at the deadline ends it, even if the timer fires early
    // (upstream v5.0.1 #434).
    if (lastRead || remainingMs <= 0) {
      throw SolanaError(SolanaErrorCode.heliusTransactionConfirmationTimeout, {
        'timeoutMs': timeoutMs,
        'signature': request.signature,
      });
    }

    lastRead = remainingMs <= intervalMs;
    await Future<void>.delayed(
      Duration(milliseconds: math.min(intervalMs, remainingMs)),
    );
  }
}
