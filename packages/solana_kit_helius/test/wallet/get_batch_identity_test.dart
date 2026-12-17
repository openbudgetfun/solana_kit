import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:test/test.dart';

void main() {
  group('WalletClient.getBatchIdentity', () {
    test(
      'sends POST to /v0/addresses/identity and parses official v5 mixed batch',
      () async {
        final client = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/v0/addresses/identity');
          expect(request.url.queryParameters['api-key'], isNotEmpty);
          final body = jsonDecode(request.body) as Map<String, Object?>;
          final addresses = (body['addresses']! as List<Object?>)
              .cast<String>();
          expect(addresses, [
            'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
            'toly.sol',
            'nonexistent-xyz.sol',
          ]);
          return http.Response(
            jsonEncode(<Object?>[
              <String, Object?>{
                'address': 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
                'type': 'exchange',
                'name': 'Binance 1',
                'category': 'Centralized Exchange',
                'tags': ['Centralized Exchange'],
              },
              <String, Object?>{
                'address': '7v91N7iZ9mNicL8WfG6cgSCKyRXydQjLh6UYBWwm6y1Q',
                'type': 'wallet',
                'name': 'toly',
                'category': 'Key Opinion Leader',
                'tags': ['Key Opinion Leader'],
                'inputDomain': 'toly.sol',
              },
              // A domain that does not resolve still gets an entry, in order.
              <String, Object?>{
                'address': null,
                'type': 'unknown',
                'inputDomain': 'nonexistent-xyz.sol',
                'unresolved': true,
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final helius = createHelius(
          HeliusConfig(apiKey: 'test-key'),
          client: client,
        );

        final identities = await helius.wallet.getBatchIdentity(
          const GetBatchIdentityRequest(
            addresses: [
              'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
              'toly.sol',
              'nonexistent-xyz.sol',
            ],
          ),
        );

        expect(identities, hasLength(3));

        final binance = identities[0] as ResolvedBatchIdentity;
        expect(binance.unresolved, isFalse);
        expect(binance.address, 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664');
        expect(binance.type, 'exchange');
        expect(binance.name, 'Binance 1');
        expect(binance.category, 'Centralized Exchange');
        expect(binance.tags, ['Centralized Exchange']);
        expect(binance.inputDomain, isNull);
        expect(binance.socials, isEmpty);

        final toly = identities[1] as ResolvedBatchIdentity;
        expect(toly.unresolved, isFalse);
        expect(toly.address, '7v91N7iZ9mNicL8WfG6cgSCKyRXydQjLh6UYBWwm6y1Q');
        expect(toly.type, 'wallet');
        expect(toly.name, 'toly');
        expect(toly.category, 'Key Opinion Leader');
        expect(toly.tags, ['Key Opinion Leader']);
        expect(toly.inputDomain, 'toly.sol');
        expect(toly.socials, isEmpty);

        final unresolved = identities[2] as UnresolvedBatchIdentity;
        expect(unresolved.unresolved, isTrue);
        expect(unresolved.address, isNull);
        expect(unresolved.type, 'unknown');
        expect(unresolved.inputDomain, 'nonexistent-xyz.sol');
      },
    );

    test('preserves legacy socials/domain/pfpUrl batch entries', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode(<Object?>[
            <String, Object?>{
              'address': 'wallet-addr-1',
              'type': 'exchange',
              'name': 'Alice',
              'pfpUrl': 'https://example.com/alice.png',
              'domain': 'alice.sol',
              'inputDomain': 'alice.sol',
              'socials': <String, Object?>{'twitter': '@alice'},
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      final identities = await helius.wallet.getBatchIdentity(
        const GetBatchIdentityRequest(addresses: ['alice.sol']),
      );

      final resolved = identities.single as ResolvedBatchIdentity;
      expect(resolved.address, 'wallet-addr-1');
      expect(resolved.type, 'exchange');
      expect(resolved.name, 'Alice');
      expect(resolved.pfpUrl, 'https://example.com/alice.png');
      expect(resolved.domain, 'alice.sol');
      expect(resolved.inputDomain, 'alice.sol');
      expect(resolved.socials, {'twitter': '@alice'});
      expect(resolved.tags, isEmpty);
    });

    test('throws on malformed batch identity entry', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode(<Object?>[
            <String, Object?>{
              'address': 'wallet-addr-1',
              'type': 'exchange',
              'name': 'Alice',
              'tags': [42],
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      await expectLater(
        helius.wallet.getBatchIdentity(
          const GetBatchIdentityRequest(addresses: ['wallet-addr-1']),
        ),
        throwsFormatException,
      );
    });

    test('throws on HTTP error', () async {
      final client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      expect(
        () => helius.wallet.getBatchIdentity(
          const GetBatchIdentityRequest(addresses: ['addr1']),
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}
