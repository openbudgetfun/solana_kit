import 'dart:async';

import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/helius_client.dart';
import 'package:solana_kit_helius/src/internal/kit_rpc_errors.dart';
import 'package:solana_kit_helius/src/types/enums.dart';
import 'package:solana_kit_keys/solana_kit_keys.dart';
import 'package:solana_kit_rpc/solana_kit_rpc.dart';
import 'package:solana_kit_rpc_api/solana_kit_rpc_api.dart';
import 'package:solana_kit_rpc_spec/solana_kit_rpc_spec.dart';
import 'package:solana_kit_rpc_subscriptions/solana_kit_rpc_subscriptions.dart';
import 'package:solana_kit_rpc_subscriptions_api/solana_kit_rpc_subscriptions_api.dart';
import 'package:solana_kit_rpc_subscriptions_channel_websocket/solana_kit_rpc_subscriptions_channel_websocket.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';
import 'package:solana_kit_transaction_confirmation/solana_kit_transaction_confirmation.dart';

/// Devnet faucet access through the standard Helius RPC clients.
extension HeliusAirdrop on HeliusClient {
  /// Requests a positive [amount] on devnet and returns the signature once
  /// it reaches [commitment]. Cancelling [abortSignal] stops waiting, but
  /// cannot undo a request the faucet has already received.
  Future<Signature> airdrop(
    Address recipient,
    Lamports amount, {
    Commitment commitment = Commitment.confirmed,
    CancellationToken? abortSignal,
  }) async {
    if (!config.hasApiKey) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }
    if (config.cluster != HeliusCluster.devnet) {
      throw StateError('airdrop is devnet-only.');
    }
    final signal = abortSignal ?? CancellationTokenSource().token;
    if (signal.isCancelled) throw const AbortError();
    assertIsAddress(recipient.value);
    assertIsLamports(amount.value);
    if (amount.value == BigInt.zero) {
      throw ArgumentError('An airdrop requires at least one lamport.');
    }

    final request = kitRpc.requestAirdrop(
      recipient,
      amount,
      RequestAirdropConfig(commitment: commitment),
    );
    final subscriptions = getKitRpcSubscriptions();
    try {
      final result = await getAbortableFuture(
        // A separate signal also keeps Kit from coalescing identical faucet
        // requests submitted in the same turn.
        request.send(RpcSendOptions(abortSignal: signal.future)),
        signal,
      );
      final transaction = signature(result);
      await waitForRecentTransactionConfirmationUntilTimeout(
        abortSignal: signal,
        commitment: commitment,
        signature: transaction.value,
        getTimeoutPromise: getTimeoutPromise,
        getRecentSignatureConfirmationPromise: _confirmationStrategy(
          kitRpc,
          subscriptions,
        ),
      );
      return transaction;
    } on Object catch (error, stack) {
      if (signal.isCancelled) throw const AbortError();
      Error.throwWithStackTrace(sanitizeKitError(error, config.apiKey), stack);
    }
  }
}

GetRecentSignatureConfirmationPromise _confirmationStrategy(
  Rpc rpc,
  RpcSubscriptions subscriptions,
) {
  // Kit starts both callbacks concurrently. Read the status only after the
  // listener is attached so a confirmation during setup cannot fall between
  // the one-shot lookup and the first notification.
  final listening = Completer<void>();
  final config = RecentSignatureConfirmationConfig(
    getSignatureStatuses: (signatures, {required abortSignal}) async {
      await getAbortableFuture(listening.future, abortSignal);
      if (abortSignal.isCancelled) throw const AbortError();
      final response = await rpc
          .getSignatureStatuses(signatures.map(Signature.new).toList())
          .send(RpcSendOptions(abortSignal: abortSignal.future));
      final values = response['value'];
      if (values is! List<Object?> || values.length != signatures.length) {
        throw const FormatException('Invalid signature status response.');
      }
      return values.map(_parseStatus).toList();
    },
    onSignatureNotification:
        (
          value, {
          required abortSignal,
          required commitment,
          required onNotification,
        }) async {
          final stream = await subscriptions
              .signatureNotifications(
                Signature(value),
                SignatureNotificationsConfig(commitment: commitment),
              )
              .subscribe(RpcSubscribeOptions(abortSignal: abortSignal));
          final done = stream.forEach((event) {
            switch (event) {
              case {'value': 'receivedSignature'}:
                onNotification(err: null, received: true);
              case {'value': {'err': final error}}:
                onNotification(err: error, received: false);
              default:
                throw const FormatException(
                  'Invalid signature notification.',
                );
            }
          });
          listening.complete();
          await done;
        },
  );
  return createRecentSignatureConfirmationPromiseFactory(config);
}

SignatureStatus? _parseStatus(Object? status) => switch (status) {
  null => null,
  {'err': final error, 'confirmationStatus': final String level} =>
    SignatureStatus(
      err: error,
      confirmationStatus: Commitment.values.byName(level),
    ),
  {'err': final error, 'confirmationStatus': null} => SignatureStatus(
    err: error,
  ),
  _ => throw const FormatException('Invalid signature status.'),
};
