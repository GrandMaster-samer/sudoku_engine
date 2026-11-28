import 'difficulty.dart';
import 'grid.dart';

class Placement {
  final int cell;
  final int digit;
  const Placement(this.cell, this.digit);
  @override
  String toString() => '${cellName(cell)}=$digit';
}

class Elimination {
  final int cell;
  final int digit;
  const Elimination(this.cell, this.digit);
  @override
  String toString() => '${cellName(cell)}≠$digit';
}

/// One human-style deduction: either a placement or candidate eliminations.
class LogicStep {
  final Technique technique;
  final Placement? placement;
  final List<Elimination> eliminations;

  /// Cells that form the pattern (for highlighting in the UI).
  final List<int> patternCells;

  /// Digits involved in the pattern.
  final List<int> digits;

  /// The house (0-26) the deduction is about, if a single one applies.
  final int? house;

  const LogicStep({
    required this.technique,
    this.placement,
    this.eliminations = const [],
    this.patternCells = const [],
    this.digits = const [],
    this.house,
  });

  bool get isPlacement => placement != null;

  /// Vague, non-spoiling description (where to look, which technique).
  String get nudge => house != null
      ? 'Look for a ${technique.label} in ${houseName(house!)}.'
      : 'Look for a ${technique.label} on digit(s) ${digits.join(', ')}.';

  /// Full explanation of the deduction.
  String get explanation {
    final cells = patternCells.map(cellName).join(', ');
    final where = house != null ? ' in ${houseName(house!)}' : '';
    switch (technique) {
      case Technique.hiddenSingle:
        return '${placement!.digit} can only go in ${cellName(placement!.cell)}$where.';
      case Technique.nakedSingle:
        return '${cellName(placement!.cell)} has only one candidate left: ${placement!.digit}.';
      default:
        return '${technique.label}$where on ${digits.join('/')} using $cells '
            'removes ${eliminations.join(', ')}.';
    }
  }

  @override
  String toString() => isPlacement
      ? '${technique.label}: $placement'
      : '${technique.label}: ${eliminations.join(', ')}';
}

/// Result of grading a puzzle with [LogicSolver.rate].
class DifficultyRating {
  /// Tier of the hardest technique used; [Difficulty.expert] if the
  /// puzzle cannot be finished with the implemented techniques.
  final Difficulty difficulty;
  final bool solvedByLogic;
  final Technique? hardestTechnique;

  /// Uses per technique, indexed by [Technique.index].
  final List<int> techniqueCounts;

  const DifficultyRating({
    required this.difficulty,
    required this.solvedByLogic,
    required this.hardestTechnique,
    required this.techniqueCounts,
  });

  int countOf(Technique t) => techniqueCounts[t.index];

  @override
  String toString() => '${difficulty.label} '
      '(hardest: ${hardestTechnique?.label ?? 'none'}'
      '${solvedByLogic ? '' : ', needs techniques beyond the implemented set'})';
}

/// Candidate-based solver that applies human techniques one step at a time.
///
/// Iteration order is fixed everywhere (no Set/Map iteration), so the same
/// board always yields the same next step on every device.
class LogicSolver {
  final List<int> values;
  final List<int> candidates;

  /// Builds candidates from placed digits only. Assumes no rule violations.
  LogicSolver(List<int> grid)
      : values = List<int>.of(grid),
        candidates = List<int>.filled(kCells, 0) {
    checkGridShape(grid);
    for (var i = 0; i < kCells; i++) {
      if (values[i] != 0) continue;
      var m = kAllDigits;
      for (final p in peers[i]) {
        if (values[p] != 0) m &= ~bitOf(values[p]);
      }
      candidates[i] = m;
    }
  }

  /// For tests / UIs that track their own pencil marks.
  LogicSolver.withCandidates(List<int> grid, List<int> cands)
      : values = List<int>.of(grid),
        candidates = List<int>.of(cands);

  bool get isSolved => !values.contains(0);

