/// Deterministic, platform-independent pseudo-random number generator.
///
/// `dart:math` [Random] is NOT used on purpose: its sequence is not
/// guaranteed to be identical across SDK versions or between the VM
/// (Android/iOS/desktop) and JavaScript (Flutter web). Friend challenges
/// require bit-for-bit identical boards on every device, so we ship our own.
///
/// Algorithm: Mulberry32 (32-bit state). All arithmetic is kept within
/// unsigned 32-bit range and multiplication goes through [imul32], which
/// splits operands into 16-bit halves so no intermediate exceeds 2^53.
/// That makes the output identical on 64-bit native ints and on JS doubles.
class SeededRng {
  static const int _mask = 0xFFFFFFFF;

  int _state;

  /// Any int is accepted; it is normalised to unsigned 32 bits.
  SeededRng(int seed) : _state = seed & _mask;

  /// Next raw unsigned 32-bit value.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & _mask;
    var t = _state;
    t = imul32(t ^ (t >>> 15), t | 1);
    t ^= (t + imul32(t ^ (t >>> 7), t | 61)) & _mask;
    return (t ^ (t >>> 14)) & _mask;
  }

  /// Uniform int in `[0, max)`, without modulo bias (rejection sampling).
  int nextInt(int max) {
    if (max <= 0 || max > 0x100000000) {
      throw RangeError.range(max, 1, 0x100000000, 'max');
    }
    const range = 0x100000000; // 2^32
    final limit = range - (range % max);
    while (true) {
      final v = nextUint32();
      if (v < limit) return v % max;
    }
  }

  /// In-place Fisher–Yates shuffle.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }

  /// 32-bit integer multiply (like JS `Math.imul`, unsigned result),
  /// safe on both native and web number representations.
  static int imul32(int a, int b) {
    a &= _mask;
    b &= _mask;
    final aHi = a >>> 16, aLo = a & 0xFFFF;
    final bHi = b >>> 16, bLo = b & 0xFFFF;
    final cross = ((aHi * bLo + aLo * bHi) & 0xFFFF) << 16;
    return (aLo * bLo + cross) & _mask;
  }

  /// Hashes several ints into one 32-bit seed (murmur3-style finaliser).
  /// Used to derive sub-seeds from (version, seed, difficulty, attempt).
  static int mix(List<int> parts) {
    var h = 0x9E3779B9;
    for (final p in parts) {
      h = imul32(h ^ (p & _mask), 0x85EBCA6B);
      h ^= h >>> 13;
      h = imul32(h, 0xC2B2AE35);
      h ^= h >>> 16;
    }
    return h & _mask;
  }
}
