import 'dart:async';

import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/sensitive_string.dart';
import 'package:solana_kit_helius/src/types/enums.dart';

/// Configuration for connecting to Helius APIs.
///
/// The [apiKey] is wrapped in a [SensitiveString] to prevent accidental
/// exposure in logs, error messages, or debug output. Use [apiKey] to
/// access the raw value for legitimate API calls.
class HeliusConfig {
  /// Creates a new Helius configuration.
  ///
  /// An [apiKey] is required for all Helius operations.
  /// The [cluster] defaults to [HeliusCluster.mainnet].
  HeliusConfig({
    required String apiKey,
    this.cluster = HeliusCluster.mainnet,
    this.mevProtect = false,
    this.parsedEventsUrl,
    this.parsedEventsTimeoutMs,
    this.senderUrl,
  }) : _apiKey = SensitiveString(apiKey) {
    // Every Helius endpoint embeds the key in its URL, so an empty key is not
    // a degenerate case but a request that cannot succeed. Catching it here
    // reports the missing key instead of a 401 from the far end.
    if (apiKey.trim().isEmpty) {
      throw SolanaError(SolanaErrorCode.heliusApiKeyRequired);
    }
  }

  final SensitiveString _apiKey;

  /// The Helius API key.
  ///
  /// This is the raw key value for use in API calls. For display purposes,
  /// use [toString] which redacts the key.
  String get apiKey => _apiKey.value;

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
  /// (upstream v5.0.0 #421). Must be an absolute URL. With it, the client's
  /// API key is still appended when present. Sender stays mainnet-only.
  final String? senderUrl;

  /// Whether to route transactions away from validators statistically linked
  /// to sandwich attacks.
  ///
  /// When enabled, `mev-protect=true` is appended to the RPC and Sender URLs,
  /// covering every transaction this client submits. Sender helpers can
  /// override the setting per call.
  final bool mevProtect;

  /// The Helius RPC URL for JSON-RPC requests (DAS, ZK, priority fees, etc.).
  String get rpcUrl =>
      'https://${cluster.value}.helius-rpc.com/?api-key=$apiKey'
      '${mevProtect ? '&mev-protect=true' : ''}';

  /// The Helius REST API base URL for REST endpoints (webhooks, enhanced, etc.).
  String get restBaseUrl => switch (cluster) {
    HeliusCluster.mainnet => 'https://api-mainnet.helius-rpc.com',
    HeliusCluster.devnet => 'https://api-devnet.helius.xyz',
  };

  /// The Helius REST API base URL with API key as query parameter.
  String get restUrl => '$restBaseUrl/v0?api-key=$apiKey';

  /// The Helius WebSocket URL.
  String get wsUrl => 'wss://${cluster.value}.helius-rpc.com/?api-key=$apiKey';

  /// The Helius staking API base URL.
  String get stakingBaseUrl => 'https://staking-api.helius.xyz';

  /// The Helius auth API base URL.
  String get authBaseUrl => 'https://auth-api.helius.xyz';

  /// The Helius admin API base URL.
  String get adminBaseUrl => 'https://admin-api.helius.xyz/v0';

  /// The Helius sender base URL: the mainnet gateway `/fast` with the API
  /// key, or the [senderUrl] proxy (upstream v5.0.0 #421 — the regional
  /// Sender hosts are closed to new users). Sender helpers on a devnet
  /// client throw before sending; the URL is only reached on mainnet.
  String get senderBaseUrl {
    final base = senderUrl ?? 'https://mainnet.helius-rpc.com/fast';
    final separator = base.contains('?') ? '&' : '?';
    return '$base${separator}api-key=$apiKey'
        '${mevProtect ? '&mev-protect=true' : ''}';
  }

  /// The base URL for the mainnet-only Parsed Events REST API.
  String get parsedEventsBaseUrl =>
      'https://mainnet.helius-rpc.com/v1/parsed-events';

  @override
  String toString() =>
      'HeliusConfig(apiKey: ${_apiKey.redacted()}, cluster: $cluster)';
}
