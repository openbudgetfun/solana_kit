import 'dart:convert';

import 'package:solana_kit_rpc_api/solana_kit_rpc_api.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';
import 'package:test/test.dart';

void main() {
  group('parseInflationReward', () {
    test('keeps amount combined and blockRewardAmount separate', () {
      final reward = parseInflationReward({
        'epoch': 0,
        'effectiveSlot': BigInt.from(12),
        'amount': BigInt.from(12),
        'postBalance': 6,
        'commission': null,
        'blockRewardAmount': BigInt.from(7),
      });

      expect(reward.amount.value, BigInt.from(12));
      expect(reward.blockRewardAmount!.value, BigInt.from(7));
      expect(
        reward.amount.value - reward.blockRewardAmount!.value,
        BigInt.from(5),
      );
      expect(reward.commission, isNull);
      expect(reward.commissionBps, isNull);
      expect(reward.epoch, BigInt.zero);
      expect(reward.effectiveSlot, BigInt.from(12));
    });

    test('treats a missing or null block portion as unreported', () {
      final omitted = parseInflationReward({
        'epoch': 1,
        'effectiveSlot': 2,
        'amount': 10,
        'postBalance': 11,
        'commission': null,
      });
      final explicitNull = parseInflationReward({
        'epoch': 1,
        'effectiveSlot': 2,
        'amount': 10,
        'postBalance': 11,
        'commission': null,
        'blockRewardAmount': null,
      });
      final zero = parseInflationReward({
        'epoch': 1,
        'effectiveSlot': 2,
        'amount': 1,
        'postBalance': 2,
        'commission': 0,
        'commissionBps': 0,
        'blockRewardAmount': 0,
      });

      expect(omitted.blockRewardAmount, isNull);
      expect(explicitNull.blockRewardAmount, isNull);
      expect(zero.blockRewardAmount!.value, BigInt.zero);
      expect(zero.commission, 0);
      expect(zero.commissionBps, 0);
      expect(omitted, explicitNull);
    });

    test('accepts a map whose key type is dynamic', () {
      final reward = parseInflationReward(<dynamic, dynamic>{
        'epoch': 1,
        'effectiveSlot': 2,
        'amount': 3,
        'postBalance': 4,
        'commission': null,
      });

      expect(reward.amount.value, BigInt.from(3));
      expect(reward.blockRewardAmount, isNull);
    });

    test('decodes a JSON object and a BigInt commission', () {
      final decoded = jsonDecode(
        '{"epoch":3,"effectiveSlot":4,"amount":9,"postBalance":9,'
        '"commission":4,"commissionBps":400,"blockRewardAmount":null}',
      );

      final reward = parseInflationReward(decoded);

      expect(reward.commission, 4);
      expect(reward.commissionBps, 400);
      expect(reward.blockRewardAmount, isNull);
      expect(
        parseInflationReward({
          'epoch': 3,
          'effectiveSlot': 4,
          'amount': 9,
          'postBalance': 9,
          'commission': BigInt.from(4),
        }).commission,
        4,
      );
    });

    test('rejects malformed inflation rewards', () {
      expect(() => parseInflationReward('nope'), throwsFormatException);
      expect(() => parseInflationReward({1: 2}), throwsFormatException);
      expect(
        () => parseInflationReward({
          'effectiveSlot': 1,
          'amount': 1,
          'postBalance': 1,
        }),
        throwsFormatException,
      );
      expect(
        () => parseInflationReward({
          'epoch': -1,
          'effectiveSlot': 1,
          'amount': 1,
          'postBalance': 1,
        }),
        throwsFormatException,
      );
      expect(
        () => parseInflationReward({
          'epoch': BigInt.parse('18446744073709551616'),
          'effectiveSlot': 1,
          'amount': 1,
          'postBalance': 1,
        }),
        throwsFormatException,
      );
      expect(
        () => parseInflationReward({
          'epoch': 1,
          'effectiveSlot': 1,
          'amount': -1,
          'postBalance': 1,
        }),
        throwsFormatException,
      );
      expect(
        () => parseInflationReward({
          'epoch': 1,
          'effectiveSlot': 1,
          'amount': '1',
          'postBalance': 1,
        }),
        throwsFormatException,
      );
      expect(
        () => parseInflationReward({
          'epoch': 1,
          'effectiveSlot': 1,
          'amount': 1,
          'postBalance': 1,
          'blockRewardAmount': -1,
        }),
        throwsFormatException,
      );
      expect(
        () => parseInflationReward({
          'epoch': 1,
          'effectiveSlot': 1,
          'amount': 1,
          'postBalance': 1,
          'commission': 256,
        }),
        throwsFormatException,
      );
      expect(
        () => parseInflationReward({
          'epoch': 1,
          'effectiveSlot': 1,
          'amount': 1,
          'postBalance': 1,
          'commissionBps': '100',
        }),
        throwsFormatException,
      );
    });
  });

  group('parseInflationRewards', () {
    test('preserves null entries and order', () {
      final rewards = parseInflationRewards([
        {
          'epoch': 0,
          'effectiveSlot': 1,
          'amount': 3,
          'postBalance': 4,
          'commission': null,
          'blockRewardAmount': 3,
        },
        null,
      ]);

      expect(rewards, hasLength(2));
      expect(rewards[0]!.blockRewardAmount!.value, BigInt.from(3));
      expect(rewards[0]!.amount.value, BigInt.from(3));
      expect(rewards[1], isNull);
    });

    test('rejects a non-list', () {
      expect(() => parseInflationRewards({}), throwsFormatException);
    });
  });

  group('InflationReward equality', () {
    InflationReward sample({int? commissionBps, Lamports? blockRewardAmount}) {
      return InflationReward(
        epoch: BigInt.one,
        effectiveSlot: BigInt.two,
        amount: lamports(BigInt.from(12)),
        postBalance: lamports(BigInt.from(20)),
        commission: 1,
        commissionBps: commissionBps,
        blockRewardAmount: blockRewardAmount,
      );
    }

    test('matches, hashes, and prints every field', () {
      final reward = sample(commissionBps: 100);
      final same = sample(commissionBps: 100);

      expect(reward, same);
      expect(reward.hashCode, same.hashCode);
      expect(reward, isNot(sample()));
      expect(
        reward,
        isNot(sample(blockRewardAmount: lamports(BigInt.zero))),
      );
      expect(reward, isNot(Object()));
      expect(reward.toString(), contains('blockRewardAmount'));
    });
  });
}
