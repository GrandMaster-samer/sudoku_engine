import 'package:flutter/foundation.dart';
import 'package:sudoku_engine/sudoku_engine.dart';

/// Generates off the UI thread where possible (on web `compute` runs inline).
Future<Puzzle> generatePuzzle(ChallengeCode code) =>
    compute(_generate, code.toString());

Puzzle _generate(String code) =>
    SudokuGenerator.fromCode(ChallengeCode.parse(code));

class _Snapshot {
  final List<int> board;
  final List<int> notes;
  _Snapshot(List<int> b, List<int> n) : board = List.of(b), notes = List.of(n);
}

/// All game rules and state, free of widgets so it is unit-testable.
class GameController extends ChangeNotifier {
  GameController(this.puzzle)
    : helper = HintHelper.forPuzzle(puzzle),
      board = List.of(puzzle.givens),
      notes = List.filled(81, 0) {
    _clock.start();
  }

  final Puzzle puzzle;
  final HintHelper helper;

  /// Current digits (0 = empty). Givens never change.
  final List<int> board;

  /// Pencil marks per cell, bit (d-1) for digit d.
  final List<int> notes;

  int? selected;
  bool notesMode = false;
  int mistakes = 0;
  int hintsUsed = 0;

  /// The hint on screen, if any. [hintRevealed] = answer already applied.
  Hint? activeHint;
  bool hintRevealed = false;

  /// Set once the board is solved.
  ScoreBreakdown? result;

  final _undo = <_Snapshot>[];
  final _clock = Stopwatch();

  bool get isComplete => result != null;
  bool get canUndo => _undo.isNotEmpty && !isComplete;
  int get elapsedSeconds => result?.elapsedSeconds ?? _clock.elapsed.inSeconds;
  bool get isPaused => !_clock.isRunning && !isComplete;

  bool isGiven(int cell) => puzzle.givens[cell] != 0;
  bool isWrong(int cell) =>
      board[cell] != 0 && board[cell] != puzzle.solution[cell];

  /// How many of [digit] are correctly placed (number pad greys out at 9).
  int placedCount(int digit) {
    var n = 0;
    for (var i = 0; i < 81; i++) {
      if (board[i] == digit && !isWrong(i)) n++;
    }
    return n;
  }

  // ------------------------------------------------------------ selection

  void select(int cell) {
    selected = cell;
    notifyListeners();
  }

  void moveSelection(int dRow, int dCol) {
    final cur = selected ?? 40;
    final r = (cur ~/ 9 + dRow) % 9, c = (cur % 9 + dCol) % 9;
    select(r * 9 + c);
  }

  void toggleNotesMode() {
    notesMode = !notesMode;
    notifyListeners();
  }

  // ---------------------------------------------------------------- input

  void input(int digit) {
    final cell = selected;
    if (cell == null || isComplete || isGiven(cell)) return;
    if (notesMode) {
      if (board[cell] != 0) return;
      _pushUndo();
      notes[cell] ^= 1 << (digit - 1);
    } else {
      if (board[cell] == digit) return;
      _pushUndo();
      _place(cell, digit);
    }
    activeHint = null;
    notifyListeners();
  }

  void erase() {
    final cell = selected;
    if (cell == null || isComplete || isGiven(cell)) return;
    if (board[cell] == 0 && notes[cell] == 0) return;
    _pushUndo();
    board[cell] = 0;
    notes[cell] = 0;
    activeHint = null;
    notifyListeners();
  }

  void undo() {
    if (!canUndo) return;
    final s = _undo.removeLast();
    board.setAll(0, s.board);
    notes.setAll(0, s.notes);
    activeHint = null;
    notifyListeners();
  }

  void _pushUndo() => _undo.add(_Snapshot(board, notes));

  void _place(int cell, int digit) {
    board[cell] = digit;
    notes[cell] = 0;
    if (digit != puzzle.solution[cell]) {
      mistakes++;
      return;
    }
    final clear = ~(1 << (digit - 1));
    for (final p in peers[cell]) {
      notes[p] &= clear;
    }
    if (listEquals(board, puzzle.solution)) {
      _clock.stop();
      result = computeScore(
        puzzle.code.difficulty,
        _clock.elapsed.inSeconds,
        mistakes,
        hintsUsed,
      );
      selected = null;
    }
  }

  // ---------------------------------------------------------------- hints

  /// Step 1: show where to look (counts as one hint).
  void requestHint() {
    if (isComplete) return;
    final hint = helper.nextHint(board);
    if (hint.kind == HintKind.solved) return;
    hintsUsed++;
    activeHint = hint;
    hintRevealed = false;
    if (hint.kind == HintKind.fixMistake) selected = hint.cell;
    notifyListeners();
  }

  /// Step 2: apply the answer of the active hint (no extra cost).
  void revealHint() {
    final hint = activeHint;
    if (hint == null || hintRevealed || isComplete) return;
    final cell = hint.cell!;
    _pushUndo();
    if (hint.kind == HintKind.fixMistake) {
      board[cell] = 0;
    } else {
      _place(cell, hint.digit!);
    }
    if (!isComplete) selected = cell;
    hintRevealed = true;
    notifyListeners();
  }

  void dismissHint() {
    activeHint = null;
    notifyListeners();
  }

  /// Cells the board should tint for the active hint.
  Set<int> get hintHighlight {
    final h = activeHint;
    if (h == null) return const {};
    if (h.kind == HintKind.fixMistake) return {h.cell!};
    if (hintRevealed) return {...h.highlightCells, h.cell!};
    // Nudge stage: only the house to look at, never the cell itself.
    final house = h.supportingSteps.isNotEmpty
        ? h.supportingSteps.first.house
        : h.step?.house;
    return house == null ? const {} : houses[house].toSet();
  }

  // ---------------------------------------------------------------- clock

  void pause() {
    if (isComplete) return;
    _clock.stop();
    notifyListeners();
  }

  void resume() {
    if (isComplete) return;
    _clock.start();
    notifyListeners();
  }
}
