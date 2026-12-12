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
        expect(
          captured.url.path,
          '/api/v1/bundles/tip_floor',
        );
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

    test('a late failure keeps a fresher cached floor', () async {
      // Upstream v5.0.0 #415: a floor fetched within its TTL survives a
      // subsequent failed fetch.
      var fail = false;
      final client = MockClient((request) async {
        if (fail) return http.Response('boom', 500);
        return http.Response(
          jsonEncode([
            {'landed_tips_75th_percentile': 0.0021},
          ]),
          200,
        );
      });

      expect(await fetchTipFloor75th(client: client), 0.0021);
      fail = true;
      expect(await fetchTipFloor75th(client: client), 0.0021);
    });

    test('returns null on HTTP or network error', () async {
      final httpError = MockClient(
        (request) async => http.Response('Nope', 500),
      );
      final networkError = MockClient(
        (request) async => throw Exception('boom'),
      );

      expect(await fetchTipFloor75th(client: httpError), isNull);
      expect(await fetchTipFloor75th(client: networkError), isNull);
    });
  });
}
