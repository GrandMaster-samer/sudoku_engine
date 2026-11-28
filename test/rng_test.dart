import 'package:sudoku_engine/sudoku_engine.dart';
import 'package:test/test.dart';

void main() {
  test('golden output: identical on VM and web (matches JS mulberry32)', () {
    final r = SeededRng(42);
    expect([for (var i = 0; i < 5; i++) r.nextUint32()],
        [2581720956, 1925393290, 3661312704, 2876485805, 750819978]);
    expect(SeededRng.mix([1, 2, 3]), 2901138804);
  });

  test('same seed -> same sequence; different seed -> different', () {
    List<int> seq(int s) {
      final r = SeededRng(s);
      return [for (var i = 0; i < 20; i++) r.nextInt(1000)];
    }

    expect(seq(7), seq(7));
    expect(seq(7), isNot(seq(8)));
  });

  test('seeds are normalised to 32 bits', () {
    expect(SeededRng(-1).nextUint32(), SeededRng(0xFFFFFFFF).nextUint32());
    expect(SeededRng(0x100000005).nextUint32(), SeededRng(5).nextUint32());
  });

  test('nextInt stays in range and covers it', () {
    final r = SeededRng(1);
    final seen = List<int>.filled(9, 0);
    for (var i = 0; i < 9000; i++) {
      final v = r.nextInt(9);
      expect(v, inInclusiveRange(0, 8));
      seen[v]++;
    }
    for (final count in seen) {
      expect(count, inInclusiveRange(800, 1200));
    }
    expect(() => r.nextInt(0), throwsRangeError);
  });

  test('imul32 matches exact 32-bit product', () {
    expect(SeededRng.imul32(0xFFFFFFFF, 0xFFFFFFFF), 1);
    // Pinned constant: computing the product inline would overflow JS doubles.
    expect(SeededRng.imul32(123456789, 987654321), 4227814277);
  });

  test('shuffle is a deterministic permutation', () {
    final a = List<int>.generate(81, (i) => i);
    final b = List<int>.generate(81, (i) => i);
    SeededRng(3).shuffle(a);
    SeededRng(3).shuffle(b);
    expect(a, b);
    expect([...a]..sort(), List<int>.generate(81, (i) => i));
  });
}
