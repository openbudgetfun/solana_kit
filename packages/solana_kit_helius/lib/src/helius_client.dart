import 'package:http/http.dart' as http;
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/admin/admin_client.dart';
import 'package:solana_kit_helius/src/auth/auth_client.dart';
import 'package:solana_kit_helius/src/das/das_client.dart';
import 'package:solana_kit_helius/src/enhanced/enhanced_client.dart';
import 'package:solana_kit_helius/src/helius_config.dart';
import 'package:solana_kit_helius/src/internal/json_rpc_client.dart';
import 'package:solana_kit_helius/src/internal/kit_rpc_errors.dart';
import 'package:solana_kit_helius/src/internal/rest_client.dart';
import 'package:solana_kit_helius/src/parsed_events/parsed_events_client.dart';
import 'package:solana_kit_helius/src/priority_fee/priority_fee_client.dart';
import 'package:solana_kit_helius/src/rpc_v2/rpc_v2_client.dart';
import 'package:solana_kit_helius/src/staking/staking_client.dart';
import 'package:solana_kit_helius/src/transactions/sender.dart';
import 'package:solana_kit_helius/src/transactions/transactions_client.dart';
import 'package:solana_kit_helius/src/types/enums.dart';
import 'package:solana_kit_helius/src/wallet/wallet_client.dart';
import 'package:solana_kit_helius/src/webhooks/webhooks_client.dart';
import 'package:solana_kit_helius/src/websockets/helius_websocket.dart';
import 'package:solana_kit_helius/src/websockets/parsed_streams.dart';
import 'package:solana_kit_helius/src/zk/zk_client.dart';
import 'package:solana_kit_rpc/solana_kit_rpc.dart';
import 'package:solana_kit_rpc_spec/solana_kit_rpc_spec.dart';
import 'package:solana_kit_rpc_subscriptions/solana_kit_rpc_subscriptions.dart';

/// Creates a [HeliusClient] from a [HeliusConfig].
///
/// Optionally pass an [http.Client] via [client] for testability.
HeliusClient createHelius(HeliusConfig config, {http.Client? client}) {
  final effectiveClient = client ?? http.Client();
  final hasApiKey = config.hasApiKey;
  final rpcUrl = hasApiKey
      ? config.rpcUrl
      : 'https://${config.cluster.value}.helius-rpc.com/';
  final wsUrl = hasApiKey
      ? config.wsUrl
      : 'wss://${config.cluster.value}.helius-rpc.com/';
  final rpcClient = JsonRpcClient(
    url: rpcUrl,
    client: effectiveClient,
    requireApiKey: !hasApiKey,
  );
  final restClient = RestClient(
    baseUrl: config.restBaseUrl,
    client: effectiveClient,
    requireApiKey: !hasApiKey,
  );
  // Sender helpers resolve their exact target URI per call via senderAccess +
  // senderFastUrl so devnet rejection, HTTPS enforcement, proxy query
  // preservation, and per-call flag overrides all apply consistently.
  final senderClient = RestClient(
    baseUrl: senderFastUrlDefault,
    client: effectiveClient,
  );

  return HeliusClient._(
    config: config,
    kitRpc: hasApiKey
        ? createSolanaRpc(url: rpcUrl, client: effectiveClient)
        : createSolanaRpcFromTransport(
            (_) => Future<Object?>.error(
              SolanaError(SolanaErrorCode.heliusApiKeyRequired),
            ),
          ),
    das: DasClient(rpcClient: rpcClient),
    priorityFee: PriorityFeeClient(rpcClient: rpcClient),
    rpcV2: RpcV2Client(rpcClient: rpcClient),
    enhanced: EnhancedClient(restClient: restClient, apiKey: config.apiKey),
    parsedEvents: ParsedEventsClient(
      restClient: RestClient(
        baseUrl: config.parsedEventsUrl ?? config.parsedEventsBaseUrl,
        client: effectiveClient,
        requireApiKey: !hasApiKey,
      ),
      apiKey: config.apiKey,
      isMainnet: config.cluster == HeliusCluster.mainnet,
      defaultTimeout: config.parsedEventsTimeoutMs == null
          ? null
          : Duration(milliseconds: config.parsedEventsTimeoutMs!),
    ),
    webhooks: WebhooksClient(restClient: restClient, apiKey: config.apiKey),
    zk: ZkClient(rpcClient: rpcClient),
    transactions: TransactionsClient(
      rpcClient: rpcClient,
      restClient: senderClient,
      senderAccess: resolveSenderAccess(
        apiKey: config.apiKey,
        isDevnet: config.cluster == HeliusCluster.devnet,
        senderUrl: config.senderUrl,
      ),
      mevProtect: config.mevProtect,
    ),
    staking: StakingClient(
      restClient: RestClient(
        baseUrl: config.stakingBaseUrl,
        client: effectiveClient,
        requireApiKey: !hasApiKey,
      ),
      apiKey: config.apiKey,
    ),
    wallet: WalletClient(restClient: restClient, apiKey: config.apiKey),
    websocket: HeliusWebSocket(url: wsUrl, requireApiKey: !hasApiKey),
    parsedStreams: ParsedStreamsClient(
      apiKey: config.apiKey,
      requireApiKey: !hasApiKey,
    ),
    auth: AuthClient(
      restClient: RestClient(
        baseUrl: config.authBaseUrl,
        client: effectiveClient,
        requireApiKey: !hasApiKey,
      ),
      apiKey: config.apiKey,
      client: effectiveClient,
    ),
    admin: AdminClient(
      baseUrl: config.adminBaseUrl,
      apiKey: config.apiKey,
      client: effectiveClient,
    ),
  );
}

