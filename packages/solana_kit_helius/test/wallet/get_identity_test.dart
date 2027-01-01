import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:test/test.dart';

void main() {
  group('WalletClient.getIdentity', () {
    test(
      'sends GET to /v0/addresses/{addr}/identity and deserializes v5 payload',
      () async {
        final client = MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/v0/addresses/wallet-addr/identity');
          expect(request.url.queryParameters['api-key'], isNotEmpty);
          return http.Response(
            jsonEncode(<String, Object?>{
              'address': 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
              'type': 'exchange',
              'name': 'Binance 1',
              'category': 'Centralized Exchange',
              'tags': ['Centralized Exchange'],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final helius = createHelius(
          HeliusConfig(apiKey: 'test-key'),
          client: client,
        );

        final identity = await helius.wallet.getIdentity(
          const GetIdentityRequest(address: 'wallet-addr'),
        );

        expect(
          identity.address,
          'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
        );
        expect(identity.type, 'exchange');
        expect(identity.name, 'Binance 1');
        expect(identity.category, 'Centralized Exchange');
        expect(identity.tags, ['Centralized Exchange']);
        expect(identity.socials, isEmpty);
      },
    );

    test('preserves legacy socials/domain/pfpUrl profile payloads', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'name': 'Alice',
            'pfpUrl': 'https://example.com/alice.png',
            'domain': 'alice.sol',
            'socials': <String, Object?>{'twitter': '@alice'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      final identity = await helius.wallet.getIdentity(
        const GetIdentityRequest(address: 'wallet-addr'),
      );

      expect(identity.name, 'Alice');
      expect(identity.pfpUrl, 'https://example.com/alice.png');
      expect(identity.domain, 'alice.sol');
      expect(identity.socials, {'twitter': '@alice'});
      expect(identity.tags, isEmpty);
    });

    test('encodes the wallet address as one path segment', () async {
      late Uri captured;
      final client = MockClient((request) async {
        captured = request.url;
        return http.Response(
          jsonEncode(<String, Object?>{
            'address': 'wallet-addr',
            'type': 'wallet',
            'name': 'Wallet',
            'category': 'Wallet',
            'tags': <String>[],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      await helius.wallet.getIdentity(
        const GetIdentityRequest(
          address: '../../v1/x?api-key=attacker#',
        ),
      );

      expect(captured.pathSegments, [
        'v0',
        'addresses',
        '../../v1/x?api-key=attacker#',
        'identity',
      ]);
      expect(captured.queryParameters, {'api-key': 'test-key'});
    });

    test('rejects empty and dot-segment wallet addresses', () async {
      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      for (final address in ['', '.', '..']) {
        await expectLater(
          helius.wallet.getIdentity(GetIdentityRequest(address: address)),
          throwsA(isA<ArgumentError>()),
        );
      }
    });

    test('throws on malformed identity response payload', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'address': 'HXsKP7wrBWaQ8T2Vtjry3Nj3oUgwYcqq9vrHDM12G664',
            'type': 'exchange',
            'name': 'Binance 1',
            'tags': ['valid', 123],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      await expectLater(
        helius.wallet.getIdentity(
          const GetIdentityRequest(address: 'wallet-addr'),
        ),
        throwsFormatException,
      );
    });

    test('throws on HTTP error', () async {
      final client = MockClient((request) async {
        return http.Response('Not Found', 404);
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      expect(
        () => helius.wallet.getIdentity(
          const GetIdentityRequest(address: 'unknown-addr'),
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}
