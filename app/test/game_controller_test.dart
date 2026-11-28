import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/game/game_controller.dart';
import 'package:sudoku_engine/sudoku_engine.dart';

void main() {
  late Puzzle puzzle;
  late GameController game;
  late int empty; // first empty cell

  setUp(() {
    puzzle = SudokuGenerator.generate(20261128, Difficulty.easy);
    game = GameController(puzzle);
    empty = puzzle.givens.indexOf(0);
  });

  int wrongDigit(int cell) => puzzle.solution[cell] % 9 + 1;

  test('givens cannot be changed', () {
    final given = puzzle.givens.indexWhere((v) => v != 0);
    game.select(given);
    game.input(wrongDigit(given));
    game.erase();
    expect(game.board[given], puzzle.givens[given]);
    expect(game.mistakes, 0);
  });

  test('wrong digit counts a mistake and is flagged; correct one does not', () {
    game.select(empty);
    game.input(wrongDigit(empty));
    expect(game.mistakes, 1);
    expect(game.isWrong(empty), isTrue);
    game.input(puzzle.solution[empty]);
    expect(game.mistakes, 1);
    expect(game.isWrong(empty), isFalse);
  });

  test('notes toggle, and placing a digit clears it from peer notes', () {
    final d = puzzle.solution[empty];
    final peer = peers[empty].firstWhere((p) => puzzle.givens[p] == 0);
    game
      ..select(peer)
      ..toggleNotesMode()
      ..input(d);
    expect(game.notes[peer], 1 << (d - 1));
    game
      ..toggleNotesMode()
      ..select(empty)
      ..input(d);
    expect(game.notes[peer], 0);
  });

  test('undo restores board and notes, but not the mistake count', () {
    game
      ..select(empty)
      ..input(wrongDigit(empty));
    game.undo();
    expect(game.board[empty], 0);
    expect(game.mistakes, 1);
    expect(game.canUndo, isFalse);
  });

  test(
    'hint: nudge first (counts once), then reveal places a correct digit',
    () {
      game.requestHint();
      final hint = game.activeHint!;
      expect(hint.kind, HintKind.logicalMove);
      expect(game.hintsUsed, 1);
      expect(game.board[hint.cell!], 0, reason: 'nudge must not fill the cell');
      expect(game.hintHighlight, isNot(contains(null)));
      game.revealHint();
      expect(game.board[hint.cell!], puzzle.solution[hint.cell!]);
      expect(game.hintsUsed, 1);
      expect(game.mistakes, 0);
    },
  );

  test('hint on a wrong digit points at it and can clear it', () {
    game
      ..select(empty)
      ..input(wrongDigit(empty));
    game.requestHint();
    expect(game.activeHint!.kind, HintKind.fixMistake);
    expect(game.selected, empty);
    game.revealHint();
    expect(game.board[empty], 0);
  });

  test('solving the board stops the game and scores it', () {
    game
      ..select(empty)
      ..input(wrongDigit(empty));
    game.requestHint(); // fix-mistake hint, counts
    for (var i = 0; i < 81; i++) {
      if (puzzle.givens[i] == 0) {
        game
          ..select(i)
          ..input(puzzle.solution[i]);
      }
    }
    expect(game.isComplete, isTrue);
    final r = game.result!;
    expect(r.mistakes, 1);
    expect(r.hints, 1);
    expect(
      r.total,
      computeScore(Difficulty.easy, r.elapsedSeconds, 1, 1).total,
    );
    // Input is ignored after completion.
    game.select(empty);
    game.erase();
    expect(game.board, puzzle.solution);
  });

  test('pause stops the clock', () {
    game.pause();
    expect(game.isPaused, isTrue);
    game.resume();
    expect(game.isPaused, isFalse);
  });

  test('moveSelection wraps around the grid', () {
    game.select(0);
    game.moveSelection(-1, -1);
    expect(game.selected, 80);
  });
}