  /// Finds the simplest available step using techniques up to [maxTier].
  LogicStep? findStep({Difficulty maxTier = Difficulty.expert}) {
    for (final t in Technique.values) {
      if (t.tier.index > maxTier.index) break;
      final step = _find(t);
      if (step != null) return step;
    }
    return null;
  }

  /// Looks for one specific technique only (tests, tutorials).
  LogicStep? findTechnique(Technique t) => _find(t);

  LogicStep? _find(Technique t) {
    switch (t) {
      case Technique.hiddenSingle:
        return _hiddenSingle();
      case Technique.nakedSingle:
        return _nakedSingle();
      case Technique.pointing:
        return _pointing();
      case Technique.claiming:
        return _claiming();
      case Technique.nakedPair:
        return _nakedSubset(2, t);
      case Technique.hiddenPair:
        return _hiddenSubset(2, t);
      case Technique.nakedTriple:
        return _nakedSubset(3, t);
      case Technique.hiddenTriple:
        return _hiddenSubset(3, t);
      case Technique.xWing:
        return _fish(2, t);
      case Technique.swordfish:
        return _fish(3, t);
      case Technique.xyWing:
        return _xyWing();
    }
  }

  void apply(LogicStep step) {
    final p = step.placement;
    if (p != null) place(p.cell, p.digit);
    for (final e in step.eliminations) {
      candidates[e.cell] &= ~bitOf(e.digit);
    }
  }

  void place(int cell, int digit) {
    values[cell] = digit;
    candidates[cell] = 0;
    final b = ~bitOf(digit);
    for (final p in peers[cell]) {
      candidates[p] &= b;
    }
  }

  /// Solves as far as possible using techniques up to [maxTier].
  /// Returns true if the grid ends up fully solved.
  bool solveWithin(Difficulty maxTier, {void Function(LogicStep)? onStep}) {
    while (!isSolved) {
      final step = findStep(maxTier: maxTier);
      if (step == null) return false;
      onStep?.call(step);
      apply(step);
    }
    return true;
  }

  /// Grades [grid] by the hardest technique needed to solve it.
  static DifficultyRating rate(List<int> grid) {
    final s = LogicSolver(grid);
    final counts = List<int>.filled(Technique.values.length, 0);
    Technique? hardest;
    final solved = s.solveWithin(Difficulty.expert, onStep: (step) {
      counts[step.technique.index]++;
      if (hardest == null || step.technique.index > hardest!.index) {
        hardest = step.technique;
      }
    });
    return DifficultyRating(
      difficulty: solved ? (hardest?.tier ?? Difficulty.easy) : Difficulty.expert,
      solvedByLogic: solved,
      hardestTechnique: hardest,
      techniqueCounts: List.unmodifiable(counts),
    );
  }

  /// Fast check used while digging: can [grid] be solved using only
  /// techniques up to [maxTier]?
  static bool solvableWithin(List<int> grid, Difficulty maxTier) =>
      LogicSolver(grid).solveWithin(maxTier);

  // ---------------------------------------------------------------- singles

  LogicStep? _hiddenSingle() {
    // Boxes first: that's where people usually spot hidden singles.
    for (final h in const [18, 19, 20, 21, 22, 23, 24, 25, 26,
                           0, 1, 2, 3, 4, 5, 6, 7, 8,
                           9, 10, 11, 12, 13, 14, 15, 16, 17]) {
      for (var d = 1; d <= 9; d++) {
        final b = bitOf(d);
        var found = -1, count = 0;
        for (final c in houses[h]) {
          if (candidates[c] & b != 0) {
            found = c;
            if (++count > 1) break;
          }
        }
        if (count == 1) {
          return LogicStep(
            technique: Technique.hiddenSingle,
            placement: Placement(found, d),
            patternCells: [found],
            digits: [d],
            house: h,
          );
        }
      }
    }
    return null;
  }

  LogicStep? _nakedSingle() {
    for (var i = 0; i < kCells; i++) {
      if (values[i] == 0 && popcount9(candidates[i]) == 1) {
        final d = lowestDigit(candidates[i]);
        return LogicStep(
          technique: Technique.nakedSingle,
          placement: Placement(i, d),
          patternCells: [i],
          digits: [d],
          house: 18 + boxOf(i), // so the nudge names a box, not the digit
        );
      }
    }
    return null;
  }

