import 'package:solana_kit_helius/src/internal/path_segment.dart';
import 'package:test/test.dart';

void main() {
  group('encodeHeliusPathSegment', () {
    test('encodes reserved characters so the value stays one segment', () {
      expect(
        encodeHeliusPathSegment('../../v1/x?api-key=attacker#', 'wallet'),
        '..%2F..%2Fv1%2Fx%3Fapi-key%3Dattacker%23',
      );
    });

    test('encodes percent-encoded dots instead of letting them resolve', () {
      expect(encodeHeliusPathSegment('%2e%2e', 'wallet'), '%252e%252e');
    });

    test('rejects empty and dot segments', () {
      for (final value in ['', '.', '..']) {
        expect(
          () => encodeHeliusPathSegment(value, 'wallet'),
          throwsA(isA<ArgumentError>()),
        );
      }
    });
  });
}
