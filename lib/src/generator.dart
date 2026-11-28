import 'backtracker.dart';
import 'difficulty.dart';
import 'grid.dart';
import 'logic_solver.dart';
import 'rng.dart';

/// Bump this whenever ANY change could alter generated boards (PRNG,
/// digging order, tier rules, technique set...). Old codes keep their
/// version so the app can refuse or route them instead of silently
/// producing a different board for each friend.
const int kGeneratorVersion = 1;

/// What two friends share: (version, difficulty, seed) fully determines
/// the board. Text form: `v1-H-1234567`.
class ChallengeCode {
  final int version;
  final Difficulty difficulty;

  /// Unsigned 32-bit seed (any int you pass is normalised).
  final int seed;

  ChallengeCode(int seed, this.difficulty, {this.version = kGeneratorVersion})
      : seed = seed & 0xFFFFFFFF;

  static final _pattern = RegExp(r'^v(\d+)-([EMHX])-(\d{1,10})$', caseSensitive: false);

  static ChallengeCode parse(String text) {
    final m = _pattern.firstMatch(text.trim());
    if (m == null) throw FormatException('Invalid challenge code', text);
    final seed = int.parse(m.group(3)!);
    if (seed > 0xFFFFFFFF) throw FormatException('Seed out of range', text);
    return ChallengeCode(seed, Difficulty.fromCode(m.group(2)!),
        version: int.parse(m.group(1)!));
  }

  static ChallengeCode? tryParse(String text) {
    try {
      return parse(text);
    } on FormatException {
      return null;
    }
  }

  @override
  String toString() => 'v$version-${difficulty.code}-$seed';

  @override
  bool operator ==(Object other) =>
      other is ChallengeCode &&
      other.version == version &&
      other.difficulty == difficulty &&
      other.seed == seed;

  @override
  int get hashCode => Object.hash(version, difficulty, seed);
}

/// Clue-count rules per tier. `floor` stops digging; the band is checked
/// on the finished puzzle together with the technique tier.
class TierSpec {
  final int floor;
  final int minClues;
  final int maxClues;
  const TierSpec(this.floor, this.minClues, this.maxClues);
}

const Map<Difficulty, TierSpec> kTierSpecs = {
  Difficulty.easy: TierSpec(36, 36, 46),
  Difficulty.medium: TierSpec(28, 28, 35),
  Difficulty.hard: TierSpec(24, 24, 31),
  Difficulty.expert: TierSpec(17, 17, 30),
};

class Puzzle {
  final ChallengeCode code;
  final List<int> givens;
  final List<int> solution;
  final DifficultyRating rating;

  /// Which attempt produced this puzzle (diagnostics only).
  final int attempt;

  /// False only in the (rare, still deterministic) fallback case where no
  /// attempt matched the requested tier exactly.
  bool get matchesRequestedDifficulty =>
      rating.difficulty == code.difficulty && _inBand(clueCount, code.difficulty);

  Puzzle._(this.code, this.givens, this.solution, this.rating, this.attempt);

  int get clueCount => givens.where((v) => v != 0).length;

  bool isGiven(int cell) => givens[cell] != 0;

  @override
  String toString() => 'Puzzle $code: ${formatGrid(givens)} ($rating, $clueCount clues)';
}

bool _inBand(int clues, Difficulty d) {
  final s = kTierSpecs[d]!;
  return clues >= s.minClues && clues <= s.maxClues;
}

class SudokuGenerator {
  /// Upper bound on attempts. Bounded by COUNT (never by wall-clock time)
  /// so slow and fast phones produce the same board.
  static const int maxAttempts = 400;

  /// Generates the puzzle for a share code.
  static Puzzle fromCode(ChallengeCode code) {
    if (code.version != kGeneratorVersion) {
      throw UnsupportedError(
          'Challenge ${code} was made with generator v${code.version}; '
          'this build only has v$kGeneratorVersion.');
    }
    return generate(code.seed, code.difficulty);
  }

  /// Same (seed, difficulty) -> same puzzle and solution, on every platform.
  static Puzzle generate(int seed, Difficulty difficulty) {
    final code = ChallengeCode(seed, difficulty);
    Puzzle? best;
    var bestDistance = 1 << 30;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final rng = SeededRng(SeededRng.mix(
          [kGeneratorVersion, code.seed, difficulty.index, attempt]));
      final solution = Backtracker.randomFullGrid(rng);
      final givens = _dig(solution, rng, difficulty);
      final rating = LogicSolver.rate(givens);
      final p = Puzzle._(code, givens, solution, rating, attempt);
      if (p.matchesRequestedDifficulty) return p;
      // Deterministic fallback: closest tier, earliest attempt wins ties.
      final distance = (rating.difficulty.index - difficulty.index).abs() * 100 +
          (_inBand(p.clueCount, difficulty) ? 0 : 1);
      if (distance < bestDistance) {
        best = p;
        bestDistance = distance;
      }
    }
    return best!;
  }

  /// Removes clues in a seeded random order, keeping a removal only if the
  /// puzzle stays uniquely solvable AND (below Expert) still solvable using
  /// techniques no harder than the requested tier.
  static List<int> _dig(List<int> solution, SeededRng rng, Difficulty d) {
    if (d == Difficulty.hard) return _digToEdge(solution, rng, d);
    final spec = kTierSpecs[d]!;
    final grid = List<int>.of(solution);
    final order = List<int>.generate(kCells, (i) => i);
    rng.shuffle(order);
    var clues = kCells;
    for (final cell in order) {
      if (clues <= spec.floor) break;
      final saved = grid[cell];
      grid[cell] = 0;
      // Every technique is sound (it only removes candidates that cannot be
      // in ANY solution), so if logic alone completes the grid, the
      // solution is unique — no backtracking needed below Expert.
      final ok = d == Difficulty.expert
          ? Backtracker.hasUniqueSolution(grid)
          : LogicSolver.solvableWithin(grid, d);
      if (ok) {
        clues--;
      } else {
        grid[cell] = saved;
      }
    }
    return grid;
  }

  /// Capped digging rarely lands exactly on Hard (it usually ends at
  /// Medium). Instead: dig to a minimal unique puzzle, then add solution
  /// digits back at the most constrained cell wherever a solver limited to
  /// [cap] gets stuck. The result sits right at the edge of [cap].
  static List<int> _digToEdge(List<int> solution, SeededRng rng, Difficulty cap) {
    final grid = _dig(solution, rng, Difficulty.expert);
    while (true) {
      final s = LogicSolver(grid);
      if (s.solveWithin(cap)) return grid;
      var best = -1, bestCount = 10;
      for (var i = 0; i < kCells; i++) {
        if (s.values[i] != 0) continue;
        final n = popcount9(s.candidates[i]);
        if (n < bestCount) {
          best = i;
          bestCount = n;
        }
      }
      grid[best] = solution[best];
    }
  }
}
