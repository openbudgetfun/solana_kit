import 'dart:convert';

import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_rpc_types/solana_kit_rpc_types.dart';
import 'package:test/test.dart';

const _stakeValue = '11111111111111111111111111111111';
const _stake = Address(_stakeValue);
const _vote = Address('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA');

void main() {
  group('parseReward', () {
    test('decodes fee, rent, deactivated stake, and VAT debit', () {
      final fee = parseReward(_reward(lamports: 4));
      final rent = parseReward(_reward(type: 'Rent', lamports: -2));
      final deactivated = parseReward(
        _reward(type: 'DeactivatedStake', lamports: 9),
      );
      final vat = parseReward(_reward(type: 'VATDebit', lamports: -15));

      expect(fee, isA<RewardFeeOrRent>());
      expect(rent, isA<RewardFeeOrRent>());
      expect(deactivated, isA<RewardFeeOrRent>());
      expect(vat, isA<RewardFeeOrRent>());
      expect((vat as RewardFeeOrRent).rewardLamports, BigInt.from(-15));
      expect(fee.rewardType, RewardType.fee.jsonValue);
    });

    test('keeps an unrecognized reward type string', () {
      final reward = parseReward(_reward(type: 'FutureKind'));

      expect(reward, isA<RewardFeeOrRent>());
      expect(reward.rewardType, 'FutureKind');
    });

    test('decodes staking and voting commissions', () {
      final staking = parseReward(
        _reward(type: 'Staking', commission: 0, commissionBps: 0),
      );
      final voting = parseReward(
        _reward(
          type: 'Voting',
          pubkey: _vote.value,
          commission: BigInt.from(8),
          commissionBps: 800,
        ),
      );

      expect(staking, isA<RewardVotingOrStaking>());
      expect((staking as RewardVotingOrStaking).commission, 0);
      expect(staking.commissionBps, 0);
      expect((voting as RewardVotingOrStaking).commission, 8);
      expect(voting.commissionBps, 800);
      expect(voting.pubkey, _vote);
    });

    test('keeps null-commission staking as a commission-free reward', () {
      final reward = parseReward(_reward(type: 'Staking'));

      expect(reward, isA<RewardFeeOrRent>());
      expect(reward.rewardType, 'Staking');
    });

    test('decodes block revenue sharing without a commission', () {
      final reward = parseReward(
        _reward(type: 'BlockRevenueSharing', lamports: BigInt.from(7)),
      );

      expect(reward, isA<RewardBlockRevenueSharing>());
      expect(reward.rewardLamports, BigInt.from(7));
      expect(reward.postBalance.value, BigInt.from(8));
      expect(reward.rewardType, RewardType.blockRevenueSharing.jsonValue);
    });

    test('accepts a map whose key type is dynamic', () {
      final reward = parseReward(<dynamic, dynamic>{
        'pubkey': _stakeValue,
        'lamports': 1,
        'postBalance': 2,
        'rewardType': 'Rent',
        'commission': null,
      });

      expect(reward, isA<RewardFeeOrRent>());
      expect(reward.rewardType, 'Rent');
    });

    test('accepts a JSON object whose map is not Map<String, Object?>', () {
      final decoded = jsonDecode(
        '{"pubkey":"${_stake.value}","lamports":1,"postBalance":2,'
        '"rewardType":"Fee","commission":null}',
      );

      expect(parseReward(decoded), isA<RewardFeeOrRent>());
    });

    test('rejects a block-revenue reward that carries a commission', () {
      expect(
        () => parseReward(
          _reward(type: 'BlockRevenueSharing', commission: 1),
        ),
        throwsFormatException,
      );
      expect(
        () => parseReward(
          _reward(type: 'BlockRevenueSharing', commissionBps: 1),
        ),
        throwsFormatException,
      );
    });

    test('rejects a commission on a reward that cannot store one', () {
      expect(
        () => parseReward(_reward(commission: 1)),
        throwsFormatException,
      );
      expect(
        () => parseReward(
          _reward(type: 'Voting', commissionBps: 100),
        ),
        throwsFormatException,
      );
    });

    test('rejects malformed reward objects', () {
      expect(() => parseReward('fee'), throwsFormatException);
      expect(() => parseReward({1: 'x'}), throwsFormatException);
      expect(
        () => parseReward(_reward()..remove('pubkey')),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(pubkey: 1)),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward()..remove('rewardType')),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(type: '')),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(type: null)),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward()..remove('lamports')),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(lamports: 1.5)),
        throwsFormatException,
      );
      expect(
        () =>
            parseReward(_reward(lamports: BigInt.parse('9223372036854775808'))),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward()..remove('postBalance')),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(postBalance: -1)),
        throwsA(
          isA<SolanaError>().having(
            (error) => error.code,
            'code',
            SolanaErrorCode.lamportsOutOfRange,
          ),
        ),
      );
      expect(
        () => parseReward(_reward(type: 'Staking', commission: 256)),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(type: 'Staking', commission: -1)),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(type: 'Staking', commissionBps: 65536)),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(type: 'Staking', commission: '5')),
        throwsFormatException,
      );
      expect(
        () => parseReward(_reward(pubkey: 'not-an-address')),
        throwsA(isA<SolanaError>()),
      );
    });
  });

  group('parseRewards', () {
    test('keeps two entries for the same stake account', () {
      final rewards = parseRewards([
        _reward(type: 'Staking', lamports: 5, commission: 10),
        _reward(type: 'BlockRevenueSharing', lamports: 7, postBalance: 12),
      ]);

      expect(rewards, hasLength(2));
      expect(rewards[0], isA<RewardVotingOrStaking>());
      expect(rewards[1], isA<RewardBlockRevenueSharing>());
      expect(rewards[0].pubkey, rewards[1].pubkey);
      expect(rewards[0].rewardLamports, BigInt.from(5));
      expect(rewards[1].rewardLamports, BigInt.from(7));
    });

    test('rejects a non-list and a null entry', () {
      expect(
        () => parseRewards({'pubkey': _stake.value}),
        throwsFormatException,
      );
      expect(() => parseRewards([null]), throwsFormatException);
    });
  });

  group('RewardBlockRevenueSharing equality', () {
    test('matches on every field and prints the type', () {
      final reward = RewardBlockRevenueSharing(
        rewardLamports: BigInt.from(7),
        postBalance: lamports(BigInt.from(8)),
        pubkey: _stake,
      );
      final same = RewardBlockRevenueSharing(
        rewardLamports: BigInt.from(7),
        postBalance: lamports(BigInt.from(8)),
        pubkey: _stake,
      );
      final differentType = RewardBlockRevenueSharing(
        rewardLamports: BigInt.from(7),
        postBalance: lamports(BigInt.from(8)),
        pubkey: _stake,
        rewardType: 'other',
      );

      expect(reward, same);
      expect(reward.hashCode, same.hashCode);
      expect(reward, isNot(differentType));
      expect(reward, isNot(Object()));
      expect(reward.toString(), contains('RewardBlockRevenueSharing'));
      expect(reward.toString(), contains('BlockRevenueSharing'));
    });
  });

  group('RewardVotingOrStaking commissionBps', () {
    test('distinguishes a missing basis-point commission from a value', () {
      final without = RewardVotingOrStaking(
        rewardLamports: BigInt.zero,
        postBalance: lamports(BigInt.zero),
        pubkey: _stake,
        rewardType: 'Staking',
        commission: 1,
      );
      final withBps = RewardVotingOrStaking(
        rewardLamports: BigInt.zero,
        postBalance: lamports(BigInt.zero),
        pubkey: _stake,
        rewardType: 'Staking',
        commission: 1,
        commissionBps: 100,
      );

      expect(without.commissionBps, isNull);
      expect(without, isNot(withBps));
      expect(withBps.toString(), contains('commissionBps: 100'));
    });
  });
}

Map<String, Object?> _reward({
  Object? pubkey = _stakeValue,
  Object? lamports = 1,
  Object? postBalance = 8,
  Object? type = 'Fee',
  Object? commission,
  Object? commissionBps,
}) {
  return {
    'pubkey': pubkey,
    'lamports': lamports,
    'postBalance': postBalance,
    'rewardType': type,
    'commission': commission,
    'commissionBps': ?commissionBps,
  };
}