  // ------------------------------------------------------ locked candidates

  List<int> _cellsWith(List<int> cells, int digit) {
    final b = bitOf(digit);
    return [for (final c in cells) if (candidates[c] & b != 0) c];
  }

  LogicStep? _pointing() {
    for (var box = 0; box < 9; box++) {
      final boxHouse = 18 + box;
      for (var d = 1; d <= 9; d++) {
        final cells = _cellsWith(houses[boxHouse], d);
        if (cells.length < 2) continue;
        int? line;
        if (cells.every((c) => rowOf(c) == rowOf(cells.first))) {
          line = rowOf(cells.first);
        } else if (cells.every((c) => colOf(c) == colOf(cells.first))) {
          line = 9 + colOf(cells.first);
        }
        if (line == null) continue;
        final elims = [
          for (final c in _cellsWith(houses[line], d))
            if (boxOf(c) != box) Elimination(c, d),
        ];
        if (elims.isNotEmpty) {
          return LogicStep(
            technique: Technique.pointing,
            eliminations: elims,
            patternCells: cells,
            digits: [d],
            house: boxHouse,
          );
        }
      }
    }
    return null;
  }

  LogicStep? _claiming() {
    for (var line = 0; line < 18; line++) {
      for (var d = 1; d <= 9; d++) {
        final cells = _cellsWith(houses[line], d);
        if (cells.length < 2) continue;
        final box = boxOf(cells.first);
        if (!cells.every((c) => boxOf(c) == box)) continue;
        final elims = [
          for (final c in _cellsWith(houses[18 + box], d))
            if (!houses[line].contains(c)) Elimination(c, d),
        ];
        if (elims.isNotEmpty) {
          return LogicStep(
            technique: Technique.claiming,
            eliminations: elims,
            patternCells: cells,
            digits: [d],
            house: line,
          );
        }
      }
    }
    return null;
  }

  // ---------------------------------------------------------------- subsets

  LogicStep? _nakedSubset(int k, Technique t) {
    for (var h = 0; h < 27; h++) {
      final empties = [for (final c in houses[h]) if (values[c] == 0) c];
      if (empties.length <= k) continue;
      final pool = [
        for (final c in empties)
          if (popcount9(candidates[c]) >= 2 && popcount9(candidates[c]) <= k) c,
      ];
      for (final combo in combinations(pool, k)) {
        var union = 0;
        for (final c in combo) {
          union |= candidates[c];
        }
        if (popcount9(union) != k) continue;
        final elims = <Elimination>[];
        for (final c in empties) {
          if (combo.contains(c)) continue;
          for (final d in digitsOf(candidates[c] & union)) {
            elims.add(Elimination(c, d));
          }
        }
        if (elims.isNotEmpty) {
          return LogicStep(
            technique: t,
            eliminations: elims,
            patternCells: combo,
            digits: digitsOf(union),
            house: h,
          );
        }
      }
    }
    return null;
  }

  LogicStep? _hiddenSubset(int k, Technique t) {
    for (var h = 0; h < 27; h++) {
      final cells = houses[h];
      // positions[d] = 9-bit mask of house positions holding candidate d.
      final pool = <int>[];
      final positions = List<int>.filled(10, 0);
      for (var d = 1; d <= 9; d++) {
        for (var i = 0; i < 9; i++) {
          if (candidates[cells[i]] & bitOf(d) != 0) positions[d] |= 1 << i;
        }
        final n = popcount9(positions[d]);
        if (n >= 2 && n <= k) pool.add(d);
      }
      for (final combo in combinations(pool, k)) {
        var union = 0, digitMask = 0;
        for (final d in combo) {
          union |= positions[d];
          digitMask |= bitOf(d);
        }
        if (popcount9(union) != k) continue;
        final patternCells = [
          for (var i = 0; i < 9; i++) if (union & (1 << i) != 0) cells[i],
        ];
        final elims = <Elimination>[];
        for (final c in patternCells) {
          for (final d in digitsOf(candidates[c] & ~digitMask)) {
            elims.add(Elimination(c, d));
          }
        }
        if (elims.isNotEmpty) {
          return LogicStep(
            technique: t,
            eliminations: elims,
            patternCells: patternCells,
            digits: combo,
            house: h,
          );
        }
      }
    }
    return null;
  }

