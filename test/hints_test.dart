import 'package:sudoku_engine/sudoku_engine.dart';
import 'package:test/test.dart';

void main() {
  final puzzle = SudokuGenerator.generate(20261128, Difficulty.medium);
  final helper = HintHelper.forPuzzle(puzzle);
  final firstEmpty = puzzle.givens.indexOf(0);

  group('verifyCell', () {
    test('correct digit', () {
      final c = helper.verifyCell(puzzle.givens, firstEmpty, puzzle.solution[firstEmpty]);
      expect(c.isCorrect, isTrue);
      expect(c.hasConflict, isFalse);
    });

    test('wrong digit that clashes with a peer reports the clash', () {
      // Pick a digit already present in the same row as a given.
      final row = rowOf(firstEmpty);
      final peerGiven = [for (var col = 0; col < 9; col++) row * 9 + col]
          .firstWhere((i) => puzzle.givens[i] != 0);
      final c = helper.verifyCell(puzzle.givens, firstEmpty, puzzle.givens[peerGiven]);
      expect(c.isCorrect, isFalse);
      expect(c.conflicts, contains(peerGiven));
    });

    test('rejects out-of-range input', () {
      expect(() => helper.verifyCell(puzzle.givens, 81, 1), throwsRangeError);
      expect(() => helper.verifyCell(puzzle.givens, 0, 10), throwsRangeError);
    });
  });

  group('nextHint', () {
    test('reveals exactly one correct cell, deterministically', () {
      final a = helper.nextHint(puzzle.givens);
      final b = helper.nextHint(puzzle.givens);
      expect(a.kind, HintKind.logicalMove);
      expect(a.digit, puzzle.solution[a.cell!]);
      expect(puzzle.givens[a.cell!], 0);
      expect([b.cell, b.digit, b.step!.technique], [a.cell, a.digit, a.step!.technique]);
      expect(a.nudge, isNotEmpty);
      expect(a.nudge, isNot(contains(cellName(a.cell!)))); // nudge doesn't spoil
    });

    test('reports a wrong entry before suggesting logic', () {
      final board = List<int>.of(puzzle.givens);
      final wrong = puzzle.solution[firstEmpty] % 9 + 1;
      board[firstEmpty] = wrong;
      final h = helper.nextHint(board);
      expect(h.kind, HintKind.fixMistake);
      expect(h.cell, firstEmpty);
      expect(h.digit, wrong);
      expect(helper.findMistakes(board), [firstEmpty]);
    });

    test('refuses a board whose givens were modified', () {
      final board = List<int>.of(puzzle.givens);
      final given = board.indexWhere((v) => v != 0);
      board[given] = 0;
      expect(() => helper.nextHint(board), throwsArgumentError);
    });

    test('solved board', () {
      expect(helper.nextHint(puzzle.solution).kind, HintKind.solved);
    });

    for (final d in [Difficulty.easy, Difficulty.medium, Difficulty.hard]) {
      test('following hints alone solves ${d.label} boards with pure logic', () {
        for (var seed = 0; seed < 10; seed++) {
          final p = SudokuGenerator.generate(seed, d);
          final h = HintHelper.forPuzzle(p);
          final board = List<int>.of(p.givens);
          var hardest = Difficulty.easy;
          while (true) {
            final hint = h.nextHint(board);
            if (hint.kind == HintKind.solved) break;
            expect(hint.kind, HintKind.logicalMove, reason: '${p.code}');
            final t = hint.hardestTechnique!.tier;
            if (t.index > hardest.index) hardest = t;
            board[hint.cell!] = hint.digit!;
          }
          expect(board, p.solution);
          expect(hardest, d, reason: 'hints should need the puzzle\'s own tier');
        }
      });
    }

    test('Expert boards fall back to a labelled single-cell reveal', () {
      var reveals = 0;
      for (var seed = 0; seed < 5; seed++) {
        final p = SudokuGenerator.generate(seed, Difficulty.expert);
        final h = HintHelper.forPuzzle(p);
        final board = List<int>.of(p.givens);
        while (true) {
          final hint = h.nextHint(board);
          if (hint.kind == HintKind.solved) break;
          expect(hint.kind, anyOf(HintKind.logicalMove, HintKind.reveal));
          if (hint.kind == HintKind.reveal) reveals++;
          expect(hint.digit, p.solution[hint.cell!]);
          board[hint.cell!] = hint.digit!;
        }
        expect(board, p.solution);
      }
      expect(reveals, greaterThan(0));
    });

    test('elimination steps are surfaced as supporting steps', () {
      // Hard puzzles need eliminations before some placements.
      final p = SudokuGenerator.generate(20261128, Difficulty.hard);
      final h = HintHelper.forPuzzle(p);
      final board = List<int>.of(p.givens);
      var sawSupport = false;
      while (!sawSupport) {
        final hint = h.nextHint(board);
        if (hint.kind == HintKind.solved) break;
        if (hint.supportingSteps.isNotEmpty) {
          sawSupport = true;
          expect(hint.supportingSteps.every((s) => !s.isPlacement), isTrue);
          expect(hint.highlightCells, isNotEmpty);
        }
        board[hint.cell!] = hint.digit!;
      }
      expect(sawSupport, isTrue);
    });
  });
}
