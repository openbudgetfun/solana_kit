import 'package:solana_kit_errors/solana_kit_errors.dart';

/// The default Helius Sender endpoint. Sender Max and SWQOS-only both send to
/// `/fast`; SWQOS-only adds `swqos_only=true`. An API key is required.
const senderFastUrlDefault = 'https://mainnet.helius-rpc.com/fast';

/// Thrown when a Sender helper runs on a client without an API key or
/// `senderUrl`.
const senderApiKeyRequiredMessage =
    'An API key is required to use Sender. Provide apiKey in createHelius() '
    'options, or a senderUrl that adds it.';

/// Thrown when a Sender helper runs on a devnet client.
const senderMainnetOnlyMessage =
    'Sender is available only on mainnet. Create the client with cluster '
    'mainnet to use Sender.';

/// Where a Sender helper sends, and the key it sends with.
class SenderTarget {
  /// Creates a sender target.
  const SenderTarget({this.apiKey, this.url});

  /// Helius API key, sent as `api-key`. Required unless [url] is set.
  final String? apiKey;

  /// URL to POST to instead of the default gateway, e.g. a proxy that adds
  /// the key.
  final String? url;
}

/// Whether this client can send through Sender, resolved once when the client
/// is created; the Sender helpers throw [SenderUnavailable.reason]
/// when called on an unavailable client, so clients that never use Sender are
/// unaffected.
sealed class SenderAccess {
  const SenderAccess();
}

/// Sender is available at the resolved target.
class SenderAvailable extends SenderAccess {
  /// Creates an available sender access.
  const SenderAvailable({this.apiKey, this.url});

  /// Helius API key, sent as `api-key`; null when a [url] proxy adds it.
  final String? apiKey;

  /// URL to POST to instead of the default gateway, or null for the gateway.
  final String? url;
}

/// Sender is unavailable on this client; Sender helpers throw [reason].
class SenderUnavailable extends SenderAccess {
  /// Creates an unavailable sender access with the given reason.
  const SenderUnavailable(this.reason);

  /// Why Sender is unavailable.
  final String reason;
}

/// Decides whether a client can use Sender. Sender is mainnet-only and needs
/// an API key, unless [senderUrl] is set: then Sender goes there (a proxy can
/// add the key) and the key is sent only if the client has one.
///
/// [senderUrl] must be an absolute HTTPS URL with a non-empty host. Invalid
/// URLs are rejected without echoing the raw URL string so embedded credentials
/// are never leaked into error messages.
///
/// A devnet [isDevnet] blocks Sender, so a devnet client behind a custom
/// base URL does not send devnet transactions to mainnet.
SenderAccess resolveSenderAccess({
  required bool isDevnet,
  String? apiKey,
  String? senderUrl,
}) {
  if (isDevnet) {
    return const SenderUnavailable(senderMainnetOnlyMessage);
  }
  final normalizedApiKey = _normalizeNonEmpty(apiKey);
  final trimmedSenderUrl = _normalizeNonEmpty(senderUrl);
  if (trimmedSenderUrl != null) {
    final uri = _parseValidSenderUri(trimmedSenderUrl);
    if (uri == null) {
      return SenderUnavailable(_invalidSenderUrlMessage(trimmedSenderUrl));
    }
    return SenderAvailable(apiKey: normalizedApiKey, url: trimmedSenderUrl);
  }
  if (normalizedApiKey == null) {
    return const SenderUnavailable(senderApiKeyRequiredMessage);
  }
  return SenderAvailable(apiKey: normalizedApiKey);
}

/// Throws the reason Sender is unavailable, or returns where to send and
/// with which key.
SenderTarget requireSenderTarget(SenderAccess access) {
  final unavailable = switch (access) {
    SenderUnavailable(:final reason) => reason,
    SenderAvailable() => null,
  };

  if (unavailable != null) {
    throw SolanaError(SolanaErrorCode.heliusRestError, {
      'message': unavailable,
    });
  }

  final available = access as SenderAvailable;
  return SenderTarget(apiKey: available.apiKey, url: available.url);
}