  // ------------------------------------------------------------------- fish

  LogicStep? _fish(int n, Technique t) {
    for (var d = 1; d <= 9; d++) {
      final b = bitOf(d);
      for (final byRows in const [true, false]) {
        int cellAt(int line, int pos) => byRows ? line * 9 + pos : pos * 9 + line;
        final lineMask = List<int>.filled(9, 0);
        final baseLines = <int>[];
        for (var line = 0; line < 9; line++) {
          for (var pos = 0; pos < 9; pos++) {
            if (candidates[cellAt(line, pos)] & b != 0) lineMask[line] |= 1 << pos;
          }
          final cnt = popcount9(lineMask[line]);
          if (cnt >= 2 && cnt <= n) baseLines.add(line);
        }
        for (final combo in combinations(baseLines, n)) {
          var cover = 0;
          for (final line in combo) {
            cover |= lineMask[line];
          }
          if (popcount9(cover) != n) continue;
          final elims = <Elimination>[];
          final pattern = <int>[];
          for (var line = 0; line < 9; line++) {
            for (var pos = 0; pos < 9; pos++) {
              if (cover & (1 << pos) == 0) continue;
              final c = cellAt(line, pos);
              if (candidates[c] & b == 0) continue;
              if (combo.contains(line)) {
                pattern.add(c);
              } else {
                elims.add(Elimination(c, d));
              }
            }
          }
          if (elims.isNotEmpty) {
            pattern.sort();
            elims.sort((a, b) => a.cell.compareTo(b.cell));
            return LogicStep(
              technique: t,
              eliminations: elims,
              patternCells: pattern,
              digits: [d],
            );
          }
        }
      }
    }
    return null;
  }

  // ---------------------------------------------------------------- XY-Wing

  LogicStep? _xyWing() {
    for (var pivot = 0; pivot < kCells; pivot++) {
      final pm = candidates[pivot];
      if (values[pivot] != 0 || popcount9(pm) != 2) continue;
      final wings = [
        for (final p in peers[pivot])
          if (values[p] == 0 &&
              popcount9(candidates[p]) == 2 &&
              popcount9(candidates[p] & pm) == 1)
            p,
      ];
      for (var i = 0; i < wings.length; i++) {
        for (var j = i + 1; j < wings.length; j++) {
          final w1 = wings[i], w2 = wings[j];
          final m1 = candidates[w1], m2 = candidates[w2];
          if ((m1 & pm) == (m2 & pm)) continue; // must share different pivot digits
          final z1 = m1 & ~pm, z2 = m2 & ~pm;
          if (z1 != z2) continue;
          final z = lowestDigit(z1);
          final elims = [
            for (final c in peers[w1])
              if (c != pivot && c != w2 && arePeers(c, w2) && candidates[c] & z1 != 0)
                Elimination(c, z),
          ];
          if (elims.isNotEmpty) {
            return LogicStep(
              technique: Technique.xyWing,
              eliminations: elims,
              patternCells: [pivot, w1, w2],
              digits: [...digitsOf(pm), z],
            );
          }
        }
      }
    }
    return null;
  }
}

/// All k-element combinations of [items], in lexicographic index order.
Iterable<List<T>> combinations<T>(List<T> items, int k) sync* {
  if (k > items.length || k <= 0) return;
  final idx = List<int>.generate(k, (i) => i);
  while (true) {
    yield [for (final i in idx) items[i]];
    var i = k - 1;
    while (i >= 0 && idx[i] == items.length - k + i) {
      i--;
    }
    if (i < 0) return;
    idx[i]++;
    for (var j = i + 1; j < k; j++) {
      idx[j] = idx[j - 1] + 1;
    }
  }
}
