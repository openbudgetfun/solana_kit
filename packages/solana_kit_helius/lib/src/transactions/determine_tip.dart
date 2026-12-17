import 'package:http/http.dart' as http;
import 'package:solana_kit_helius/src/transactions/fetch_tip_floor.dart';
import 'package:solana_kit_helius/src/transactions/lamports.dart';
import 'package:solana_kit_helius/src/transactions/sender.dart';

/// Minimum tip (in SOL) when routing through staked weighted QUIC only.
///
/// Upstream Sender Max lowered the SWQOS-only floor from 0.0005 SOL to
/// 0.000005 SOL (5,000 lamports) in v3.1.0.
const swqosMinimumTipSol = 0.000005;

/// Minimum tip (in SOL) when using the dual-route tip strategy.
const dualRouteMinimumTipSol = 0.001;

/// Returns a lamport tip value, clamped to `[tier minimum, maxTipLamports]`:
/// the current 75-percentile landed-tip floor, or the Sender minimum for the
/// chosen tier (whichever is higher), never more than the ceiling.
///
/// The ceiling defaults to [defaultMaxTipLamports] (0.01 SOL, 10x the Sender
/// Max minimum): the tip is read from a third-party feed and paid as a real
/// transfer, so it needs an upper bound as well as a lower one (upstream
/// v5.0.0 #419).
///
/// Throws if [maxTipLamports] is below the tier minimum — no tip satisfies
/// both bounds, and paying above the caller's ceiling would defeat setting
/// one. Validated before the feed is contacted.
Future<BigInt> determineTipSol({
  required bool swqosOnly,
  int? maxTipLamports,
  http.Client? client,
  Future<double?> Function()? fetchTipFloor,
  BigInt Function(double sol)? toLamports,
}) async {
  final minLamports = swqosOnly ? minTipLamportsSwqos : minTipLamportsMax;
  final ceiling = maxTipLamports ?? defaultMaxTipLamports;

  if (ceiling < minLamports) {
    throw ArgumentError.value(
      maxTipLamports,
      'maxTipLamports',
      'is below the minimum tip for this tier ($minLamports lamports, '
          '${swqosOnly ? 'SWQOS-only' : 'Sender Max'}); raise the ceiling or '
          'switch tiers',
    );
  }

  final floorSol =
      await (fetchTipFloor ?? (() => fetchTipFloor75th(client: client)))();
  final minimum = swqosOnly ? swqosMinimumTipSol : dualRouteMinimumTipSol;
  final tipSol = floorSol == null || !floorSol.isFinite || floorSol < minimum
      ? minimum
      : floorSol;

  final tipLamports = (toLamports ?? solToLamports)(tipSol);
  if (tipLamports < BigInt.from(minLamports)) {
    return BigInt.from(minLamports);
  }
  if (tipLamports > BigInt.from(ceiling)) {
    return BigInt.from(ceiling);
  }
  return tipLamports;
}
