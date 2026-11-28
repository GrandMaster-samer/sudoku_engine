/// Deterministic seeded 9x9 Sudoku engine with friend-challenge support.
library;

export 'src/backtracker.dart' show Backtracker;
export 'src/difficulty.dart';
export 'src/generator.dart';
export 'src/grid.dart'
    show
        kCells,
        parseGrid,
        formatGrid,
        prettyGrid,
        cellName,
        houseName,
        rowOf,
        colOf,
        boxOf,
        houses,
        peers,
        conflictsAt,
        hasNoConflicts,
        isSolvedGrid;
export 'src/hints.dart';
export 'src/logic_solver.dart';
export 'src/rng.dart';
export 'src/scoring.dart';
