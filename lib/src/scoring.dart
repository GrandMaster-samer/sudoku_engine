import 'difficulty.dart';

/// Scoring constants per tier. Integer-only math everywhere so both
/// friends' devices compute exactly the same score.
class ScoringRules {
  final int basePoints;

  /// "Good" completion time. Finishing at par earns half the time bonus.
  final int parSeconds;

  const ScoringRules(this.basePoints, this.parSeconds);

  /// Time bonus at 0s is half the base; it decays linearly to 0 at 2×par.
  int get maxTimeBonus => basePoints ~/ 2;
  int get mistakePenalty => basePoints ~/ 20; // 5% of base each
  int get hintPenalty => basePoints ~/ 10; // 10% of base each
  int get floor => basePoints ~/ 10; // finishing always earns 10% of base
}

const Map<Difficulty, ScoringRules> kScoringRules = {
  Difficulty.easy: ScoringRules(1000, 6 * 60),
  Difficulty.medium: ScoringRules(2000, 10 * 60),
  Difficulty.hard: ScoringRules(3500, 18 * 60),
  Difficulty.expert: ScoringRules(5000, 30 * 60),
};

class ScoreBreakdown {
  final Difficulty difficulty;
  final int elapsedSeconds;
  final int mistakes;
  final int hints;
  final int basePoints;
  final int parSeconds;
  final int timeBonus;
  final int mistakePenalty;
  final int hintPenalty;

  /// True if the floor kicked in (penalties would have gone lower).
  final bool floorApplied;
  final int total;

  const ScoreBreakdown({
    required this.difficulty,
    required this.elapsedSeconds,
    required this.mistakes,
    required this.hints,
    required this.basePoints,
    required this.parSeconds,
    required this.timeBonus,
    required this.mistakePenalty,
    required this.hintPenalty,
    required this.floorApplied,
    required this.total,
  });

  Map<String, Object> toJson() => {
        'difficulty': difficulty.label,
        'elapsedSeconds': elapsedSeconds,
        'mistakes': mistakes,
        'hints': hints,
        'basePoints': basePoints,
        'parSeconds': parSeconds,
        'timeBonus': timeBonus,
        'mistakePenalty': -mistakePenalty,
        'hintPenalty': -hintPenalty,
        'floorApplied': floorApplied,
        'total': total,
      };

  @override
  String toString() => [
        '${difficulty.label} base     ${basePoints.toString().padLeft(6)}',
        'Time bonus      ${('+$timeBonus').padLeft(6)}  (${elapsedSeconds}s, par ${parSeconds}s)',
        'Mistakes x$mistakes    ${('-$mistakePenalty').padLeft(6)}',
        'Hints x$hints       ${('-$hintPenalty').padLeft(6)}',
        'Total           ${total.toString().padLeft(6)}${floorApplied ? '  (minimum score)' : ''}',
      ].join('\n');
}

/// score = base + timeBonus - mistakes×5%base - hints×10%base,
/// never below 10% of base.
ScoreBreakdown computeScore(
  Difficulty difficulty,
  int elapsedSeconds,
  int mistakesCount,
  int hintsUsed,
) {
  if (elapsedSeconds < 0) throw ArgumentError.value(elapsedSeconds, 'elapsedSeconds', 'must be >= 0');
  if (mistakesCount < 0) throw ArgumentError.value(mistakesCount, 'mistakesCount', 'must be >= 0');
  if (hintsUsed < 0) throw ArgumentError.value(hintsUsed, 'hintsUsed', 'must be >= 0');

  final r = kScoringRules[difficulty]!;
  final window = 2 * r.parSeconds;
  final remaining = elapsedSeconds >= window ? 0 : window - elapsedSeconds;
  final timeBonus = r.maxTimeBonus * remaining ~/ window;
  final mistakePenalty = r.mistakePenalty * mistakesCount;
  final hintPenalty = r.hintPenalty * hintsUsed;
  final raw = r.basePoints + timeBonus - mistakePenalty - hintPenalty;
  final total = raw < r.floor ? r.floor : raw;

  return ScoreBreakdown(
    difficulty: difficulty,
    elapsedSeconds: elapsedSeconds,
    mistakes: mistakesCount,
    hints: hintsUsed,
    basePoints: r.basePoints,
    parSeconds: r.parSeconds,
    timeBonus: timeBonus,
    mistakePenalty: mistakePenalty,
    hintPenalty: hintPenalty,
    floorApplied: raw < r.floor,
    total: total,
  );
}

/// Orders two friends' results: higher score first, then faster time.
/// Returns negative if [a] ranks above [b].
int compareResults(ScoreBreakdown a, ScoreBreakdown b) {
  final byScore = b.total.compareTo(a.total);
  return byScore != 0 ? byScore : a.elapsedSeconds.compareTo(b.elapsedSeconds);
}
