import 'package:solana_kit_helius/src/internal/redact_url.dart';
import 'package:test/test.dart';

void main() {
  const sentinel = 'PROBE_SENTINEL_98765';

  group('redactUrl', () {
    test('redacts all recognized sensitive query keys and userinfo', () {
      final redacted = redactUrl(
        'https://user:$sentinel@example.invalid/fast'
        '?secret=$sentinel'
        '&api-key=$sentinel'
        '&api_key=$sentinel'
        '&apikey=$sentinel'
        '&access-key=$sentinel'
        '&access_key=$sentinel'
        '&accesskey=$sentinel'
        '&key=$sentinel'
        '&token=$sentinel'
        '&password=$sentinel'
        '&tenant=public',
      );

      expect(redacted, isNot(contains(sentinel)));
      expect(redacted, isNot(contains('user:')));
      expect(redacted, contains('tenant=public'));
      expect(redacted, contains('secret=%5BREDACTED%5D'));
      expect(redacted, contains('access-key=%5BREDACTED%5D'));
      expect(redacted, contains('password=%5BREDACTED%5D'));
      expect(redacted, contains('api-key=%5BREDACTED%5D'));
    });

    test('redacts malformed percent-encoded query values without throwing', () {
      final redacted = redactUrl(
        'https://user:$sentinel@example.invalid/fast'
        '?secret=%FF$sentinel&api-key=$sentinel&tenant=ok',
      );

      expect(redacted, isNot(contains(sentinel)));
      expect(redacted, isNot(contains('%FF')));
      expect(redacted, isNot(contains('user:')));
      expect(redacted, contains('tenant=ok'));
      expect(redacted, contains('secret=%5BREDACTED%5D'));
      expect(redacted, contains('api-key=%5BREDACTED%5D'));
    });

    test('redacts unparseable URL strings without returning raw secrets', () {
      final redacted = redactUrl(
        'https://user:$sentinel@[::invalid/fast?secret=$sentinel&api-key=$sentinel',
      );

      expect(redacted, isNot(contains(sentinel)));
      expect(redacted, contains('[REDACTED]'));
    });
  });

  group('redactUrlCredentials', () {
    test('redacts api-key query parameters anywhere in the text', () {
      expect(
        redactUrlCredentials(
          'denied for https://mainnet.helius-rpc.com/?api-key=leaky-key',
        ),
        isNot(contains('leaky-key')),
      );
    });

    test('redacts secret, access-key, key, token, password, and userinfo', () {
      const url =
          'https://user:$sentinel@example.invalid/fast'
          '?secret=$sentinel'
          '&access-key=$sentinel'
          '&password=$sentinel'
          '&key=$sentinel'
          '&token=$sentinel'
          '&api-key=$sentinel';
      final redacted = redactUrlCredentials('proxy failed $url');

      expect(redacted, isNot(contains(sentinel)));
      expect(redacted, contains('[REDACTED]@example.invalid'));
      expect(redacted, contains('secret=[REDACTED]'));
      expect(redacted, contains('access-key=[REDACTED]'));
      expect(redacted, contains('password=[REDACTED]'));
    });

    test('redacts user-info credentials anywhere in the text', () {
      final redacted = redactUrlCredentials(
        'gateway error contacting https://user:hunter2@rpc.example.com/v0',
      );
      expect(redacted, isNot(contains('hunter2')));
      expect(redacted, contains('[REDACTED]@rpc.example.com'));
    });

    test('leaves text without credentials untouched', () {
      const clean = 'denied';
      expect(redactUrlCredentials(clean), clean);
    });
  });

  group('decodeJsonRedacted', () {
    test('throws FormatException without raw source on malformed JSON', () {
      expect(
        () => decodeJsonRedacted(
          '<html>Proxy failed for '
          'https://user:$sentinel@example.invalid/fast?secret=$sentinel&api-key=$sentinel'
          '</html>',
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
    });
  });
}
