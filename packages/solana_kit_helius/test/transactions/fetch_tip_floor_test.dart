import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solana_kit_helius/solana_kit_helius.dart';
import 'package:test/test.dart';

void main() {
  setUp(resetTipFloorCacheForTesting);

  group('fetchTipFloor75th', () {
    test(
      'GETs the Jito tip floor feed and returns the 75th percentile',
      () async {
        late http.Request captured;
        final client = MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode([
              {'landed_tips_75th_percentile': 0.0013},
            ]),
            200,
          );
        });

        expect(await fetchTipFloor75th(client: client), 0.0013);
        // Upstream v5.0.0 #415: the tip floor moved to Jito's public feed.
        expect(captured.method, 'GET');
        expect(captured.url.host, 'bundles.jito.wtf');
        expect(captured.url.path, '/api/v1/bundles/tip_floor');
      },
    );

    test('returns null on a malformed payload', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'unexpected': true}), 200);
      });

      expect(await fetchTipFloor75th(client: client), isNull);
    });

    test('rejects a floor above the plausible maximum', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode([
            {'landed_tips_75th_percentile': 42.0},
          ]),
          200,
        );
      });

      expect(await fetchTipFloor75th(client: client), isNull);
    });

    test('caches separately per custom endpoint', () async {
      var callsA = 0;
      var callsB = 0;
      final client = MockClient((request) async {
        if (request.url.host == 'feed-a.example.com') {
          callsA++;
          return http.Response(
            jsonEncode([
              {'landed_tips_75th_percentile': 0.0011},
            ]),
            200,
          );
        }
        callsB++;
        return http.Response(
          jsonEncode([
            {'landed_tips_75th_percentile': 0.0022},
          ]),
          200,
        );
      });

      expect(
        await fetchTipFloor75th(
          client: client,
          endpoint: 'https://feed-a.example.com/tip_floor',
        ),
        0.0011,
      );
      expect(
        await fetchTipFloor75th(
          client: client,
          endpoint: 'https://feed-b.example.com/tip_floor',
        ),
        0.0022,
      );
      // Repeat calls hit each endpoint's own cache entry.
      expect(
        await fetchTipFloor75th(
          client: client,
          endpoint: 'https://feed-a.example.com/tip_floor',
        ),
        0.0011,
      );
      expect(callsA, 1);
      expect(callsB, 1);
    });

    test(
      'a late concurrent failure does not overwrite a fresher cached floor',
      () async {
        // Upstream v5.0.0 #415: two concurrent fetches pass the entry-time
        // cache check; the second finishes first with a fresh floor, and the
        // first finishes later with a failure. The fresher floor must survive.
        final slowFailure = Completer<http.Response>();
        final fastSuccess = Completer<http.Response>();
        var requestCount = 0;

        final client = MockClient((request) {
          requestCount++;
          if (requestCount == 1) return slowFailure.future;
          if (requestCount == 2) return fastSuccess.future;
          fail('unexpected third request after fresh cache was populated');
        });

        final first = fetchTipFloor75th(client: client);
        final second = fetchTipFloor75th(client: client);

        fastSuccess.complete(
          http.Response(
            jsonEncode([
              {'landed_tips_75th_percentile': 0.0025},
            ]),
            200,
          ),
        );
        expect(await second, 0.0025);

        slowFailure.complete(http.Response('upstream 500', 500));
        expect(await first, 0.0025);

        // Subsequent call must still receive the fresher cached value without
        // hitting the network.
        expect(await fetchTipFloor75th(client: client), 0.0025);
        expect(requestCount, 2);
      },
    );

    test('returns null on HTTP or network error', () async {
      final httpError = MockClient(
        (request) async => http.Response('Nope', 500),
      );
      final networkError = MockClient(
        (request) async => throw Exception('boom'),
      );

      expect(await fetchTipFloor75th(client: httpError), isNull);
      resetTipFloorCacheForTesting();
      expect(await fetchTipFloor75th(client: networkError), isNull);
    });
  });
}
