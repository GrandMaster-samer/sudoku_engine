import 'package:sudoku_engine/sudoku_engine.dart';
import 'package:test/test.dart';

void main() {
  test('worked example: Medium at par, 1 mistake, no hints', () {
    final s = computeScore(Difficulty.medium, 600, 1, 0);
    expect(s.basePoints, 2000);
    expect(s.timeBonus, 500); // half of max bonus at par
    expect(s.mistakePenalty, 100);
    expect(s.hintPenalty, 0);
    expect(s.total, 2400);
    expect(s.floorApplied, isFalse);
  });

  test('instant perfect solve earns base + full time bonus', () {
    for (final d in Difficulty.values) {
      final r = kScoringRules[d]!;
      expect(computeScore(d, 0, 0, 0).total, r.basePoints + r.basePoints ~/ 2);
    }
  });

  test('no time bonus at or after 2x par', () {
    final par = kScoringRules[Difficulty.hard]!.parSeconds;
    expect(computeScore(Difficulty.hard, 2 * par, 0, 0).timeBonus, 0);
    expect(computeScore(Difficulty.hard, 99999, 0, 0).total, 3500);
  });

  test('floor: finishing always earns 10% of base', () {
    final s = computeScore(Difficulty.expert, 99999, 100, 100);
    expect(s.total, 500);
    expect(s.floorApplied, isTrue);
  });

  test('harder tiers are worth more for the same performance', () {
    final totals = [for (final d in Difficulty.values) computeScore(d, 300, 1, 1).total];
    for (var i = 1; i < totals.length; i++) {
      expect(totals[i], greaterThan(totals[i - 1]));
    }
  });

  test('score never increases with more time, mistakes or hints', () {
    for (final d in Difficulty.values) {
      for (var x = 0; x < 50; x++) {
        expect(computeScore(d, x * 97 + 97, 2, 1).total,
            lessThanOrEqualTo(computeScore(d, x * 97, 2, 1).total));
        expect(computeScore(d, 400, x + 1, 1).total,
            lessThanOrEqualTo(computeScore(d, 400, x, 1).total));
        expect(computeScore(d, 400, 2, x + 1).total,
            lessThanOrEqualTo(computeScore(d, 400, 2, x).total));
      }
    }
  });

  test('a hint costs more than a mistake', () {
    expect(computeScore(Difficulty.medium, 300, 0, 1).total,
        lessThan(computeScore(Difficulty.medium, 300, 1, 0).total));
  });

  test('rejects negative input', () {
    expect(() => computeScore(Difficulty.easy, -1, 0, 0), throwsArgumentError);
    expect(() => computeScore(Difficulty.easy, 0, -1, 0), throwsArgumentError);
    expect(() => computeScore(Difficulty.easy, 0, 0, -1), throwsArgumentError);
  });

  test('breakdown serialises and adds up', () {
    final s = computeScore(Difficulty.hard, 700, 2, 1);
    final j = s.toJson();
    expect(j['total'], s.total);
    expect((j['basePoints'] as int) + (j['timeBonus'] as int) +
        (j['mistakePenalty'] as int) + (j['hintPenalty'] as int), s.total);
    expect(s.toString(), contains('Total'));
  });

  test('friend comparison: higher score wins, then faster time', () {
    final fast = computeScore(Difficulty.easy, 100, 0, 0);
    final slow = computeScore(Difficulty.easy, 200, 0, 0);
    expect(compareResults(fast, slow), lessThan(0));
    final capA = computeScore(Difficulty.easy, 5000, 0, 0);
    final capB = computeScore(Difficulty.easy, 6000, 0, 0);
    expect(capA.total, capB.total);
    expect(compareResults(capA, capB), lessThan(0));
  });
}
