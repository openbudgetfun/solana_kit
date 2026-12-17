import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Jito's landed-tip floor endpoint (upstream v5.0.0 #415 — the tip floor
/// moved off the Helius RPC endpoint to Jito's public feed).
const heliusTipFloorUrl = 'https://bundles.jito.wtf/api/v1/bundles/tip_floor';

/// The fetch gives up after this long, so a stalled feed never hangs a send
/// (upstream v5.0.0 #415).
const tipFloorTimeoutMs = 2000;

/// A fresh floor is cached for this long.
const tipFloorTtlMs = 15000;

/// After a failed fetch the cached (undefined) result lives this long.
const tipFloorFailTtlMs = 3000;

/// Largest plausible tip floor, in SOL; anything above is malformed (as in
/// the Rust SDK).
const maxPlausibleTipFloorSol = 1.0;

final Map<String, ({double? value, int expires})> _cache = {};

/// Clears the tip floor cache. Test-only.
void resetTipFloorCacheForTesting() {
  _cache.clear();
}

/// Fetches the 75th percentile landed tip floor from Jito's public feed, or
/// null if it cannot be determined within [tipFloorTimeoutMs].
///
/// The value is cached per [endpoint] for [tipFloorTtlMs] (or
/// [tipFloorFailTtlMs] after a failure), so consecutive sends do not each hit
/// the feed (upstream v5.0.0 #415). A late failure from a concurrent fetch
/// does not overwrite a fresher cached value.
Future<double?> fetchTipFloor75th({
  http.Client? client,
  String endpoint = heliusTipFloorUrl,
}) async {
  final cached = _cache[endpoint];
  if (cached != null &&
      DateTime.now().millisecondsSinceEpoch < cached.expires) {
    return cached.value;
  }

  final httpClient = client ?? http.Client(); // coverage:ignore-line
  final closeClient = client == null; // coverage:ignore-line

  double? value;
  try {
    final response = await httpClient
        .get(Uri.parse(endpoint), headers: {'accept': 'application/json'})
        .timeout(
          const Duration(milliseconds: tipFloorTimeoutMs),
          onTimeout: () => throw TimeoutException('tip floor fetch timed out'),
        );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is List && decoded.isNotEmpty) {
        final first = decoded.first;
        if (first is Map<String, Object?>) {
          final raw = first['landed_tips_75th_percentile'];
          if (raw is num) {
            final floor = raw.toDouble();
            // Reject NaN, Infinity, negatives, and absurd values.
            value =
                floor.isFinite && floor >= 0 && floor <= maxPlausibleTipFloorSol
                ? floor
                : null;
          }
        }
      }
    }
  } on Object {
    value = null;
  } finally {
    if (closeClient) httpClient.close(); // coverage:ignore-line
  }

  // A late failure from a concurrent fetch must not overwrite a fresher cached
  // floor for the same endpoint (upstream v5.0.0 #415).
  final now = DateTime.now().millisecondsSinceEpoch;
  final current = _cache[endpoint];
  if (value == null && current != null && now < current.expires) {
    return current.value;
  }

  _cache[endpoint] = (
    value: value,
    expires: now + (value == null ? tipFloorFailTtlMs : tipFloorTtlMs),
  );
  return value;
}
