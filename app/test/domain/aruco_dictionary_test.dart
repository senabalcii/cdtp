import 'package:cdtp_app/domain/vision/aruco_dictionary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('50 codes, 16 bits each', () {
    expect(ArucoDict4x4.codes, hasLength(50));
    for (final int c in ArucoDict4x4.codes) {
      expect(c, inInclusiveRange(0, 0xFFFF));
    }
  });

  test('four rotations give the code back', () {
    for (final int c in ArucoDict4x4.codes) {
      int r = c;
      for (int i = 0; i < 4; i++) {
        r = ArucoDict4x4.rotate(r);
      }
      expect(r, c);
    }
  });

  test('rotate turns the grid clockwise', () {
    // Only the top-left cell set → after one clockwise turn: top-right.
    expect(ArucoDict4x4.rotate(1 << 15), 1 << 12);
    // Top-right → bottom-right.
    expect(ArucoDict4x4.rotate(1 << 12), 1);
  });

  test('every code matches itself at rotation 0', () {
    for (int id = 0; id < 50; id++) {
      expect(ArucoDict4x4.match(ArucoDict4x4.codes[id]), (id, 0));
    }
  });

  test('a code read turned counter-clockwise needs one clockwise turn', () {
    for (int id = 0; id < 50; id++) {
      int ccw = ArucoDict4x4.codes[id];
      for (int i = 0; i < 3; i++) {
        ccw = ArucoDict4x4.rotate(ccw);
      }
      expect(ArucoDict4x4.match(ccw), (id, 1));
    }
  });

  test('no error correction: one wrong bit is not a marker', () {
    expect(ArucoDict4x4.maxCorrectionBits, 0);
    for (int id = 0; id < 50; id++) {
      final int c = ArucoDict4x4.codes[id];
      for (int b = 0; b < 16; b++) {
        expect(ArucoDict4x4.match(c ^ (1 << b)), isNull,
            reason: 'id $id bit $b');
      }
    }
  });

  test('distinct codes are at least 3 bits apart in every rotation', () {
    int minDistance = 16;
    for (int a = 0; a < 50; a++) {
      for (int b = 0; b < 50; b++) {
        int rb = ArucoDict4x4.codes[b];
        for (int r = 0; r < 4; r++) {
          if (a != b || r != 0) {
            int x = ArucoDict4x4.codes[a] ^ rb;
            int n = 0;
            while (x != 0) {
              x &= x - 1;
              n++;
            }
            if (n < minDistance) {
              minDistance = n;
            }
          }
          rb = ArucoDict4x4.rotate(rb);
        }
      }
    }
    expect(minDistance, greaterThanOrEqualTo(3));
  });
}
