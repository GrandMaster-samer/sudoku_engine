/// Deliberately separate solution counter used as a test oracle: plain
/// lists and row/col/box scans, no bitmasks, no shared code with the
/// engine's Backtracker.
int naiveCountSolutions(List<int> grid, {int limit = 2}) {
  final g = List<int>.of(grid);

  bool canPlace(int cell, int d) {
    final r = cell ~/ 9, c = cell % 9;
    for (var k = 0; k < 9; k++) {
      if (g[r * 9 + k] == d || g[k * 9 + c] == d) return false;
    }
    final br = r - r % 3, bc = c - c % 3;
    for (var dr = 0; dr < 3; dr++) {
      for (var dc = 0; dc < 3; dc++) {
        if (g[(br + dr) * 9 + bc + dc] == d) return false;
      }
    }
    return true;
  }

  // Reject grids that already break the rules.
  for (var i = 0; i < 81; i++) {
    final d = g[i];
    if (d == 0) continue;
    g[i] = 0;
    final ok = canPlace(i, d);
    g[i] = d;
    if (!ok) return 0;
  }

  int count() {
    var best = -1;
    var bestOptions = <int>[];
    for (var i = 0; i < 81; i++) {
      if (g[i] != 0) continue;
      final options = [for (var d = 1; d <= 9; d++) if (canPlace(i, d)) d];
      if (options.isEmpty) return 0;
      if (best == -1 || options.length < bestOptions.length) {
        best = i;
        bestOptions = options;
      }
    }
    if (best == -1) return 1;
    var total = 0;
    for (final d in bestOptions) {
      g[best] = d;
      total += count();
      g[best] = 0;
      if (total >= limit) break;
    }
    return total;
  }

  return count();
}
