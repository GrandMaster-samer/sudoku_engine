/// Difficulty tiers. A puzzle's tier is the tier of the hardest technique
/// a human needs to solve it (see [Technique]), and clue count must also
/// fall inside the tier's band (see `generator.dart`).
///
/// * Easy   – singles only.
/// * Medium – + pointing / box-line reduction, naked & hidden pairs.
/// * Hard   – + naked & hidden triples, X-Wing, Swordfish, XY-Wing.
/// * Expert – unique, but needs something beyond the Hard set.
enum Difficulty {
  easy('E', 'Easy'),
  medium('M', 'Medium'),
  hard('H', 'Hard'),
  expert('X', 'Expert');

  const Difficulty(this.code, this.label);

  /// One-letter code used in challenge codes.
  final String code;
  final String label;

  static Difficulty fromCode(String code) {
    final c = code.toUpperCase();
    for (final d in values) {
      if (d.code == c) return d;
    }
    throw FormatException('Unknown difficulty code "$code"');
  }
}

/// Solving techniques in the order the logic solver tries them
/// (simplest first). Each belongs to one difficulty tier.
enum Technique {
  hiddenSingle(Difficulty.easy, 'Hidden Single'),
  nakedSingle(Difficulty.easy, 'Naked Single'),
  pointing(Difficulty.medium, 'Pointing Pair/Triple'),
  claiming(Difficulty.medium, 'Box/Line Reduction'),
  nakedPair(Difficulty.medium, 'Naked Pair'),
  hiddenPair(Difficulty.medium, 'Hidden Pair'),
  nakedTriple(Difficulty.hard, 'Naked Triple'),
  hiddenTriple(Difficulty.hard, 'Hidden Triple'),
  xWing(Difficulty.hard, 'X-Wing'),
  swordfish(Difficulty.hard, 'Swordfish'),
  xyWing(Difficulty.hard, 'XY-Wing');

  // Expert has no entry on purpose: a puzzle is Expert when it is
  // uniquely solvable but needs techniques beyond this list (chains,
  // coloring, ...). Measured on minimal puzzles: ~35% are Expert, ~7% Hard.

  const Technique(this.tier, this.label);
  final Difficulty tier;
  final String label;
}
