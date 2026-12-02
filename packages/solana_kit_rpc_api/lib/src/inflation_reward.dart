import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';

/// One `getInflationReward` entry.
///
/// [amount] is the combined inflation and block-revenue total. When
/// [blockRewardAmount] is non-null, the inflation-only portion is
/// `amount - blockRewardAmount`. A null [blockRewardAmount] means block
/// revenue sharing was disabled or this reward is not a stake reward. It is
/// not zero: sharing can be enabled while this account's block portion is
/// `0`.
///
/// The field is present on Agave 4.5 nodes (`block_revenue_sharing`,
/// `Crbnc267wkJvFhYakqwWWX57sx5bkrftJLekzy6yWKLT`). Older nodes omit it, and
/// [parseInflationReward] keeps that omission as null.
class InflationReward {
  /// Creates an inflation reward value.
  const InflationReward({
    required this.epoch,
    required this.effectiveSlot,
    required this.amount,
    required this.postBalance,
    this.commission,
    this.commissionBps,
    this.blockRewardAmount,
  });

  /// Epoch in which the reward was credited.
  final Epoch epoch;

  /// Slot at which the reward was credited.
  final Slot effectiveSlot;

  /// Combined inflation and block-revenue lamports.
  final Lamports amount;

  /// Account balance after the reward was applied.
  final Lamports postBalance;

  /// Vote-account commission percent when the reward was credited.
  ///
  /// Null when the node sent `null` or omitted the field. Zero is a reported
  /// commission of zero.
  final int? commission;

  /// Vote-account commission in basis points (SIMD-0291), when reported.
  final int? commissionBps;

  /// Block-revenue portion of [amount], in lamports.
  ///
  /// Null when sharing is disabled or this is not a stake reward. Zero when
  /// sharing is enabled and this account's block portion is zero.
  final Lamports? blockRewardAmount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InflationReward &&
          runtimeType == other.runtimeType &&
          epoch == other.epoch &&
          effectiveSlot == other.effectiveSlot &&
          amount == other.amount &&
          postBalance == other.postBalance &&
          commission == other.commission &&
          commissionBps == other.commissionBps &&
          blockRewardAmount == other.blockRewardAmount;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    epoch,
    effectiveSlot,
    amount,
    postBalance,
    commission,
    commissionBps,
    blockRewardAmount,
  );

  @override
  String toString() =>
      'InflationReward(epoch: $epoch, effectiveSlot: $effectiveSlot, '
      'amount: $amount, postBalance: $postBalance, commission: $commission, '
      'commissionBps: $commissionBps, blockRewardAmount: $blockRewardAmount)';
}

/// Decodes the `getInflationReward` result array.
///
/// The array has one entry per requested address. A null entry means the
/// address received no inflation reward. Entries are not keyed by address.
List<InflationReward?> parseInflationRewards(Object? value) {
  if (value is! List) {
    throw const FormatException('getInflationReward result must be a list');
  }

  return [
    for (final entry in value)
      if (entry == null) null else parseInflationReward(entry),
  ];
}

/// Decodes one `getInflationReward` object.
///
/// A missing `blockRewardAmount` and a JSON null both become null so a
/// pre-4.5 node and a 4.5 node with sharing disabled decode the same way.
InflationReward parseInflationReward(Object? value) {
  final map = _objectMap(value, 'inflation reward');
  final blockReward = map.containsKey('blockRewardAmount')
      ? map['blockRewardAmount']
      : null;

  return InflationReward(
    epoch: _asU64(map['epoch'], 'epoch'),
    effectiveSlot: _asU64(map['effectiveSlot'], 'effectiveSlot'),
    amount: lamports(_asU64(map['amount'], 'amount')),
    postBalance: lamports(_asU64(map['postBalance'], 'postBalance')),
    commission: _optionalBoundedInt(map, 'commission', max: 255),
    commissionBps: _optionalBoundedInt(map, 'commissionBps', max: 65535),
    blockRewardAmount: blockReward == null
        ? null
        : lamports(_asU64(blockReward, 'blockRewardAmount')),
  );
}

Map<String, Object?> _objectMap(Object? value, String label) {
  if (value is Map<String, Object?>) return value;

  if (value is Map) {
    for (final key in value.keys) {
      if (key is! String) {
        throw FormatException('$label keys must be strings');
      }
    }

    return Map<String, Object?>.from(value);
  }

  throw FormatException('$label must be an object');
}

BigInt _asU64(Object? value, String field) {
  final parsed = _integer(value, field);

  if (parsed.isNegative || parsed.bitLength > 64) {
    throw FormatException('$field is outside u64 range');
  }

  return parsed;
}

BigInt _integer(Object? value, String field) {
  if (value is int) return BigInt.from(value);
  if (value is BigInt) return value;

  throw FormatException('$field must be an integer');
}

int? _optionalBoundedInt(
  Map<String, Object?> map,
  String field, {
  required int max,
}) {
  if (!map.containsKey(field) || map[field] == null) return null;

  final parsed = _integer(map[field], field);

  if (parsed.isNegative || parsed > BigInt.from(max)) {
    throw FormatException('$field must be an integer from 0 to $max');
  }

  return parsed.toInt();
}
