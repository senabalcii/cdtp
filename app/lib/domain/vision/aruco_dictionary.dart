/// ArUco `DICT_4X4_50` (docs/ekip-talepleri.md M1, M2, M4).
///
/// Each code is the 4×4 inner bit grid read row by row from the marker's
/// top-left cell, most significant bit first; 1 = white cell. Values taken
/// from OpenCV `cv2.aruco.DICT_4X4_50` (`getBitsFromByteList`).
abstract final class ArucoDict4x4 {
  static const int gridSize = 4;

  /// Bits that may be wrong and still match. 0 like OpenCV's default
  /// (errorCorrectionRate 0,6 gives 0 bits for 4×4_50): with 1 bit,
  /// markers of other families (e.g. AprilTag) were read as ids (review
  /// MD-8 Z6).
  static const int maxCorrectionBits = 0;

  static const List<int> codes = <int>[
    46386, 3994, 13101, 39238, 21662, 31181, 40494, 50418, 65242, 53078, //
    63889, 4519, 3767, 10767, 9393, 9790, 18021, 26112, 27742, 30383, //
    34443, 45099, 52437, 56706, 65095, 38001, 44260, 42324, 8483, 13423, //
    17429, 22450, 40655, 61643, 2222, 2345, 6261, 1279, 3574, 7258, //
    5912, 10792, 12940, 14514, 9448, 12011, 11583, 19300, 20526, 20499, //
  ];

  /// Rotates a 4×4 code 90° clockwise.
  static int rotate(int code) {
    int out = 0;
    for (int r = 0; r < gridSize; r++) {
      for (int c = 0; c < gridSize; c++) {
        // Cell (r, c) of the rotated grid comes from (n-1-c, r).
        final int srcR = gridSize - 1 - c;
        final int srcC = r;
        final int bit = (code >> (15 - (srcR * gridSize + srcC))) & 1;
        out |= bit << (15 - (r * gridSize + c));
      }
    }
    return out;
  }

  /// Finds the marker for [bits] (read from the image's top-left corner of
  /// the quad). Returns (id, rotation) where rotation is the number of
  /// clockwise 90° turns applied to [bits] to reach the dictionary code,
  /// or null when no code is within [maxCorrectionBits].
  static (int id, int rotation)? match(int bits) {
    int best = maxCorrectionBits + 1;
    (int, int)? found;
    int rotated = bits;
    for (int rot = 0; rot < 4; rot++) {
      for (int id = 0; id < codes.length; id++) {
        final int d = _popCount(rotated ^ codes[id]);
        if (d < best) {
          best = d;
          found = (id, rot);
        }
      }
      rotated = rotate(rotated);
    }
    return found;
  }

  static int _popCount(int v) {
    int n = 0;
    int x = v;
    while (x != 0) {
      x &= x - 1;
      n++;
    }
    return n;
  }
}
