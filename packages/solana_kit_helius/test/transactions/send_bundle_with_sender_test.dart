import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_addresses/solana_kit_addresses.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:solana_kit_helius/src/internal/json_rpc_client.dart';
import 'package:solana_kit_keys/solana_kit_keys.dart';
import 'package:solana_kit_transactions/solana_kit_transactions.dart';
import 'package:test/test.dart';

void main() {
  group('sendBundleWithSender', () {
    test('throws before submitting without a key or a proxy url', () async {
      // Upstream v5.0.0 #421: senderFastUrl throws when the target has
      // neither an API key nor a url, before any request is made.
      expect(
        () => senderFastUrl(swqosOnly: false, mevProtect: false),
        throwsArgumentError,
      );
    });

    for (final status in ['processed', 'confirmed', 'finalized']) {
      test(
        'rejects a failed bundle transaction at $status commitment',
        () async {
          final httpClient = MockClient(
            (request) async => http.Response('{"result":"bundle-id"}', 200),
          );
          final rpcClient = JsonRpcClient(
            url: 'https://api.helius-rpc.com',
            client: MockClient((request) async {
              final body = jsonDecode(request.body) as Map<String, Object?>;

              return http.Response(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': body['id'],
                  'result': {
                    'value': [
                      {
                        'confirmationStatus': status,
                        'err': {
                          'InstructionError': [
                            0,
                            {'Custom': 6001},
                          ],
                        },
                      },
                    ],
                  },
                }),
                200,
              );
            }),
          );

          await expectLater(
            sendBundleWithSender(
              httpClient,
              rpcClient,
              [_signedTx(1)],
              senderTarget: const SenderTarget(apiKey: 'test-key'),
              options: const SendBundleOptions(
                pollTimeoutMs: 50,
                pollIntervalMs: 1,
              ),
            ),
            throwsA(
              isA<SolanaError>().having(
                (error) => error.code,
                'code',
                SolanaErrorCode.instructionErrorCustom,
              ),
            ),
          );
        },
      );
    }

    test('posts a sendBundle request through the mainnet gateway', () async {
      final requests = <http.Request>[];
      final httpClient = MockClient((request) async {
        requests.add(request);
        expect(
          request.url.toString(),
          'https://mainnet.helius-rpc.com/fast?api-key=test-key',
        );
        final body = jsonDecode(request.body) as Map<String, Object?>;
        expect(body['method'], 'sendBundle');
        expect(body['jsonrpc'], '2.0');
        final params = body['params']! as List<Object?>;
        expect(params[0], isA<List<Object?>>());
        return http.Response(
          jsonEncode(<String, Object?>{
            'jsonrpc': '2.0',
            'id': '1',
            'result': 'bundle-id',
          }),
          200,
        );
      });

      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, Object?>;
          expect(body['method'], 'getSignatureStatuses');
          return http.Response(
            jsonEncode(<String, Object?>{
              'jsonrpc': '2.0',
              'id': 1,
              'result': {
                'value': [
                  {'confirmationStatus': 'confirmed', 'err': null},
                ],
              },
            }),
            200,
          );
        }),
      );

      final sigs = await sendBundleWithSender(httpClient, rpcClient, [
        _signedTx(1),
        _signedTx(2),
      ], senderTarget: const SenderTarget(apiKey: 'test-key'));

      expect(requests, hasLength(1));
      expect(sigs, [_expectedSig(1), _expectedSig(2)]);
    });

    test('rejects empty bundles and bundles larger than 5', () async {
      final httpClient = MockClient(
        (request) async => http.Response('{}', 200),
      );
      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient((request) async => http.Response('{}', 200)),
      );
      const target = SenderTarget(apiKey: 'test-key');
      expect(
        () => sendBundleWithSender(
          httpClient,
          rpcClient,
          [],
          senderTarget: target,
        ),
        throwsArgumentError,
      );
      expect(
        () => sendBundleWithSender(
          httpClient,
          rpcClient,
          List.generate(6, _signedTx),
          senderTarget: target,
        ),
        throwsArgumentError,
      );
    });

    test('surfaces RPC errors from the Sender endpoint', () async {
      final httpClient = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'jsonrpc': '2.0',
            'id': '1',
            'error': {'code': -32601, 'message': 'method not found'},
          }),
          200,
        );
      });
      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient((request) async => http.Response('{}', 200)),
      );
      expect(
        () => sendBundleWithSender(httpClient, rpcClient, [
          _signedTx(1),
        ], senderTarget: const SenderTarget(apiKey: 'test-key')),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('method not found'),
          ),
        ),
      );
    });

    test('throws on a non-200 HTTP response from Sender', () async {
      final httpClient = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'jsonrpc': '2.0',
            'id': '1',
            'result': 'bundle-id',
          }),
          500,
        );
      });
      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient((request) async => http.Response('{}', 200)),
      );
      await expectLater(
        sendBundleWithSender(httpClient, rpcClient, [
          _signedTx(1),
        ], senderTarget: const SenderTarget(apiKey: 'test-key')),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Sender bundle HTTP 500'),
          ),
        ),
      );
    });

    test('polls getSignatureStatuses until the bundle confirms', () async {
      var statusCalls = 0;
      final httpClient = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'jsonrpc': '2.0',
            'id': '1',
            'result': 'bundle-id',
          }),
          200,
        );
      });
      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient((request) async {
          statusCalls++;
          return http.Response(
            jsonEncode(<String, Object?>{
              'jsonrpc': '2.0',
              'id': 1,
              'result': {
                'value': [
                  {
                    'confirmationStatus': statusCalls == 1
                        ? 'processed'
                        : 'finalized',
                  },
                ],
              },
            }),
            200,
          );
        }),
      );

      final sigs = await sendBundleWithSender(
        httpClient,
        rpcClient,
        [_signedTx(1)],
        senderTarget: const SenderTarget(apiKey: 'test-key'),
        options: const SendBundleOptions(pollIntervalMs: 10),
      );
      expect(statusCalls, 2);
      expect(sigs, [_expectedSig(1)]);
    });

    test('throws when the bundle never confirms', () async {
      final httpClient = MockClient((request) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'jsonrpc': '2.0',
            'id': '1',
            'result': 'bundle-id',
          }),
          200,
        );
      });
      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode(<String, Object?>{
              'jsonrpc': '2.0',
              'id': 1,
              'result': {
                'value': [
                  {'confirmationStatus': 'processed'},
                ],
              },
            }),
            200,
          );
        }),
      );

      await expectLater(
        sendBundleWithSender(
          httpClient,
          rpcClient,
          [_signedTx(1)],
          senderTarget: const SenderTarget(apiKey: 'test-key'),
          options: const SendBundleOptions(
            pollTimeoutMs: 60,
            pollIntervalMs: 20,
          ),
        ),
        throwsA(isA<SolanaError>()),
      );
    });
    test('passes mev-protect through to the bundle endpoint', () async {
      final httpClient = MockClient((request) async {
        expect(request.url.queryParameters['mev-protect'], 'true');
        return http.Response(jsonEncode({'result': 'bundle'}), 200);
      });
      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'result': {
                'value': [
                  {'confirmationStatus': 'confirmed'},
                ],
              },
            }),
            200,
          ),
        ),
      );

      final signatures = await sendBundleWithSender(
        httpClient,
        rpcClient,
        [_signedTx(1)],
        senderTarget: const SenderTarget(apiKey: 'test-key'),
        options: const SendBundleOptions(mevProtect: true, pollIntervalMs: 1),
      );

      expect(signatures, [_expectedSig(1)]);
    });

    test(
      'rejects cleartext proxy URLs before network without leaking secrets',
      () async {
        var httpCalls = 0;
        final httpClient = MockClient((request) async {
          httpCalls++;
          return http.Response('{}', 200);
        });
        final rpcClient = JsonRpcClient(
          url: 'https://api.helius-rpc.com',
          client: httpClient,
        );

        await expectLater(
          sendBundleWithSender(
            httpClient,
            rpcClient,
            [_signedTx(1)],
            senderTarget: const SenderTarget(
              url: 'http://user:pass@proxy.example.com/fast?api-key=secret-1',
            ),
          ),
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.toString(),
              'toString',
              allOf(
                contains('HTTPS'),
                isNot(contains('secret-1')),
                isNot(contains('user:pass')),
              ),
            ),
          ),
        );
        expect(httpCalls, 0);
      },
    );

    test('redacts api-key on transport and HTTP bundle errors', () async {
      final rpcClient = JsonRpcClient(
        url: 'https://api.helius-rpc.com',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      final transportClient = MockClient(
        (request) async => throw http.ClientException('boom', request.url),
      );
      await expectLater(
        sendBundleWithSender(transportClient, rpcClient, [
          _signedTx(1),
        ], senderTarget: const SenderTarget(apiKey: 'bundle-secret-key')),
        throwsA(
          isA<http.ClientException>().having(
            (e) => e.toString(),
            'toString',
            allOf(contains('REDACTED'), isNot(contains('bundle-secret-key'))),
          ),
        ),
      );

      final errorBodyClient = MockClient(
        (request) async => http.Response(
          'error for https://mainnet.helius-rpc.com/fast?api-key=bundle-secret-key',
          500,
        ),
      );
      await expectLater(
        sendBundleWithSender(errorBodyClient, rpcClient, [
          _signedTx(1),
        ], senderTarget: const SenderTarget(apiKey: 'bundle-secret-key')),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains('REDACTED'), isNot(contains('bundle-secret-key'))),
          ),
        ),
      );
    });

    test(
      'redacts proxy secret/access-key/password/userinfo on ClientException '
      'and malformed HTTP 200 JSON',
      () async {
        const sentinel = 'PROBE_BUNDLE_1';
        final rpcClient = JsonRpcClient(
          url: 'https://example.invalid',
          client: MockClient((_) async => http.Response('{}', 200)),
        );
        const proxyTarget = SenderTarget(
          url:
              'https://user:$sentinel@example.invalid/fast'
              '?secret=$sentinel&access-key=$sentinel&password=$sentinel',
          apiKey: sentinel,
        );

        final transportClient = MockClient(
          (request) async =>
              throw http.ClientException('boom ${request.url}', request.url),
        );
        await expectLater(
          sendBundleWithSender(
            transportClient,
            rpcClient,
            [_signedTx(1)],
            senderTarget: proxyTarget,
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
            '<html>bad bundle ${request.url}</html>',
            200,
          ),
        );
        await expectLater(
          sendBundleWithSender(
            malformed200Client,
            rpcClient,
            [_signedTx(1)],
            senderTarget: proxyTarget,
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

Transaction _signedTx(int n) => Transaction(
  messageBytes: Uint8List.fromList(List.generate(64, (i) => i + n)),
  signatures: {
    const Address('11111111111111111111111111111111'): SignatureBytes(
      Uint8List.fromList(List.generate(64, (i) => i + n)),
    ),
  },
);

String _expectedSig(int n) => getSignatureFromTransaction(_signedTx(n)).value;
