import 'dart:async';

import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/sensitive_string.dart';
import 'package:solana_kit_helius/src/transactions/sender.dart';
import 'package:solana_kit_helius/src/types/enums.dart';
import 'package:solana_kit_rpc_subscriptions/solana_kit_rpc_subscriptions.dart';

/// Configuration for connecting to Helius APIs.
///
/// The [apiKey] is wrapped in a [SensitiveString] to prevent accidental
/// exposure in logs, error messages, or debug output. Use [apiKey] to
/// access the raw value for legitimate API calls.
class HeliusConfig {
  /// Creates a new Helius configuration.
  ///
  /// An [apiKey] is required for all Helius APIs unless [senderUrl] is set to
  /// use a keyless Sender proxy (upstream v5.0.0 #421). Even with a keyless
  /// [senderUrl], non-Sender Helius APIs still require an [apiKey] and reject
  /// calls before any network request.
  ///
  /// The [cluster] defaults to [HeliusCluster.mainnet].
  HeliusConfig({
    String apiKey = '',
    this.cluster = HeliusCluster.mainnet,
    this.mevProtect = false,
    this.parsedEventsUrl,
    this.parsedEventsTimeoutMs,
    this.senderUrl,
    this.subscriptionsFactory = createSolanaRpcSubscriptions,
  }) : _apiKey = SensitiveString(apiKey) {
    final hasKey = apiKey.trim().isNotEmpty;
    final hasSenderProxy = senderUrl != null && senderUrl!.trim().isNotEmpty;
    // Every non-Sender Helius endpoint requires an API key, and Sender itself
    // requires either an API key or a senderUrl proxy. Catch missing
    // credentials here rather than waiting for a 401 from the far end.
    if (!hasKey && !hasSenderProxy) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }
  }

  final SensitiveString _apiKey;

  /// The Helius API key.
  ///
  /// This is the raw key value for use in API calls (or empty when configured
  /// solely with a keyless [senderUrl] proxy). For display purposes, use
  /// [toString] which redacts the key.
  String get apiKey => _apiKey.value;

  /// Whether this configuration carries a non-blank API key.
  bool get hasApiKey => _apiKey.value.trim().isNotEmpty;

  /// The Solana cluster to connect to.
  final HeliusCluster cluster;

  /// Parsed Events base URL override, up to and including `/v1/parsed-events`,
  /// such as a proxy or another Helius host. The method path goes after it and
  /// the API key is added beside any query parameters it already carries.
  ///
  /// Defaults to [parsedEventsBaseUrl]. A devnet [cluster] still makes Parsed
  /// Events methods reject, since Parsed Events is mainnet-only.
  final String? parsedEventsUrl;

  /// Time limit for each Parsed Events request, including reading the
  /// response. A request that runs over throws [TimeoutException].
  ///
  /// Unset or non-positive: no limit. A per-call `timeout` on a Parsed Events
  /// method works alongside this and wins when both are set.
  final int? parsedEventsTimeoutMs;

  /// Sender endpoint override: the Sender helpers POST here instead of the
  /// mainnet gateway, for example a proxy that adds `api-key` server-side
  /// (upstream v5.0.0 #421). Must be an absolute HTTPS URL with a non-empty
  /// host. With it, [apiKey] may be omitted for Sender-only usage; when
  /// present, the API key is still appended. Sender stays mainnet-only.
  final String? senderUrl;

  /// Creates the standard Kit subscriptions client on first use.
  ///
  /// A custom factory receives the authenticated [wsUrl] and must keep it
  /// private. The default opens sockets only when a caller subscribes.
  final RpcSubscriptions Function(String url) subscriptionsFactory;

  /// Whether to route transactions away from validators statistically linked
  /// to sandwich attacks.
  ///
  /// When enabled, `mev-protect=true` is appended to the RPC and Sender URLs,
  /// covering every transaction this client submits. Sender helpers can
  /// override the setting per call.
  final bool mevProtect;

  String _requireApiKey() {
    if (!hasApiKey) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }
    return _apiKey.value;
  }

  /// The Helius RPC URL for JSON-RPC requests (DAS, ZK, priority fees, etc.).
  ///
  /// Throws [SolanaError] with [SolanaErrorCode.heliusApiKeyRequired] when no
  /// [apiKey] is configured.
  String get rpcUrl =>
      'https://${cluster.value}.helius-rpc.com/'
      '?api-key=${Uri.encodeQueryComponent(_requireApiKey())}'
      '${mevProtect ? '&mev-protect=true' : ''}';

  /// The Helius REST API base URL for REST endpoints (webhooks, enhanced, etc.).
  String get restBaseUrl => switch (cluster) {
    HeliusCluster.mainnet => 'https://api-mainnet.helius-rpc.com',
    HeliusCluster.devnet => 'https://api-devnet.helius.xyz',
  };

  /// The Helius REST API base URL with API key as query parameter.
  ///
  /// Throws [SolanaError] with [SolanaErrorCode.heliusApiKeyRequired] when no
  /// [apiKey] is configured.
  String get restUrl =>
      '$restBaseUrl/v0?api-key=${Uri.encodeQueryComponent(_requireApiKey())}';

  /// The Helius WebSocket URL.
  ///
  /// Throws [SolanaError] with [SolanaErrorCode.heliusApiKeyRequired] when no
  /// [apiKey] is configured.
  String get wsUrl =>
      'wss://${cluster.value}.helius-rpc.com/'
      '?api-key=${Uri.encodeQueryComponent(_requireApiKey())}';

  /// The Helius staking API base URL.
  String get stakingBaseUrl => 'https://staking-api.helius.xyz';

  /// The Helius auth API base URL.
  String get authBaseUrl => 'https://auth-api.helius.xyz';

  /// The Helius admin API base URL.
  String get adminBaseUrl => 'https://admin-api.helius.xyz/v0';

  /// The Helius sender base URL: the mainnet gateway `/fast` with the API
  /// key, or the [senderUrl] HTTPS proxy (upstream v5.0.0 #421 — the regional
  /// Sender hosts are closed to new users). Query parameters on [senderUrl]
  /// survive, `api-key` is percent-encoded and appended only when [hasApiKey]
  /// is true, and Sender helpers on a devnet client throw before sending.
  String get senderBaseUrl => senderFastUrl(
    swqosOnly: false,
    mevProtect: mevProtect,
    apiKey: hasApiKey ? apiKey : null,
    url: senderUrl,
  );

  /// The base URL for the mainnet-only Parsed Events REST API.
  String get parsedEventsBaseUrl =>
      'https://mainnet.helius-rpc.com/v1/parsed-events';

  @override
  String toString() =>
      'HeliusConfig(apiKey: ${_apiKey.redacted()}, cluster: $cluster)';
}
