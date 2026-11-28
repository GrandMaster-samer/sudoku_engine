// Prints sample seeds and generation stats per tier.
// Usage: dart run tool/stats.dart [seedsPerTier]
import 'package:sudoku_engine/sudoku_engine.dart';

void main(List<String> args) {
  final n = args.isEmpty ? 20 : int.parse(args.first);
  for (final d in Difficulty.values) {
    final sw = Stopwatch()..start();
    var maxMs = 0, misses = 0, attempts = 0, minC = 99, maxC = 0;
    for (var seed = 1; seed <= n; seed++) {
      final t = sw.elapsedMilliseconds;
      final p = SudokuGenerator.generate(seed, d);
      final ms = sw.elapsedMilliseconds - t;
      if (ms > maxMs) maxMs = ms;
      if (!p.matchesRequestedDifficulty) misses++;
      attempts += p.attempt + 1;
      if (p.clueCount < minC) minC = p.clueCount;
      if (p.clueCount > maxC) maxC = p.clueCount;
    }
    print('${d.label.padRight(7)} avg ${sw.elapsedMilliseconds ~/ n}ms '
        'max ${maxMs}ms  avgAttempts ${(attempts / n).toStringAsFixed(1)}  '
        'clues $minC-$maxC  misses $misses/$n');
  }
  print('');
  for (final d in Difficulty.values) {
    final p = SudokuGenerator.generate(2026, d);
    print('${p.code}  ${formatGrid(p.givens)}  ${p.rating}');
  }
}
