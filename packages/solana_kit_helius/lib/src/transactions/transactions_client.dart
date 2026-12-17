import 'package:solana_kit_helius/src/internal/json_rpc_client.dart';
import 'package:solana_kit_helius/src/internal/rest_client.dart';
import 'package:solana_kit_helius/src/transactions/broadcast_transaction.dart';
import 'package:solana_kit_helius/src/transactions/create_smart_transaction.dart';
import 'package:solana_kit_helius/src/transactions/get_compute_units.dart';
import 'package:solana_kit_helius/src/transactions/poll_transaction_confirmation.dart';
import 'package:solana_kit_helius/src/transactions/send_smart_transaction.dart';
import 'package:solana_kit_helius/src/transactions/send_transaction_with_sender.dart';
import 'package:solana_kit_helius/src/transactions/sender.dart';
import 'package:solana_kit_helius/src/types/smart_transaction_types.dart';

/// Client for Helius smart transaction operations.
///
/// Provides methods for creating, sending, broadcasting, and polling
/// smart transactions through Helius infrastructure.
class TransactionsClient {
  /// Creates a [TransactionsClient] with the given [_rpcClient] for standard
  /// RPC calls and [_restClient], which is bound to the Helius Sender base URL
  /// for SWQOS-based transaction submission.
  const TransactionsClient({
    required this._rpcClient,
    required this._restClient,
    required this.senderAccess,
    this.mevProtect = false,
  });

  final JsonRpcClient _rpcClient;
  final RestClient _restClient;

  /// Whether this client can use Sender, resolved once at construction
  /// (upstream v5.0.0 #421). Sender helpers throw its reason when called on
  /// an unavailable client.
  final SenderAccess senderAccess;

  /// The client-level MEV Protect default for Sender helpers.
  final bool mevProtect;

  /// Simulates the transaction to estimate compute units consumed.
  Future<ComputeUnitsEstimate> getComputeUnits(
    CreateSmartTransactionInput input,
  ) => txGetComputeUnits(_rpcClient, input);

  /// Polls `getSignatureStatuses` in a loop until the transaction is confirmed
  /// or the timeout is reached.
  Future<SmartTransactionResult> pollTransactionConfirmation(
    PollTransactionConfirmationRequest request,
  ) => txPollTransactionConfirmation(_rpcClient, request);

  /// Broadcasts a base64-encoded transaction to the sender URL and tracks its
  /// landing, re-checking status once the block height passes the computed
  /// expiry. Throws before submitting when Sender is unavailable on this
  /// client (devnet or invalid `senderUrl`) or when no RPC API key is
  /// configured for confirmation polling.
  Future<String> broadcastTransaction(
    BroadcastTransactionRequest request, {
    BroadcastTransactionOptions options = const BroadcastTransactionOptions(),
  }) => txBroadcastTransaction(
    _rpcClient,
    _restClient,
    request,
    senderAccess: senderAccess,
    mevProtect: mevProtect,
    options: options,
  );

  /// Builds a smart transaction by estimating its compute units and priority
  /// fee, then refreshing the blockhash it should be built against.
  Future<SmartTransaction> createSmartTransaction(
    CreateSmartTransactionInput input,
  ) => txCreateSmartTransaction(_rpcClient, input);

  /// Orchestrates creating, broadcasting, and polling a smart transaction.
  Future<SmartTransactionResult> sendSmartTransaction(
    SendSmartTransactionInput input,
  ) => txSendSmartTransaction(_rpcClient, input);

  /// Sends a transaction via the Helius sender. Throws when Sender is
  /// unavailable on this client (devnet, or no API key and no `senderUrl`).
  Future<String> sendTransactionWithSender(
    BroadcastTransactionRequest request, {
    bool swqosOnly = false,
    bool? mevProtect,
    bool skipPreflight = true,
  }) => txSendTransactionWithSender(
    _restClient,
    request,
    senderAccess: senderAccess,
    swqosOnly: swqosOnly,
    skipPreflight: skipPreflight,
    mevProtect: mevProtect ?? this.mevProtect,
  );
}
