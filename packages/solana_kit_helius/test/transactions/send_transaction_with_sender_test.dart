import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:test/test.dart';

void main() {
  group('TransactionsClient.sendTransactionWithSender', () {
    test(
      'sends POST to mainnet gateway without swqos_only by default',
      () async {
        late Uri capturedUrl;
        final client = MockClient((request) async {
          capturedUrl = request.url;
          expect(request.method, 'POST');
          final body = jsonDecode(request.body) as Map<String, Object?>;
          expect(body['method'], 'sendTransaction');
          expect(body['jsonrpc'], '2.0');
          final params = body['params']! as List<Object?>;
          expect(params[0], 'base64-tx-data');
          final options = params[1]! as Map<String, Object?>;
          expect(options, {
            'encoding': 'base64',
            'skipPreflight': true,
            'maxRetries': 0,
          });
          return http.Response(
            jsonEncode(<String, Object?>{
              'jsonrpc': '2.0',
              'id': 1,
              'result': 'sig-sender',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final helius = createHelius(
          HeliusConfig(apiKey: 'test-key'),
          client: client,
        );

        final signature = await helius.transactions.sendTransactionWithSender(
          const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
        );

        expect(signature, 'sig-sender');
        expect(
          capturedUrl.toString(),
          'https://mainnet.helius-rpc.com/fast?api-key=test-key',
        );
      },
    );

    test('adds swqos_only only when requested', () async {
      late Uri capturedUrl;
      final client = MockClient((request) async {
        capturedUrl = request.url;
        return http.Response(
          jsonEncode({'jsonrpc': '2.0', 'id': 1, 'result': 'sig-swqos'}),
          200,
        );
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      final signature = await helius.transactions.sendTransactionWithSender(
        const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
        swqosOnly: true,
      );

      expect(signature, 'sig-swqos');
      expect(
        capturedUrl.toString(),
        'https://mainnet.helius-rpc.com/fast?swqos_only=true&api-key=test-key',
      );
    });

    test('supports per-call mevProtect override including false', () async {
      final urls = <Uri>[];
      final client = MockClient((request) async {
        urls.add(request.url);
        return http.Response(
          jsonEncode({'jsonrpc': '2.0', 'id': 1, 'result': 'sig-mev'}),
          200,
        );
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key', mevProtect: true),
        client: client,
      );

      await helius.transactions.sendTransactionWithSender(
        const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
      );
      await helius.transactions.sendTransactionWithSender(
        const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
        mevProtect: false,
      );

      expect(urls[0].queryParameters['mev-protect'], 'true');
      expect(urls[1].queryParameters.containsKey('mev-protect'), isFalse);
    });

    test('routes end-to-end to a senderUrl proxy preserving query and escaping key', () async {
      late Uri capturedUrl;
      final client = MockClient((request) async {
        capturedUrl = request.url;
        return http.Response(
          jsonEncode({'jsonrpc': '2.0', 'id': 1, 'result': 'sig-proxy'}),
          200,
        );
      });

      final helius = createHelius(
        HeliusConfig(
          apiKey: 'a&b=c',
          senderUrl: 'https://proxy.example.com/fast?tenant=one',
        ),
        client: client,
      );

      final sig = await helius.transactions.sendTransactionWithSender(
        const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
        swqosOnly: true,
        mevProtect: true,
      );

      expect(sig, 'sig-proxy');
      expect(
        capturedUrl.toString(),
        'https://proxy.example.com/fast'
        '?tenant=one&swqos_only=true&mev-protect=true&api-key=a%26b%3Dc',
      );
    });

    test(
      'rejects devnet clients before any network call even with senderUrl',
      () async {
        var httpCalls = 0;
        final client = MockClient((request) async {
          httpCalls++;
          return http.Response(jsonEncode('sig'), 200);
        });

        for (final config in [
          HeliusConfig(apiKey: 'test-key', cluster: HeliusCluster.devnet),
          HeliusConfig(
            senderUrl: 'https://proxy.example.com/fast',
            cluster: HeliusCluster.devnet,
          ),
        ]) {
          final helius = createHelius(config, client: client);
          await expectLater(
            helius.transactions.sendTransactionWithSender(
              const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
            ),
            throwsA(
              isA<SolanaError>().having(
                (e) => e.context['message'],
                'message',
                senderMainnetOnlyMessage,
              ),
            ),
          );
        }

        expect(httpCalls, 0);
      },
    );

    test(
      'rejects cleartext senderUrl before network without leaking credentials',
      () async {
        var httpCalls = 0;
        final client = MockClient((request) async {
          httpCalls++;
          return http.Response(jsonEncode('sig'), 200);
        });

        final helius = createHelius(
          HeliusConfig(
            senderUrl:
                'http://user:pass@proxy.example.com/fast?api-key=secret-key',
          ),
          client: client,
        );

        await expectLater(
          helius.transactions.sendTransactionWithSender(
            const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
          ),
          throwsA(
            isA<SolanaError>().having(
              (e) => e.context['message'].toString(),
              'message',
              allOf(
                contains('HTTPS'),
                isNot(contains('secret-key')),
                isNot(contains('user:pass')),
              ),
            ),
          ),
        );
        expect(httpCalls, 0);
      },
    );

    test('redacts api-key on transport and HTTP errors', () async {
      final clientExceptionClient = MockClient(
        (request) async => throw http.ClientException('boom', request.url),
      );
      final heliusNetwork = createHelius(
        HeliusConfig(apiKey: 'super-secret-key'),
        client: clientExceptionClient,
      );

      await expectLater(
        heliusNetwork.transactions.sendTransactionWithSender(
          const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
        ),
        throwsA(
          isA<http.ClientException>().having(
            (e) => e.toString(),
            'toString',
            allOf(contains('REDACTED'), isNot(contains('super-secret-key'))),
          ),
        ),
      );

      final httpErrorClient = MockClient(
        (request) async => http.Response(
          'failed for https://mainnet.helius-rpc.com/fast?api-key=super-secret-key',
          503,
        ),
      );
      final heliusHttp = createHelius(
        HeliusConfig(apiKey: 'super-secret-key'),
        client: httpErrorClient,
      );

      await expectLater(
        heliusHttp.transactions.sendTransactionWithSender(
          const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
        ),
        throwsA(
          isA<SolanaError>().having(
            (e) => e.context['message'].toString(),
            'message',
            allOf(contains('REDACTED'), isNot(contains('super-secret-key'))),
          ),
        ),
      );
    });

    test(
      'redacts proxy secret/access-key/password/userinfo on ClientException '
      'and malformed HTTP 200 JSON via RestClient.postUri',
      () async {
        const sentinel = 'PROBE_TX_SENDER_1';
        final config = HeliusConfig(
          apiKey: sentinel,
          senderUrl:
              'https://user:$sentinel@example.invalid/fast'
              '?secret=$sentinel&access-key=$sentinel&password=$sentinel',
        );

        final transportClient = MockClient(
          (request) async =>
              throw http.ClientException('boom ${request.url}', request.url),
        );
        final heliusTransport = createHelius(config, client: transportClient);
        await expectLater(
          heliusTransport.transactions.sendTransactionWithSender(
            const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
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
            '<html>malformed ${request.url}</html>',
            200,
          ),
        );
        final heliusMalformed = createHelius(
          config,
          client: malformed200Client,
        );
        await expectLater(
          heliusMalformed.transactions.sendTransactionWithSender(
            const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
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

    test('handles a bare-string JSON response', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode('sig-bare'), 200);
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      final signature = await helius.transactions.sendTransactionWithSender(
        const BroadcastTransactionRequest(transaction: 'base64-tx-data'),
      );

      expect(signature, 'sig-bare');
    });

    test('throws on JSON-RPC error object', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': {'message': 'sender rejected transaction'},
          }),
          200,
        );
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      expect(
        () => helius.transactions.sendTransactionWithSender(
          const BroadcastTransactionRequest(transaction: 'bad-tx'),
        ),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('sender rejected transaction'),
          ),
        ),
      );
    });

    test('throws on malformed JSON-RPC success response', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'jsonrpc': '2.0'}), 200),
      );
      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      expect(
        () => helius.transactions.sendTransactionWithSender(
          const BroadcastTransactionRequest(transaction: 'bad-tx'),
        ),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('Unexpected Sender response'),
          ),
        ),
      );
    });

    test('throws on HTTP error', () async {
      final client = MockClient((request) async {
        return http.Response('Service Unavailable', 503);
      });

      final helius = createHelius(
        HeliusConfig(apiKey: 'test-key'),
        client: client,
      );

      expect(
        () => helius.transactions.sendTransactionWithSender(
          const BroadcastTransactionRequest(transaction: 'bad-tx'),
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}