/// The main Helius SDK client.
///
/// Provides typed access to all Helius API modules via sub-client objects.
/// Use [createHelius] to construct an instance.
class HeliusClient {
  HeliusClient._({
    required this.config,
    required this.kitRpc,
    required this.das,
    required this.priorityFee,
    required this.rpcV2,
    required this.enhanced,
    required this.parsedEvents,
    required this.webhooks,
    required this.zk,
    required this.transactions,
    required this.staking,
    required this.wallet,
    required this.websocket,
    required this.parsedStreams,
    required this.auth,
    required this.admin,
  });

  /// The configuration used to create this client.
  final HeliusConfig config;

  /// The standard Solana [`Rpc`] client, sharing this client's Helius
  /// transport, API key, and MEV Protect setting.
  ///
  /// Methods return a pending request; call `.send()`. Pass this to helpers
  /// and third-party libraries that expect a standard `Rpc`, such as
  /// `fetchEncodedAccount(helius.kitRpc, address)`.
  final Rpc kitRpc;

  late final RpcSubscriptions _subscriptions = _createSubscriptions();

  /// Returns this client's shared Kit subscriptions on [HeliusConfig.wsUrl].
  ///
  /// Creating the client opens no sockets. Subscribe with a cancellation
  /// token and cancel it to release the subscription.
  RpcSubscriptions getKitRpcSubscriptions() => _subscriptions;

  RpcSubscriptions _createSubscriptions() {
    final url = config.wsUrl;
    try {
      return protectSubscriptionErrors(
        config.subscriptionsFactory(url),
        config.apiKey,
      );
    } on Object {
      // A factory exception can include the authenticated URL.
      throw SolanaError(SolanaErrorCode.heliusWebSocketError, {
        'message': 'Could not initialize RPC subscriptions.',
      });
    }
  }

  /// Digital Asset Standard (DAS) API methods.
  final DasClient das;

  /// Priority fee estimation methods.
  final PriorityFeeClient priorityFee;

  /// Enhanced RPC V2 methods with pagination.
  final RpcV2Client rpcV2;

  /// Enhanced transaction history methods.
  final EnhancedClient enhanced;

  /// Parsed Events REST API methods (mainnet only).
  final ParsedEventsClient parsedEvents;

  /// Webhook management methods.
  final WebhooksClient webhooks;

  /// ZK Compression methods.
  final ZkClient zk;

  /// Smart transaction methods.
  final TransactionsClient transactions;

  /// Staking methods.
  final StakingClient staking;

  /// Wallet API methods.
  final WalletClient wallet;

  /// WebSocket subscription support.
  final HeliusWebSocket websocket;

  /// Parsed Streams WebSocket client.
  final ParsedStreamsClient parsedStreams;

  /// Auth and project management methods.
  final AuthClient auth;

  /// Admin API methods.
  final AdminClient admin;
}
