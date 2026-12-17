import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:test/test.dart';

import 'test_helpers.dart';

void main() {
  group('wallet types', () {
    expectJsonRoundTrip(
      'GetIdentityRequest roundtrips',
      {'address': 'wallet-1'},
      GetIdentityRequest.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'GetBatchIdentityRequest roundtrips',
      {
        'addresses': ['wallet-1', 'wallet-2'],
      },
      GetBatchIdentityRequest.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'GetBalancesRequest roundtrips',
      {'address': 'wallet-1'},
      GetBalancesRequest.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'GetHistoryRequest roundtrips',
      {
        'address': 'wallet-1',
        'before': 'sig-before',
        'until': 'sig-until',
        'limit': 20,
        'type': 'SWAP',
      },
      GetHistoryRequest.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'GetTransfersRequest roundtrips',
      {
        'address': 'wallet-1',
        'before': 'sig-before',
        'until': 'sig-until',
        'limit': 10,
      },
      GetTransfersRequest.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'GetFundedByRequest roundtrips',
      {'address': 'wallet-1'},
      GetFundedByRequest.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'Identity roundtrips legacy profile shape',
      {
        'name': 'Loris',
        'pfpUrl': 'https://example.com/pfp.png',
        'domain': 'loris.sol',
        'socials': {'twitter': '@loris'},
      },
      Identity.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'Identity roundtrips legacy profile shape with empty socials',
      {'name': 'sample', 'socials': <String, Object?>{}},
      Identity.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'Identity roundtrips official Helius v5 shape without socials',
      {
        'address': 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
        'type': 'exchange',
        'name': 'Binance 1',
        'category': 'Centralized Exchange',
        'tags': ['Centralized Exchange'],
      },
      Identity.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'Identity roundtrips official Helius v5 shape with explicit empty tags',
      {
        'address': 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
        'type': 'exchange',
        'name': 'Binance 1',
        'category': 'Centralized Exchange',
        'tags': <String>[],
      },
      Identity.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'ResolvedBatchIdentity roundtrips official Helius v5 shape',
      {
        'address': '7v91N7iZ9mNicL8WfG6cgSCKyRXydQjLh6UYBWwm6y1Q',
        'type': 'wallet',
        'name': 'toly',
        'category': 'Key Opinion Leader',
        'tags': ['Key Opinion Leader'],
        'inputDomain': 'toly.sol',
      },
      ResolvedBatchIdentity.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'ResolvedBatchIdentity roundtrips official Helius v5 shape with empty '
      'tags',
      {
        'address': '7v91N7iZ9mNicL8WfG6cgSCKyRXydQjLh6UYBWwm6y1Q',
        'type': 'wallet',
        'name': 'toly',
        'category': 'Key Opinion Leader',
        'tags': <String>[],
      },
      ResolvedBatchIdentity.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'ResolvedBatchIdentity roundtrips legacy shape with empty socials and no '
      'name',
      {'address': 'addr', 'type': 'exchange', 'socials': <String, Object?>{}},
      ResolvedBatchIdentity.fromJson,
      (value) => value.toJson(),
    );

    test(
      'Identity and ResolvedBatchIdentity typed constructors round-trip '
      'losslessly',
      () {
        const legacyIdentity = Identity(name: 'sample', socials: {});
        final legacyJson = legacyIdentity.toJson();
        expect(legacyJson, {'name': 'sample', 'socials': <String, Object?>{}});
        final redecodedLegacy = Identity.fromJson(legacyJson);
        expect(redecodedLegacy.name, 'sample');
        expect(redecodedLegacy.socials, isEmpty);

        const legacyDefaultSocials = Identity(name: 'sample');
        final legacyDefaultJson = legacyDefaultSocials.toJson();
        expect(legacyDefaultJson, {
          'name': 'sample',
          'socials': <String, Object?>{},
        });
        expect(Identity.fromJson(legacyDefaultJson).name, 'sample');

        const v5EmptyTags = Identity(
          address: 'addr-1',
          type: 'exchange',
          name: 'Binance 1',
          category: 'Centralized Exchange',
          tags: [],
        );
        final v5EmptyTagsJson = v5EmptyTags.toJson();
        expect(v5EmptyTagsJson, {
          'address': 'addr-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'category': 'Centralized Exchange',
          'tags': <String>[],
        });
        expect(v5EmptyTagsJson.containsKey('socials'), isFalse);
        final redecodedV5 = Identity.fromJson(v5EmptyTagsJson);
        expect(redecodedV5.tags, isEmpty);
        expect(redecodedV5.toJson(), v5EmptyTagsJson);

        const v5OmittedTags = Identity(
          address: 'addr-1',
          type: 'exchange',
          name: 'Binance 1',
        );
        expect(v5OmittedTags.toJson(), {
          'address': 'addr-1',
          'type': 'exchange',
          'name': 'Binance 1',
        });

        const legacyBatch = ResolvedBatchIdentity(
          address: 'addr',
          type: 'exchange',
          socials: {},
        );
        final legacyBatchJson = legacyBatch.toJson();
        expect(legacyBatchJson, {
          'address': 'addr',
          'type': 'exchange',
          'socials': <String, Object?>{},
        });
        final redecodedBatch = ResolvedBatchIdentity.fromJson(legacyBatchJson);
        expect(redecodedBatch.address, 'addr');
        expect(redecodedBatch.type, 'exchange');
        expect(redecodedBatch.socials, isEmpty);

        const legacyBatchDefault = ResolvedBatchIdentity(
          address: 'addr',
          type: 'exchange',
        );
        final redecodedBatchDefault = ResolvedBatchIdentity.fromJson(
          legacyBatchDefault.toJson(),
        );
        expect(redecodedBatchDefault.address, 'addr');
        expect(redecodedBatchDefault.type, 'exchange');
      },
    );

    expectJsonRoundTrip(
      'UnresolvedBatchIdentity roundtrips official Helius v5 shape',
      {
        'address': null,
        'type': 'unknown',
        'inputDomain': 'nonexistent-xyz.sol',
        'unresolved': true,
      },
      UnresolvedBatchIdentity.fromJson,
      (value) => value.toJson(),
    );

    test('Identity preserves both v5 and legacy fields when combined', () {
      final identity = Identity.fromJson({
        'address': 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
        'type': 'exchange',
        'name': 'Binance 1',
        'category': 'Centralized Exchange',
        'tags': ['Centralized Exchange', 'Hot Wallet'],
        'pfpUrl': 'https://example.com/pfp.png',
        'domain': 'binance.sol',
        'socials': {'twitter': '@binance'},
      });

      expect(identity.address, 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664');
      expect(identity.type, 'exchange');
      expect(identity.name, 'Binance 1');
      expect(identity.category, 'Centralized Exchange');
      expect(identity.tags, ['Centralized Exchange', 'Hot Wallet']);
      expect(identity.pfpUrl, 'https://example.com/pfp.png');
      expect(identity.domain, 'binance.sol');
      expect(identity.socials, {'twitter': '@binance'});
    });

    test('Identity.fromJson rejects empty and malformed payloads', () {
      for (final bad in <Map<String, Object?>>[
        {},
        {'error': 'not found'},
        {'address': 'wallet-1'},
        {'address': 'wallet-1', 'type': 'exchange'},
        {'type': 'exchange', 'name': 'Binance 1'},
        {
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'tags': 'Centralized Exchange',
        },
        {
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'tags': ['ok', 123],
        },
        {
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'tags': [null],
        },
        {'name': 'Alice', 'socials': 'twitter'},
        {
          'name': 'Alice',
          'socials': ['twitter'],
        },
      ]) {
        expect(
          () => Identity.fromJson(bad),
          throwsFormatException,
          reason: 'expected FormatException for $bad',
        );
      }

      for (final wrongType in <Map<String, Object?>>[
        {'address': 123, 'type': 'exchange', 'name': 'Binance 1'},
        {'address': 'wallet-1', 'type': 123, 'name': 'Binance 1'},
        {'address': 'wallet-1', 'type': 'exchange', 'name': 123},
        {
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'category': 42,
        },
        {'name': 'Alice', 'pfpUrl': 42, 'socials': <String, Object?>{}},
        {'name': 'Alice', 'domain': false, 'socials': <String, Object?>{}},
      ]) {
        expect(
          () => Identity.fromJson(wrongType),
          throwsA(isA<TypeError>()),
          reason: 'expected TypeError for $wrongType',
        );
      }
    });

    test('BatchIdentityResult.fromJson validates resolved and unresolved '
        'shapes strictly', () {
      final explicitResolved = BatchIdentityResult.fromJson({
        'address': 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
        'type': 'exchange',
        'name': 'Binance 1',
        'category': 'Centralized Exchange',
        'tags': <String>[],
        'unresolved': false,
      });
      expect(explicitResolved, isA<ResolvedBatchIdentity>());
      final resolved = explicitResolved as ResolvedBatchIdentity;
      expect(resolved.category, 'Centralized Exchange');
      expect(resolved.tags, isEmpty);
      expect(resolved.socials, isEmpty);
      expect(resolved.unresolved, isFalse);

      for (final bad in <Map<String, Object?>>[
        // Resolved missing address, type, or name (without legacy socials).
        {'type': 'exchange', 'name': 'Binance 1'},
        {'address': 'wallet-1', 'name': 'Binance 1'},
        {'address': 'wallet-1', 'type': 'exchange'},
        // Resolved with malformed tags or socials.
        {
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'tags': 'not-a-list',
        },
        {
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'tags': [1],
        },
        {
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'socials': 'not-a-map',
        },
        // Unresolved missing inputDomain or violating invariants.
        {'address': null, 'type': 'unknown', 'unresolved': true},
        {
          'address': 'wallet-1',
          'type': 'unknown',
          'inputDomain': 'foo.sol',
          'unresolved': true,
        },
        {
          'address': null,
          'type': 'exchange',
          'inputDomain': 'foo.sol',
          'unresolved': true,
        },
      ]) {
        expect(
          () => BatchIdentityResult.fromJson(bad),
          throwsFormatException,
          reason: 'expected FormatException for $bad',
        );
      }

      expect(
        () => ResolvedBatchIdentity.fromJson({
          'address': 'wallet-1',
          'type': 'exchange',
          'name': 'Binance 1',
          'unresolved': true,
        }),
        throwsFormatException,
      );
      expect(
        () => UnresolvedBatchIdentity.fromJson({
          'address': null,
          'type': 'unknown',
          'inputDomain': 'foo.sol',
          'unresolved': false,
        }),
        throwsFormatException,
      );
      expect(
        () => BatchIdentityResult.fromJson({
          'address': null,
          'type': 'unknown',
          'inputDomain': 'foo.sol',
          'unresolved': 'true',
        }),
        throwsA(isA<TypeError>()),
      );
    });

    expectJsonRoundTrip(
      'WalletTokenBalance roundtrips',
      {
        'mint': 'mint-1',
        'amount': 42,
        'decimals': 6,
        'tokenAccount': 'token-account-1',
      },
      WalletTokenBalance.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'WalletBalances roundtrips nested balances',
      {
        'nativeBalance': 12345,
        'tokens': [
          {
            'mint': 'mint-1',
            'amount': 42,
            'decimals': 6,
            'tokenAccount': 'token-account-1',
          },
        ],
      },
      WalletBalances.fromJson,
      (value) => value.toJson(),
    );

    final enhancedTransactionJson = {
      'description': 'swap',
      'type': 'SWAP',
      'source': 'JUPITER',
      'fee': 5000,
      'feePayer': 123,
      'signature': 'sig-1',
      'slot': 99,
      'timestamp': 1234567890,
      'nativeTransfers': [
        {'fromUserAccount': 'from', 'toUserAccount': 'to', 'amount': 1},
      ],
      'tokenTransfers': [
        {
          'fromUserAccount': 'from',
          'toUserAccount': 'to',
          'fromTokenAccount': 'from-token',
          'toTokenAccount': 'to-token',
          'tokenAmount': 2,
          'mint': 'mint-1',
          'tokenStandard': 'FungibleToken',
        },
      ],
      'accountData': [
        {
          'account': 'acct-1',
          'nativeBalanceChange': {'delta': 1},
          'tokenBalanceChanges': [
            {
              'mint': 'mint-1',
              'rawTokenAmount': 2,
              'decimals': 6,
              'userAccount': 'user',
              'tokenAccount': 'token',
            },
          ],
        },
      ],
      'instructions': [
        {
          'accounts': ['a', 'b'],
          'data': 'deadbeef',
          'programId': 'program-1',
          'innerInstructions': {'child': true},
        },
      ],
      'events': {'swap': true},
    };

    expectJsonRoundTrip(
      'WalletHistory roundtrips nested enhanced transactions',
      {
        'transactions': [enhancedTransactionJson],
      },
      WalletHistory.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'WalletTransfer roundtrips',
      {
        'signature': 'sig-1',
        'timestamp': 1234567890,
        'from': 'from',
        'to': 'to',
        'amount': 99,
        'mint': 'mint-1',
      },
      WalletTransfer.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'FundedByTransaction roundtrips',
      {
        'signature': 'sig-1',
        'source': 'airdrop',
        'amount': 500,
        'timestamp': 1234567890,
      },
      FundedByTransaction.fromJson,
      (value) => value.toJson(),
    );

    expectJsonRoundTrip(
      'FundedByResult roundtrips',
      {
        'transactions': [
          {
            'signature': 'sig-1',
            'source': 'airdrop',
            'amount': 500,
            'timestamp': 1234567890,
          },
        ],
      },
      FundedByResult.fromJson,
      (value) => value.toJson(),
    );
  });
}
