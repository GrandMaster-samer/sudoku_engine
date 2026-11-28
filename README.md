# sudoku_engine

Pure-Dart 9x9 Sudoku engine for a Flutter game with friend challenges.
No Flutter dependency, so it runs on Android, iOS, desktop, and web.

**Play it in your browser (works on phones):** https://grandmaster-samer.github.io/sudoku_engine/
The Flutter app lives in [`app/`](app/README.md). Every push to `main` runs the tests and redeploys the web version.

## Usage

```dart
import 'package:sudoku_engine/sudoku_engine.dart';

// Host creates a challenge and shares the code.
final puzzle = SudokuGenerator.generate(123456, Difficulty.hard);
final share = puzzle.code.toString();            // "v1-H-123456"

// Friend opens it: identical givens + solution on every device.
final same = SudokuGenerator.fromCode(ChallengeCode.parse(share));

// Hints & checking.
final helper = HintHelper.forPuzzle(same);
helper.verifyCell(board, cell, digit);           // CellCheck(isCorrect, conflicts)
final hint = helper.nextHint(board);             // one move only
hint.nudge;        // "Look for a Hidden Single in box 5."  (show first)
hint.explanation;  // "7 can only go in R4C6 in box 5."     (show on 2nd tap)

// Scoring.
final score = computeScore(Difficulty.hard, 754, 2, 1);
print(score);          // readable breakdown
score.toJson();        // for your backend / leaderboard
```

In Flutter, run generation off the UI thread:
`final p = await compute((s) => SudokuGenerator.generate(s, Difficulty.expert), seed);`

Timing: on a desktop VM (JIT), worst case over 40 seeds per tier was under 0.4s.
Phones (AOT on ARM) were not measured. Compiled JS ran about 4× slower, and on
Flutter web `compute` runs on the main thread, so show a spinner there.

## Difficulty

| Tier   | Hardest technique required                             | Clues  |
|--------|--------------------------------------------------------|--------|
| Easy   | Hidden / Naked Single                                  | 36–46  |
| Medium | Pointing, Box/Line Reduction, Naked/Hidden Pair         | 28–35  |
| Hard   | Naked/Hidden Triple, X-Wing, Swordfish, XY-Wing        | 24–31  |
| Expert | Something beyond the Hard set (chains, coloring, ...)   | 17–30  |

Every board has exactly one solution. The tests confirm this with a solution
counter that is written separately from the generator's own.
On Expert boards, a hint can get stuck when no implemented technique applies.
It then reveals the most constrained cell from the solution, marked as
`HintKind.reveal`.

## Scoring

`score = base + timeBonus − 5%·base·mistakes − 10%·base·hints`, with a minimum of 10% of base.
The time bonus is half of base at 0s, a quarter at par, and 0 at 2×par.

| Tier   | Base | Par    |
|--------|------|--------|
| Easy   | 1000 | 6 min  |
| Medium | 2000 | 10 min |
| Hard   | 3500 | 18 min |
| Expert | 5000 | 30 min |

## Sample seeds (golden fixtures, checked on Dart VM and compiled JS)

| Code             | Givens |
|------------------|--------|
| v1-E-20261128 | `37.9....4........1856...39....1392.7947.62.35.1.4...8...527.41.1..3...5...9.1...3` |
| v1-M-20261128 | `.....6..32.41.3986....2...4.8..91...19.........7.8.....31..4..9........75...6943.` |
| v1-H-20261128 | `1.8..5....5.2.8...23...........591........69.7.1.3......6.7...8...8..5.....4..3.1` |
| v1-X-20261128 | `..86..5.27.......1..31.2.....7.5....3......18.4....2..6.12...3.47.5............54` |

**If any change alters these boards, bump `kGeneratorVersion`.** Otherwise
two friends on different app versions would get different puzzles.

## Commands

```
dart test                     # full suite, VM
dart test -p node test/rng_test.dart test/generator_test.dart   # web determinism
dart run tool/stats.dart 40   # generation time / hit-rate per tier
```

**Troubleshooting (Windows):** if `dart test` fails with *"The system cannot
find the file specified (process_win.cc)"*, the package folder path is too
deep. Move it to a shorter path (e.g. `C:\dev\sudoku_engine`).
