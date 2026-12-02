import 'package:solana_kit_addresses/solana_kit_addresses.dart';

import 'package:solana_kit_rpc_types/src/lamports.dart';
import 'package:solana_kit_rpc_types/src/transaction_types.dart';
import 'package:solana_kit_rpc_types/src/typed_numbers.dart';

final BigInt _minI64 = BigInt.parse('-9223372036854775808');
final BigInt _maxI64 = BigInt.parse('9223372036854775807');

/// Decodes one `getBlock` or transaction-metadata reward object.
///
/// [value] is the JSON object after the RPC numeric upcaster. Lamport fields
/// may be [int] or [BigInt]. `rewardType` must be the serde variant name, such
/// as `Staking` or `BlockRevenueSharing`.
///
/// Staking and voting rewards with a numeric `commission` become
/// [RewardVotingOrStaking]. `BlockRevenueSharing` becomes
/// [RewardBlockRevenueSharing]. Every other type, including staking or voting
/// rewards whose commission is null, becomes [RewardFeeOrRent] and keeps the
/// original `rewardType` string.
///
/// Throws [FormatException] when a required field is missing or a commission
/// would have to be discarded. Invalid addresses and lamport ranges throw
/// from `address` and `lamports`.
Reward parseReward(Object? value) {
  final map = _rewardMap(value, 'reward');
  final pubkey = map['pubkey'];

  if (pubkey is! String) {
    throw const FormatException('reward pubkey must be a string');
  }

  final rewardType = map['rewardType'];

  if (rewardType is! String || rewardType.isEmpty) {
    throw const FormatException('reward rewardType must be a string');
  }

  final commission = _optionalBoundedInt(
    map,
    'commission',
    max: 255,
  );
  final commissionBps = _optionalBoundedInt(
    map,
    'commissionBps',
    max: 65535,
  );
  final rewardLamports = _asSignedLamports(map['lamports'], 'lamports');
  final postBalance = lamports(_asBigInt(map['postBalance'], 'postBalance'));
  final account = address(pubkey);

  if (rewardType == RewardType.blockRevenueSharing.jsonValue) {
    if (commission != null || commissionBps != null) {
      throw const FormatException(
        'BlockRevenueSharing rewards do not carry a commission',
      );
    }

    return RewardBlockRevenueSharing(
      rewardLamports: rewardLamports,
      postBalance: postBalance,
      pubkey: account,
    );
  }

  final isVoteOrStake =
      rewardType == RewardType.staking.jsonValue ||
      rewardType == RewardType.voting.jsonValue;

  if (isVoteOrStake && commission != null) {
    return RewardVotingOrStaking(
      rewardLamports: rewardLamports,
      postBalance: postBalance,
      pubkey: account,
      rewardType: rewardType,
      commission: commission,
      commissionBps: commissionBps,
    );
  }

  if (commission != null || commissionBps != null) {
    throw const FormatException(
      'reward commission is only decoded for Staking and Voting rewards '
      'that include a commission integer',
    );
  }

  return RewardFeeOrRent(
    rewardLamports: rewardLamports,
    postBalance: postBalance,
    pubkey: account,
    rewardType: rewardType,
  );
}

/// Decodes a reward list without collapsing entries that share a pubkey.
///
/// `getBlock` can return a `Staking` entry and a `BlockRevenueSharing` entry
/// for the same stake account. Both stay in the list, in RPC order.
List<Reward> parseRewards(Object? value) {
  if (value is! List) {
    throw const FormatException('rewards must be a list');
  }

  return [for (final entry in value) parseReward(entry)];
}

Map<String, Object?> _rewardMap(Object? value, String label) {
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

BigInt _asBigInt(Object? value, String field) {
  if (value is int) return BigInt.from(value);

  if (value is BigInt) return value;

  throw FormatException('$field must be an integer');
}

SignedLamports _asSignedLamports(Object? value, String field) {
  final parsed = _asBigInt(value, field);

  if (parsed < _minI64 || parsed > _maxI64) {
    throw FormatException('$field is outside i64 range');
  }

  return parsed;
}

int? _optionalBoundedInt(
  Map<String, Object?> map,
  String field, {
  required int max,
}) {
  if (!map.containsKey(field) || map[field] == null) return null;

  final parsed = _asBigInt(map[field], field);

  if (parsed.isNegative || parsed > BigInt.from(max)) {
    throw FormatException('$field must be an integer from 0 to $max');
  }

  return parsed.toInt();
}
