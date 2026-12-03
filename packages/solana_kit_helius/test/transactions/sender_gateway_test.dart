import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:test/test.dart';

void main() {
  group('resolveSenderAccess (upstream v5.0.0 #421)', () {
    test('unavailable with a reason on a devnet client', () {
      final access = resolveSenderAccess(
        apiKey: 'test-key',
        isDevnet: true,
      );

      expect(access, isA<SenderUnavailable>());
      expect((access as SenderUnavailable).reason, contains('mainnet'));
    });

    test('unavailable without a key and without a senderUrl', () {
      final access = resolveSenderAccess(apiKey: '', isDevnet: false);

      expect(access, isA<SenderUnavailable>());
      expect(
        (access as SenderUnavailable).reason,
        contains('An API key is required'),
      );
    });

    test('unavailable with an invalid senderUrl', () {
      final access = resolveSenderAccess(
        apiKey: '',
        isDevnet: false,
        senderUrl: 'not a url ::',
      );

      expect(access, isA<SenderUnavailable>());
      expect(
        (access as SenderUnavailable).reason,
        contains('Invalid senderUrl'),
      );
    });

    test('available with a senderUrl proxy and no key', () {
      final access = resolveSenderAccess(
        apiKey: '',
        isDevnet: false,
        senderUrl: 'https://proxy.example.com/fast',
      );

      expect(access, isA<SenderAvailable>());
      final available = access as SenderAvailable;
      expect(available.apiKey, '');
      expect(available.url, 'https://proxy.example.com/fast');
    });

    test('available with a key on mainnet', () {
      final access = resolveSenderAccess(apiKey: 'test-key', isDevnet: false);

      final available = access as SenderAvailable;
      expect(available.apiKey, 'test-key');
      expect(available.url, isNull);
    });

    test('requireSenderTarget throws the reason when unavailable', () {
      const access = SenderUnavailable('Sender is unavailable on devnet.');

      expect(
        () => requireSenderTarget(access),
        throwsA(
          isA<SolanaError>().having(
            (error) => error.context,
            'context',
            containsPair('message', 'Sender is unavailable on devnet.'),
          ),
        ),
      );
    });

    test('requireSenderTarget returns the target when available', () {
      const access = SenderAvailable(apiKey: 'k', url: 'https://proxy/fast');

      final target = requireSenderTarget(access);
      expect(target.apiKey, 'k');
      expect(target.url, 'https://proxy/fast');
    });
  });

  group('senderFastUrl', () {
    test('keeps a proxy URL query string and appends flags after it', () {
      final url = senderFastUrl(
        swqosOnly: true,
        mevProtect: true,
        url: 'https://proxy.example.com/fast?tenant=one',
      );

      expect(
        url,
        startsWith('https://proxy.example.com/fast?tenant=one'),
      );
      expect(url, contains('swqos_only=true'));
      expect(url, contains('mev-protect=true'));
    });

    test('defaults to the gateway with the api key', () {
      final url = senderFastUrl(
        swqosOnly: false,
        mevProtect: false,
        apiKey: 'abc',
      );

      expect(
        url,
        'https://mainnet.helius-rpc.com/fast?api-key=abc',
      );
    });
  });

  group('determineTipSol clamps (upstream v5.0.0 #419)', () {
    test('caps the derived tip at maxTipLamports', () async {
      final tip = await determineTipSol(
        swqosOnly: false,
        maxTipLamports: 2000000,
        fetchTipFloor: () async => 0.005,
        toLamports: (sol) => BigInt.from((sol * 1e9).round()),
      );

      // 0.005 SOL = 5,000,000 lamports, capped at 2,000,000.
      expect(tip, BigInt.from(2000000));
    });

    test('returns the floor value when within bounds', () async {
      final tip = await determineTipSol(
        swqosOnly: false,
        maxTipLamports: 2000000,
        fetchTipFloor: () async => 0.0015,
        toLamports: (sol) => BigInt.from((sol * 1e9).round()),
      );

      expect(tip, BigInt.from(1500000));
    });

    test('throws when the ceiling is below the tier minimum', () {
      expect(
        () => determineTipSol(
          swqosOnly: false,
          maxTipLamports: 100,
          fetchTipFloor: () async => 0.0015,
        ),
        throwsArgumentError,
      );
    });

    test('raises a below-minimum converted tip to the tier minimum', () async {
      // A feed floor that converts below the tier minimum is clamped up to
      // the Sender Max minimum.
      final tip = await determineTipSol(
        swqosOnly: false,
        maxTipLamports: 2000000,
        fetchTipFloor: () async => 0.0021,
        // A scaled converter that lands under the minimum exercises the
        // clamp branch.
        toLamports: (sol) => BigInt.from((sol * 1e6).round()),
      );

      expect(tip, BigInt.from(minTipLamportsMax));
    });
  });

  group('fetchTipFloor75th cache and timeout (upstream v5.0.0 #415)', () {
    test('a stalled feed returns null within the 2-second timeout', () async {
      final client = MockClient((request) async {
        await Future<void>.delayed(const Duration(seconds: 5));
        return http.Response('[]', 200);
      });

      final started = DateTime.now();
      final floor = await fetchTipFloor75th(client: client);
      final elapsed = DateTime.now().difference(started);

      expect(floor, isNull);
      expect(
        elapsed.inMilliseconds,
        lessThan(3000),
        reason: 'the fetch gives up at 2 seconds instead of hanging',
      );
    });
  });
}
