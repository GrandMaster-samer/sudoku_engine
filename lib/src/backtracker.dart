import 'grid.dart';
import 'rng.dart';

/// Fast bitmask backtracking search (most-constrained-cell first).
///
/// Used for: building random full solutions, counting solutions to
/// guarantee uniqueness, and solving. It does NOT reason like a human —
/// that is [LogicSolver]'s job.
class Backtracker {
  final List<int> _cells;
  final List<int> _rows = List<int>.filled(9, 0);
  final List<int> _cols = List<int>.filled(9, 0);
  final List<int> _boxes = List<int>.filled(9, 0);
  List<int>? _firstSolution;

  Backtracker._(List<int> grid) : _cells = List<int>.of(grid);

  bool _load() {
    for (var i = 0; i < kCells; i++) {
      final v = _cells[i];
      if (v == 0) continue;
      final b = bitOf(v);
      final r = rowOf(i), c = colOf(i), x = boxOf(i);
      if ((_rows[r] | _cols[c] | _boxes[x]) & b != 0) return false;
      _rows[r] |= b;
      _cols[c] |= b;
      _boxes[x] |= b;
    }
    return true;
  }

  int _allowed(int i) =>
      kAllDigits & ~(_rows[rowOf(i)] | _cols[colOf(i)] | _boxes[boxOf(i)]);

  void _set(int i, int d) {
    final b = bitOf(d);
    _cells[i] = d;
    _rows[rowOf(i)] |= b;
    _cols[colOf(i)] |= b;
    _boxes[boxOf(i)] |= b;
  }

  void _unset(int i, int d) {
    final b = ~bitOf(d);
    _cells[i] = 0;
    _rows[rowOf(i)] &= b;
    _cols[colOf(i)] &= b;
    _boxes[boxOf(i)] &= b;
  }

  /// Returns the most constrained empty cell, -1 if full, -2 if dead end.
  int _pickCell() {
    var best = -1, bestCount = 10;
    for (var i = 0; i < kCells; i++) {
      if (_cells[i] != 0) continue;
      final n = popcount9(_allowed(i));
      if (n == 0) return -2;
      if (n < bestCount) {
        best = i;
        bestCount = n;
        if (n == 1) break;
      }
    }
    return best;
  }

  int _count(int limit) {
    final i = _pickCell();
    if (i == -2) return 0;
    if (i == -1) {
      _firstSolution ??= List<int>.of(_cells);
      return 1;
    }
    var total = 0;
    final mask = _allowed(i);
    for (var d = 1; d <= 9 && total < limit; d++) {
      if (mask & bitOf(d) == 0) continue;
      _set(i, d);
      total += _count(limit - total);
      _unset(i, d);
    }
    return total;
  }

  bool _fillRandom(SeededRng rng) {
    final i = _pickCell();
    if (i == -2) return false;
    if (i == -1) return true;
    final options = digitsOf(_allowed(i));
    rng.shuffle(options);
    for (final d in options) {
      _set(i, d);
      if (_fillRandom(rng)) return true;
      _unset(i, d);
    }
    return false;
  }

  /// Counts solutions of [grid], stopping early once [limit] is reached.
  /// Returns 0 for grids with a rule violation.
  static int countSolutions(List<int> grid, {int limit = 2}) {
    checkGridShape(grid);
    final s = Backtracker._(grid);
    if (!s._load()) return 0;
    return s._count(limit);
  }

  /// True if [grid] has exactly one solution.
  static bool hasUniqueSolution(List<int> grid) =>
      countSolutions(grid, limit: 2) == 1;

  /// First solution found, or null if unsolvable.
  static List<int>? solve(List<int> grid) {
    checkGridShape(grid);
    final s = Backtracker._(grid);
    if (!s._load()) return null;
    s._count(1);
    return s._firstSolution;
  }

  /// A random complete valid grid, fully determined by [rng]'s state.
  static List<int> randomFullGrid(SeededRng rng) {
    final s = Backtracker._(List<int>.filled(kCells, 0));
    s._load();
    if (!s._fillRandom(rng)) {
      throw StateError('unreachable: empty grid always has a solution');
    }
    return List<int>.of(s._cells);
  }
}
