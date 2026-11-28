import 'package:sudoku_engine/sudoku_engine.dart';
import 'package:test/test.dart';

const all = 0x1FF;
int bit(int d) => 1 << (d - 1);

/// Empty grid where every cell has all 9 candidates: no technique fires
/// on this background, so each test sees only the pattern it builds.
LogicSolver blank(void Function(List<int> c) edit) {
  final cands = List<int>.filled(81, all);
  edit(cands);
  return LogicSolver.withCandidates(List<int>.filled(81, 0), cands);
}

void removeDigit(List<int> c, Iterable<int> cells, int d) {
  for (final i in cells) {
    c[i] &= ~bit(d);
  }
}

List<String> elims(LogicStep? s) => s!.eliminations.map((e) => '${e.cell}:${e.digit}').toList();

void main() {
  group('techniques on constructed candidate grids', () {
    test('background alone yields no step', () {
      expect(blank((_) {}).findStep(), isNull);
    });

    test('naked pair', () {
      final s = blank((c) => c[0] = c[1] = bit(1) | bit(2)).findTechnique(Technique.nakedPair);
      expect(s!.house, 0);
      expect(s.patternCells, [0, 1]);
      expect(elims(s), [for (var i = 2; i < 9; i++) ...['$i:1', '$i:2']]);
    });

    test('hidden pair', () {
      final s = blank((c) {
        removeDigit(c, [2, 3, 4, 5, 6, 7, 8], 1);
        removeDigit(c, [2, 3, 4, 5, 6, 7, 8], 2);
      }).findTechnique(Technique.hiddenPair);
      expect(s!.patternCells, [0, 1]);
      expect(s.digits, [1, 2]);
      expect(s.eliminations.length, 14);
      expect(s.eliminations.every((e) => e.digit >= 3), isTrue);
    });

    test('naked triple', () {
      final s = blank((c) {
        c[0] = bit(1) | bit(2);
        c[1] = bit(2) | bit(3);
        c[2] = bit(1) | bit(3);
      }).findTechnique(Technique.nakedTriple);
      expect(s!.house, 0);
      expect(s.eliminations.length, 18);
      expect(blank((c) {
        c[0] = bit(1) | bit(2);
        c[1] = bit(2) | bit(3);
        c[2] = bit(1) | bit(3);
      }).findTechnique(Technique.nakedPair), isNull);
    });

    test('pointing', () {
      final s = blank((c) => removeDigit(c, [9, 10, 11, 18, 19, 20], 5))
          .findTechnique(Technique.pointing);
      expect(s!.house, 18);
      expect(elims(s), [for (var i = 3; i < 9; i++) '$i:5']);
    });

    test('claiming (box/line reduction)', () {
      final s = blank((c) => removeDigit(c, [3, 4, 5, 6, 7, 8], 5))
          .findTechnique(Technique.claiming);
      expect(s!.house, 0);
      expect(elims(s), ['9:5', '10:5', '11:5', '18:5', '19:5', '20:5']);
    });

    test('X-Wing', () {
      final s = blank((c) {
        for (final r in [1, 4]) {
          removeDigit(c, [for (var col = 0; col < 9; col++) if (col != 2 && col != 6) r * 9 + col], 7);
        }
      }).findTechnique(Technique.xWing);
      expect(s!.patternCells, [11, 15, 38, 42]);
      expect(s.eliminations.length, 14);
      expect(s.eliminations.every((e) => e.digit == 7 && (e.cell % 9 == 2 || e.cell % 9 == 6)), isTrue);
    });

    test('Swordfish', () {
      final keep = {0: [1, 4], 3: [4, 7], 6: [1, 7]};
      final s = blank((c) {
        keep.forEach((r, cols) {
          removeDigit(c, [for (var col = 0; col < 9; col++) if (!cols.contains(col)) r * 9 + col], 4);
        });
      });
      expect(s.findTechnique(Technique.xWing), isNull);
      final step = s.findTechnique(Technique.swordfish);
      expect(step!.eliminations.length, 18);
      expect(step.eliminations.every((e) => e.digit == 4 && [1, 4, 7].contains(e.cell % 9)), isTrue);
    });

    test('XY-Wing', () {
      final s = blank((c) {
        c[0] = bit(1) | bit(2); // pivot
        c[1] = bit(1) | bit(3); // wing, same row
        c[9] = bit(2) | bit(3); // wing, same column/box
      }).findTechnique(Technique.xyWing);
      expect(s!.patternCells, [0, 1, 9]);
      expect(elims(s), ['2:3', '10:3', '11:3', '18:3', '19:3', '20:3']);
    });

    test('hidden and naked singles on a real puzzle', () {
      final g = parseGrid('37.9....4........1856...39....1392.7947.62.35.1.4...8...527.41.1..3...5...9.1...3');
      final s = LogicSolver(g);
      final step = s.findStep()!;
      expect(step.isPlacement, isTrue);
      expect(step.technique.tier, Difficulty.easy);
    });
  });

  group('soundness oracle', () {
    // Every placement must match the known solution and no elimination may
    // remove the solution digit. A wrong technique would silently corrupt
    // both grading and hints; this catches it.
    for (final d in Difficulty.values) {
      test('${d.label}: every step agrees with the solution', () {
        var steps = 0;
        for (var seed = 0; seed < 25; seed++) {
          final p = SudokuGenerator.generate(seed, d);
          final s = LogicSolver(p.givens);
          s.solveWithin(Difficulty.expert, onStep: (step) {
            steps++;
            final pl = step.placement;
            if (pl != null) expect(pl.digit, p.solution[pl.cell], reason: '${p.code} $step');
            for (final e in step.eliminations) {
              expect(e.digit, isNot(p.solution[e.cell]), reason: '${p.code} $step');
            }
          });
        }
        expect(steps, greaterThan(0));
      }, timeout: const Timeout(Duration(minutes: 2)));
    }
  });

  group('rating', () {
    test('a solved grid rates Easy with no technique', () {
      final sol = SudokuGenerator.generate(1, Difficulty.easy).solution;
      final r = LogicSolver.rate(sol);
      expect(r.difficulty, Difficulty.easy);
      expect(r.hardestTechnique, isNull);
    });

    test('Hard puzzles really use a Hard technique', () {
      final r = SudokuGenerator.generate(goldenLikeSeed, Difficulty.hard).rating;
      expect(r.hardestTechnique!.tier, Difficulty.hard);
      expect(r.solvedByLogic, isTrue);
    });

    test('Expert puzzles are not solvable with the Hard set', () {
      final p = SudokuGenerator.generate(goldenLikeSeed, Difficulty.expert);
      expect(LogicSolver.solvableWithin(p.givens, Difficulty.hard), isFalse);
    });
  });

  test('combinations helper', () {
    expect(combinations([1, 2, 3, 4], 2).toList(),
        [[1, 2], [1, 3], [1, 4], [2, 3], [2, 4], [3, 4]]);
    expect(combinations([1, 2], 3).toList(), isEmpty);
  });
}

const goldenLikeSeed = 77;