/// Builds the Sender URL: [url] (default [senderFastUrlDefault], keeping its
/// own query string) plus `swqos_only=true` for SWQOS-only, `mev-protect=true`
/// for MEV Protect, and `api-key` when there is a key.
///
/// Requires HTTPS with a non-empty host for any custom [url], percent-encodes
/// query values including `api-key`, and throws [ArgumentError] without leaking
/// credentials when neither a key nor a valid [url] is supplied.
String senderFastUrl({
  required bool swqosOnly,
  required bool mevProtect,
  String? apiKey,
  String? url,
}) {
  final trimmedUrl = _normalizeNonEmpty(url);
  final normalizedKey = _normalizeNonEmpty(apiKey);
  if (trimmedUrl == null && normalizedKey == null) {
    throw ArgumentError.value(null, 'apiKey', senderApiKeyRequiredMessage);
  }

  final Uri target;
  if (trimmedUrl != null) {
    final parsed = _parseValidSenderUri(trimmedUrl);
    if (parsed == null) {
      throw ArgumentError.value(
        null,
        'url',
        _invalidSenderUrlMessage(trimmedUrl),
      );
    }
    target = parsed;
  } else {
    target = Uri.parse(senderFastUrlDefault);
  }

  final queryParameters = <String, Object?>{
    ...target.queryParametersAll,
    if (swqosOnly) 'swqos_only': 'true',
    if (mevProtect) 'mev-protect': 'true',
    'api-key': ?normalizedKey,
  };
  return target
      .replace(
        queryParameters: queryParameters.isEmpty ? null : queryParameters,
      )
      .toString();
}

String? _normalizeNonEmpty(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Uri? _parseValidSenderUri(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null ||
      !uri.isAbsolute ||
      uri.scheme != 'https' ||
      !uri.hasAuthority ||
      uri.host.isEmpty) {
    return null;
  }
  if (uri.hasQuery) {
    try {
      uri.queryParametersAll;
    } on FormatException {
      return null;
    }
  }
  return uri;
}

String _invalidSenderUrlMessage(String url) {
  final uri = Uri.tryParse(url);
  if (uri != null && uri.isAbsolute && uri.scheme != 'https') {
    return 'Invalid senderUrl: must use HTTPS.';
  }
  return 'Invalid senderUrl: must be an absolute HTTPS URL with a non-empty '
      'host.';
}

/// Tip account addresses used by the Helius sender infrastructure.
const senderTipAccounts = <String>[
  '4ACfpUFoaSD9bfPdeu6DBt89gB6ENTeHBXCAi87NhDEE',
  'D2L6yPZ2FmmmTKPgzaMKdhu6EWZcTpLy1Vhx8uvZe7NZ',
  '9bnz4RShgq1hAnLnZbP8kbgBg1kEmcJBYQq3gQbmnSta',
  '5VY91ws6B2hMmBFRsXkoAAdsPHBJwRfBht4DXox3xkwn',
  '2nyhqdwKcJZR2vcqCyrYsaPVdAnFoJjiksCXJ7hfEYgD',
  '2q5pghRs6arqVjRvT5gfgWfWcHWmw1ZuCzphgd5KfWGJ',
  'wyvPkWjVZz1M8fHQnMMCDTQDbkManefNNhweYk5WkcF',
  '3KCKozbAaF75qEU33jtzozcJ29yJuaLJTy2jFdzUY8bT',
  '4vieeGHPYPG2MmyPRcYjdiDmmhN3ww7hsFNap8pVN3Ey',
  '4TQLFNWK8AovT1gFvda5jfw2oJeRMKEmw7aH6MGBJ3or',
];

/// Minimum tip for Sender Max (dual SWQOS + Jito) submission: 0.001 SOL.
const int minTipLamportsMax = 1000000;

/// Minimum tip for SWQOS-only submission: 0.000005 SOL.
///
/// Upstream Sender Max lowered this floor from 0.0005 SOL (500,000 lamports)
/// to 0.000005 SOL (5,000 lamports) in v3.1.0.
const minTipLamportsSwqos = 5000;

/// Default ceiling for the tip derived from Jito's landed-tip floor:
/// 10,000,000 lamports (0.01 SOL). Mirrors upstream's
/// `DEFAULT_MAX_TIP_LAMPORTS` (v5.0.0 #419).
const int defaultMaxTipLamports = 10000000;
