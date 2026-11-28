import 'package:sudoku_engine/sudoku_engine.dart';
import 'package:test/test.dart';

import 'naive_counter.dart';

/// Sample seeds: these exact boards must come out on every platform.
/// If one of these changes, bump kGeneratorVersion.
const goldenSeed = 20261128;
const golden = {
  Difficulty.easy: (
    '37.9....4........1856...39....1392.7947.62.35.1.4...8...527.41.1..3...5...9.1...3',
    '371925864492683571856741392568139247947862135213457986635278419124396758789514623',
  ),
  Difficulty.medium: (
    '.....6..32.41.3986....2...4.8..91...19.........7.8.....31..4..9........75...6943.',
    '819546723254173986673928514482691375195237648367485192731854269946312857528769431',
  ),
  Difficulty.hard: (
    '1.8..5....5.2.8...23...........591........69.7.1.3......6.7...8...8..5.....4..3.1',
    '178365429659248713234917856862759134543182697791634285326571948417893562985426371',
  ),
  Difficulty.expert: (
    '..86..5.27.......1..31.2.....7.5....3......18.4....2..6.12...3.47.5............54',
    '918634572724895361563172489287951643395426718146387295651248937479513826832769154',
  ),
};

void expectValidSudokuRules(List<int> solution) {
  expect(solution.length, 81);
  for (final house in houses) {
    final digits = [for (final c in house) solution[c]]..sort();
    expect(digits, [1, 2, 3, 4, 5, 6, 7, 8, 9], reason: 'house $house');
  }
}

void main() {
  group('golden sample seeds', () {
    for (final d in Difficulty.values) {
      test('v1-${d.code}-$goldenSeed', () {
        final p = SudokuGenerator.generate(goldenSeed, d);
        expect(formatGrid(p.givens), golden[d]!.$1);
        expect(formatGrid(p.solution), golden[d]!.$2);
        expect(p.rating.difficulty, d);
      });
    }
  });

  group('determinism (friend challenge)', () {
    test('same seed + difficulty -> identical board and solution', () {
      for (final d in Difficulty.values) {
        final a = SudokuGenerator.generate(555, d);
        final b = SudokuGenerator.generate(555, d);
        expect(a.givens, b.givens);
        expect(a.solution, b.solution);
      }
    });

    test('share code round-trips to the same puzzle', () {
      final p = SudokuGenerator.generate(4242, Difficulty.hard);
      final code = p.code.toString();
      expect(code, 'v1-H-4242');
      final q = SudokuGenerator.fromCode(ChallengeCode.parse(code));
      expect(q.givens, p.givens);
    });

    test('different seeds give different boards', () {
      final boards = {
        for (var s = 0; s < 10; s++) formatGrid(SudokuGenerator.generate(s, Difficulty.easy).givens),
      };
      expect(boards.length, 10);
    });

    test('negative / oversized seeds normalise to 32 bits', () {
      final a = SudokuGenerator.generate(-1, Difficulty.easy);
      final b = SudokuGenerator.generate(0xFFFFFFFF, Difficulty.easy);
      expect(a.givens, b.givens);
      expect(a.code.seed, 0xFFFFFFFF);
    });

    test('codes from another generator version are rejected', () {
      expect(() => SudokuGenerator.fromCode(ChallengeCode(1, Difficulty.easy, version: 2)),
          throwsUnsupportedError);
    });
  });

  group('ChallengeCode parsing', () {
    test('accepts valid codes, case-insensitive', () {
      final c = ChallengeCode.parse(' v1-x-123 ');
      expect(c.difficulty, Difficulty.expert);
      expect(c.seed, 123);
      expect(c.version, 1);
    });

    test('rejects malformed codes', () {
      for (final bad in ['', 'v1-Q-1', '1-E-1', 'v1-E-', 'v1-E-99999999999', 'v1-E-12a']) {
        expect(ChallengeCode.tryParse(bad), isNull, reason: bad);
      }
    });
  });

  group('every generated board is valid, unique and correctly graded', () {
    const seedsPerTier = 30;
    for (final d in Difficulty.values) {
      test('${d.label} x $seedsPerTier seeds', () {
        final spec = kTierSpecs[d]!;
        for (var seed = 1000; seed < 1000 + seedsPerTier; seed++) {
          final p = SudokuGenerator.generate(seed, d);
          final why = '${p.code}';
          expectValidSudokuRules(p.solution);
          expect(hasNoConflicts(p.givens), isTrue, reason: why);
          for (var i = 0; i < 81; i++) {
            if (p.givens[i] != 0) expect(p.givens[i], p.solution[i], reason: why);
          }
          // Independent oracle, not the generator's own backtracker.
          expect(naiveCountSolutions(p.givens), 1, reason: '$why must be unique');
          expect(p.rating.difficulty, d, reason: why);
          expect(p.clueCount, inInclusiveRange(spec.minClues, spec.maxClues), reason: why);
          expect(p.matchesRequestedDifficulty, isTrue, reason: why);
        }
      }, timeout: const Timeout(Duration(minutes: 3)));
    }
  });

  group('Backtracker', () {
    test('detects multiple solutions and invalid grids', () {
      final empty = List<int>.filled(81, 0);
      expect(Backtracker.countSolutions(empty), 2);
      final bad = List<int>.filled(81, 0)
        ..[0] = 5
        ..[1] = 5;
      expect(Backtracker.countSolutions(bad), 0);
      expect(Backtracker.solve(bad), isNull);
    });

    test('solves a golden puzzle to its solution', () {
      final g = parseGrid(golden[Difficulty.expert]!.$1);
      expect(formatGrid(Backtracker.solve(g)!), golden[Difficulty.expert]!.$2);
    });
  });
}
