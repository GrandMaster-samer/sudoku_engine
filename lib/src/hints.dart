import 'difficulty.dart';
import 'generator.dart';
import 'grid.dart';
import 'logic_solver.dart';

enum HintKind {
  /// The player has a wrong digit somewhere; fix that first.
  fixMistake,

  /// A cell that follows logically from the current board.
  logicalMove,

  /// No implemented technique applies (some Expert boards): we reveal the
  /// most constrained cell from the stored solution and say so.
  reveal,

  /// Nothing left to do.
  solved,
}

class CellCheck {
  final bool isCorrect;

  /// Peers holding the same digit (visible rule violations).
  final List<int> conflicts;

  const CellCheck(this.isCorrect, this.conflicts);
  bool get hasConflict => conflicts.isNotEmpty;
}

class Hint {
  final HintKind kind;
  final int? cell;

  /// Digit to place (logicalMove/reveal) or the wrong digit (fixMistake).
  final int? digit;

  /// The step that places the digit, if [kind] is logicalMove.
  final LogicStep? step;

  /// Elimination steps a player needs before [step] becomes visible.
  /// Empty for plain singles.
  final List<LogicStep> supportingSteps;

  /// Show this first: where to look, without the answer.
  final String nudge;

  /// Show this when the player asks again: the full answer.
  final String explanation;

  const Hint({
    required this.kind,
    this.cell,
    this.digit,
    this.step,
    this.supportingSteps = const [],
    required this.nudge,
    required this.explanation,
  });

  /// Hardest technique involved (placement or its supporting eliminations).
  Technique? get hardestTechnique {
    Technique? t = step?.technique;
    for (final s in supportingSteps) {
      if (t == null || s.technique.index > t.index) t = s.technique;
    }
    return t;
  }

  /// Cells a UI should highlight.
  List<int> get highlightCells => [
        for (final s in supportingSteps) ...s.patternCells,
        ...?step?.patternCells,
      ];
}

/// Verifies cells and suggests ONE next move at a time.
class HintHelper {
  final List<int> givens;
  final List<int> solution;

  HintHelper(this.givens, this.solution) {
    checkGridShape(givens);
    checkGridShape(solution);
    if (!isSolvedGrid(solution)) throw ArgumentError('solution is not a solved grid');
  }

  factory HintHelper.forPuzzle(Puzzle p) => HintHelper(p.givens, p.solution);

  /// Would placing [value] at [cell] be correct? Also reports which peers
  /// on the current [board] clash with it.
  CellCheck verifyCell(List<int> board, int cell, int value) {
    RangeError.checkValueInInterval(cell, 0, kCells - 1, 'cell');
    RangeError.checkValueInInterval(value, 1, 9, 'value');
    return CellCheck(solution[cell] == value, conflictsAt(board, cell, value));
  }

  /// Non-given cells whose digit differs from the solution, ascending.
  List<int> findMistakes(List<int> board) => [
        for (var i = 0; i < kCells; i++)
          if (board[i] != 0 && board[i] != solution[i]) i,
      ];

  /// The next hint for [board]. Deterministic: same board -> same hint.
  Hint nextHint(List<int> board) {
    checkGridShape(board);
    for (var i = 0; i < kCells; i++) {
      if (givens[i] != 0 && board[i] != givens[i]) {
        throw ArgumentError('Given at ${cellName(i)} was modified');
      }
    }

    // Logic on a board containing wrong digits produces nonsense, so any
    // mistake is reported first.
    final mistakes = findMistakes(board);
    if (mistakes.isNotEmpty) {
      final c = mistakes.first;
      final clash = conflictsAt(board, c);
      return Hint(
        kind: HintKind.fixMistake,
        cell: c,
        digit: board[c],
        nudge: mistakes.length == 1
            ? 'One of your digits is wrong.'
            : '${mistakes.length} of your digits are wrong.',
        explanation: clash.isEmpty
            ? '${board[c]} at ${cellName(c)} is not correct.'
            : '${board[c]} at ${cellName(c)} clashes with ${clash.map(cellName).join(', ')}.',
      );
    }

    if (!board.contains(0)) {
      return const Hint(kind: HintKind.solved, nudge: 'Solved!', explanation: 'Solved!');
    }

    // Eliminations alone don't change the board, so keep applying them
    // until a placement appears; report them as supporting steps.
    final solver = LogicSolver(board);
    final supporting = <LogicStep>[];
    while (true) {
      final step = solver.findStep();
      if (step == null) break;
      if (step.isPlacement) {
        final p = step.placement!;
        return Hint(
          kind: HintKind.logicalMove,
          cell: p.cell,
          digit: p.digit,
          step: step,
          supportingSteps: List.unmodifiable(supporting),
          nudge: supporting.isEmpty ? step.nudge : supporting.first.nudge,
          explanation: [
            for (final s in supporting) s.explanation,
            step.explanation,
          ].join(' Then: '),
        );
      }
      supporting.add(step);
      solver.apply(step);
    }

    // Stuck: reveal the most constrained empty cell (lowest index on ties).
    var best = -1, bestCount = 10;
    for (var i = 0; i < kCells; i++) {
      if (solver.values[i] != 0) continue;
      final n = popcount9(solver.candidates[i]);
      if (n < bestCount) {
        best = i;
        bestCount = n;
      }
    }
    return Hint(
      kind: HintKind.reveal,
      cell: best,
      digit: solution[best],
      supportingSteps: List.unmodifiable(supporting),
      nudge: 'This position needs an advanced technique. Try ${cellName(best)}.',
      explanation: '${cellName(best)} is ${solution[best]} '
          '(revealed: no basic technique applies here).',
    );
  }
}
