import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:test/test.dart';

void main() {
  group('sendViaSender', () {
    test('posts to the mainnet gateway with the api key', () async {
      late Uri capturedUrl;
      final client = MockClient((request) async {
        capturedUrl = request.url;
        return http.Response(jsonEncode('sig-1'), 200);
      });

      final signature = await sendViaSender(
        'base64-tx',
        target: const SenderTarget(apiKey: 'test-key'),
        swqosOnly: true,
        client: client,
      );

      expect(signature, 'sig-1');
      // Upstream v5.0.0 #421: the gateway /fast endpoint with the key and
      // the SWQOS-only flag.
      expect(
        capturedUrl.toString(),
        'https://mainnet.helius-rpc.com/fast'
        '?swqos_only=true&api-key=test-key',
      );
    });

    test(
      'posts to a senderUrl proxy and appends flags after its query',
      () async {
        late Uri capturedUrl;
        final client = MockClient((request) async {
          capturedUrl = request.url;
          return http.Response(jsonEncode({'result': 'sig-2'}), 200);
        });

        final signature = await sendViaSender(
          'base64-tx',
          target: const SenderTarget(
            url: 'https://proxy.example.com/fast?tenant=one',
          ),
          mevProtect: true,
          client: client,
        );

        expect(signature, 'sig-2');
        // The proxy's own query string survives next to the flags; no api-key
        // is appended when the target has none.
        expect(
          capturedUrl.toString(),
          'https://proxy.example.com/fast'
          '?tenant=one&mev-protect=true',
        );
      },
    );

    test('throws when the target has neither key nor url', () {
      expect(
        () => sendViaSender(
          'base64-tx',
          target: const SenderTarget(),
          client: MockClient((request) async => http.Response('', 200)),
        ),
        throwsArgumentError,
      );
    });

    test('surfaces Sender HTTP errors', () async {
      final client = MockClient((request) async => http.Response('boom', 500));

      expect(
        () => sendViaSender(
          'base64-tx',
          target: const SenderTarget(apiKey: 'test-key'),
          client: client,
        ),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('Sender HTTP 500'),
          ),
        ),
      );
    });

    test('surfaces JSON-RPC errors from the Sender endpoint', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': {'code': -32002, 'message': 'blockhash expired'},
          }),
          200,
        );
      });

      expect(
        () => sendViaSender(
          'base64-tx',
          target: const SenderTarget(apiKey: 'test-key'),
          client: client,
        ),
        throwsA(isA<Exception>()),
      );
    });

    test(
      'rejects cleartext or hostless proxy URLs before network without leaks',
      () async {
        var httpCalls = 0;
        final client = MockClient((request) async {
          httpCalls++;
          return http.Response(jsonEncode('sig'), 200);
        });

        for (final badUrl in [
          'http://user:pass@proxy.example.com/fast?api-key=secret-key',
          'https:///fast?token=secret-token',
        ]) {
          await expectLater(
            sendViaSender(
              'base64-tx',
              target: SenderTarget(url: badUrl),
              client: client,
            ),
            throwsA(
              isA<ArgumentError>().having(
                (e) => e.toString(),
                'toString',
                allOf(
                  contains('Invalid senderUrl'),
                  isNot(contains('secret-')),
                  isNot(contains('user:pass')),
                ),
              ),
            ),
          );
        }
        expect(httpCalls, 0);
      },
    );

    test('redacts api-key in ClientException and HTTP error bodies', () async {
      final networkClient = MockClient(
        (request) async => throw http.ClientException('failed', request.url),
      );
      await expectLater(
        sendViaSender(
          'base64-tx',
          target: const SenderTarget(apiKey: 'secret-key-xyz'),
          client: networkClient,
        ),
        throwsA(
          isA<http.ClientException>().having(
            (e) => e.toString(),
            'toString',
            allOf(contains('REDACTED'), isNot(contains('secret-key-xyz'))),
          ),
        ),
      );

      final httpErrorClient = MockClient(
        (request) async => http.Response(
          'rejected https://mainnet.helius-rpc.com/fast?api-key=secret-key-xyz',
          401,
        ),
      );
      await expectLater(
        sendViaSender(
          'base64-tx',
          target: const SenderTarget(apiKey: 'secret-key-xyz'),
          client: httpErrorClient,
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            allOf(contains('REDACTED'), isNot(contains('secret-key-xyz'))),
          ),
        ),
      );
    });

    test(
      'redacts proxy secret/access-key/password/userinfo on ClientException '
      'and malformed HTTP 200 JSON',
      () async {
        const sentinel = 'PROBE_SENDER_VIA_1';
        const proxyTarget = SenderTarget(
          url:
              'https://user:$sentinel@example.invalid/fast'
              '?secret=$sentinel&access-key=$sentinel&password=$sentinel',
          apiKey: sentinel,
        );

        final networkClient = MockClient(
          (request) async =>
              throw http.ClientException('failed ${request.url}', request.url),
        );
        await expectLater(
          sendViaSender(
            'base64-tx',
            target: proxyTarget,
            client: networkClient,
          ),
          throwsA(
            isA<http.ClientException>()
                .having(
                  (e) => e.toString(),
                  'toString',
                  isNot(contains(sentinel)),
                )
                .having(
                  (e) => e.uri?.toString() ?? '',
                  'uri',
                  allOf(contains('REDACTED'), isNot(contains(sentinel))),
                ),
          ),
        );

        final malformed200Client = MockClient(
          (request) async => http.Response(
            '<html>bad gateway ${request.url}</html>',
            200,
          ),
        );
        await expectLater(
          sendViaSender(
            'base64-tx',
            target: proxyTarget,
            client: malformed200Client,
          ),
          throwsA(
            isA<FormatException>()
                .having((e) => e.source, 'source', isNull)
                .having(
                  (e) => e.toString(),
                  'toString',
                  isNot(contains(sentinel)),
                ),
          ),
        );
      },
    );
  });
}
