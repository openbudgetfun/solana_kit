import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_errors/solana_kit_errors.dart';
import 'package:solana_kit_helius/src/internal/rest_client.dart';
import 'package:test/test.dart';

void main() {
  group('RestClient contract', () {
    for (final method in ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']) {
      test(
        'does not disclose credentials from a $method connection exception',
        () async {
          final client = RestClient(
            baseUrl: 'https://rest-user:rest-password@example.com/?api-key=secret-key',
            client: MockClient((request) async {
              throw http.ClientException(
                'Failed to connect to ${request.url}',
                request.url,
              );
            }),
          );
          final response = switch (method) {
            'GET' => client.get('/test'),
            'POST' => client.post('/test'),
            'PUT' => client.put('/test'),
            'PATCH' => client.patch('/test'),
            _ => client.delete('/test'),
          };

          await expectLater(
            response,
            throwsA(
              isA<http.ClientException>()
                  .having(
                    (error) => error.toString(),
                    'message',
                    isNot(contains('secret-key')),
                  )
                  .having(
                    (error) => error.toString(),
                    'message',
                    isNot(contains('rest-password')),
                  )
                  .having(
                    (error) => error.toString(),
                    'message',
                    isNot(contains('rest-user')),
                  ),
            ),
          );
        },
      );
    }

    test('GET merges query parameters with base URLs', () async {
      late http.Request capturedRequest;
      final client = RestClient(
        baseUrl: 'https://api.helius.xyz/v0?api-key=test-key',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({'ok': true}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final response = await client.get(
        '/addresses/demo/balances',
        queryParameters: {'limit': '25', 'cursor': 'next-page'},
      );

      expect(response, {'ok': true});
      expect(capturedRequest.method, 'GET');
      expect(capturedRequest.headers['accept'], 'application/json');
      expect(
        capturedRequest.url.toString(),
        'https://api.helius.xyz/v0/addresses/demo/balances?api-key=test-key&limit=25&cursor=next-page',
      );
    });

    test(
      'POST, PUT, and PATCH send JSON bodies with canonical headers',
      () async {
        final requests = <http.Request>[];
        final client = RestClient(
          baseUrl: 'https://api.helius.xyz',
          client: MockClient((request) async {
            requests.add(request);
            return http.Response(
              jsonEncode({'ok': true}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        await client.post(
          '/v0/webhooks',
          body: {'webhookURL': 'https://example.com'},
        );
        await client.put('/v0/webhooks/123', body: {'status': 'active'});
        await client.patch('/v0/webhooks/123', body: {'isActive': false});

        expect(requests, hasLength(3));
        expect(requests[0].method, 'POST');
        expect(requests[1].method, 'PUT');
        expect(requests[2].method, 'PATCH');
        expect(
          requests.first.headers,
          containsPair('content-type', 'application/json; charset=utf-8'),
        );
        expect(jsonDecode(requests[0].body), {
          'webhookURL': 'https://example.com',
        });
        expect(jsonDecode(requests[1].body), {'status': 'active'});
        expect(jsonDecode(requests[2].body), {'isActive': false});
      },
    );

    test('DELETE returns null for empty success bodies', () async {
      final client = RestClient(
        baseUrl: 'https://api.helius.xyz',
        client: MockClient((request) async {
          expect(request.method, 'DELETE');
          return http.Response('', 204);
        }),
      );

      final response = await client.delete('/v0/webhooks/123');
      expect(response, isNull);
    });

    test('uses the reason phrase for empty non-2xx responses', () async {
      final client = RestClient(
        baseUrl: 'https://api.helius.xyz',
        client: MockClient(
          (_) async =>
              http.Response('', 503, reasonPhrase: 'Service Unavailable'),
        ),
      );

      await expectLater(
        client.get('/v0/addresses/demo/balances'),
        throwsA(
          isA<SolanaError>().having(
            (error) => error.context['message'],
            'message',
            'Service Unavailable',
          ),
        ),
      );
    });

    test('throws SolanaError for non-2xx responses', () async {
      final client = RestClient(
        baseUrl: 'https://api.helius.xyz',
        client: MockClient(
          (_) async => http.Response('denied', 403, reasonPhrase: 'Forbidden'),
        ),
      );

      await expectLater(
        client.get('/v0/addresses/demo/balances'),
        throwsA(
          isA<SolanaError>()
              .having(
                (error) => error.code,
                'code',
                SolanaErrorCode.heliusRestError,
              )
              .having(
                (error) => error.context[SolanaErrorContextKeys.operation],
                'operation',
                'heliusRest',
              )
              .having(
                (error) => error.context[SolanaErrorContextKeys.statusCode],
                'statusCode',
                403,
              )
              .having((error) => error.context['message'], 'message', 'denied'),
        ),
      );
    });

    test(
      'postUri redacts secret, access-key, password, userinfo, and malformed '
      'query values in ClientException',
      () async {
        const sentinel = 'PROBE_REST_URI_42';
        final rawUrls = [
          'https://user:$sentinel@example.invalid/fast?secret=$sentinel&access-key=$sentinel&password=$sentinel&api-key=$sentinel',
          'https://user:$sentinel@example.invalid/fast?secret=%FF$sentinel&api-key=$sentinel',
        ];
        for (final rawUrl in rawUrls) {
          final client = RestClient(
            baseUrl: 'https://example.invalid',
            client: MockClient((request) async {
              throw http.ClientException('boom ${request.url}', request.url);
            }),
          );

          await expectLater(
            client.postUri(Uri.parse(rawUrl), body: {'a': 1}),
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
            reason: 'rawUrl=$rawUrl',
          );
        }
      },
    );

    test(
      'postUri does not leak echoed credentials in FormatException on HTTP 200 '
      'malformed JSON',
      () async {
        const sentinel = 'PROBE_REST_JSON_42';
        const echoedUrl =
            'https://user:$sentinel@example.invalid/fast?secret=$sentinel&api-key=$sentinel';
        final client = RestClient(
          baseUrl: 'https://example.invalid',
          client: MockClient(
            (_) async => http.Response('not-json $echoedUrl', 200),
          ),
        );

        await expectLater(
          client.postUri(
            Uri.parse('https://example.invalid/fast?secret=$sentinel'),
            body: {'a': 1},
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
