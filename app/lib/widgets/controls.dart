import 'package:material_ui/material_ui.dart';
import 'package:sudoku_engine/sudoku_engine.dart' show HintKind;

import '../game/game_controller.dart';
import '../theme.dart';

/// Undo / Erase / Notes / Hint row.
class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ActionButton(
          icon: Icons.undo,
          label: 'Undo',
          onTap: game.canUndo ? game.undo : null,
        ),
        _ActionButton(
          icon: Icons.backspace_outlined,
          label: 'Erase',
          onTap: game.isComplete ? null : game.erase,
        ),
        _ActionButton(
          icon: Icons.edit_outlined,
          label: game.notesMode ? 'Notes on' : 'Notes',
          active: game.notesMode,
          onTap: game.isComplete ? null : game.toggleNotesMode,
        ),
        _ActionButton(
          icon: Icons.lightbulb_outline,
          label: 'Hint',
          onTap: game.isComplete ? null : game.requestHint,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null
        ? Tokens.muted
        : (active ? Tokens.onDark : Tokens.charcoal);
    return Semantics(
      button: true,
      toggled: label.startsWith('Notes') ? active : null,
      child: Material(
        color: active ? Tokens.inkDeep : Colors.transparent,
        borderRadius: BorderRadius.circular(Tokens.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(Tokens.radiusMd),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Tokens.sm,
              vertical: Tokens.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: Tokens.xxs),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 1–9 pad. A digit greys out once all nine are placed correctly.
class NumberPad extends StatelessWidget {
  const NumberPad({super.key, required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var d = 1; d <= 9; d++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _DigitKey(digit: d, game: game),
            ),
          ),
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({required this.digit, required this.game});
  final int digit;
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final done = game.placedCount(digit) >= 9;
    final enabled = !done && !game.isComplete;
    return Semantics(
      button: true,
      label: game.notesMode ? 'Note $digit' : 'Enter $digit',
      excludeSemantics: true,
      child: Material(
        color: Tokens.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Tokens.radiusMd),
          side: const BorderSide(color: Tokens.hairline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Tokens.radiusMd),
          onTap: enabled ? () => game.input(digit) : null,
          child: SizedBox(
            height: 56,
            child: Center(
              child: Text(
                '$digit',
                style: TextStyle(
                  fontSize: game.notesMode ? 18 : 24,
                  fontWeight: FontWeight.w500,
                  color: enabled
                      ? (game.notesMode ? Tokens.steel : Tokens.primary)
                      : Tokens.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yellow hint card: nudge first, answer on second tap.
class HintBanner extends StatelessWidget {
  const HintBanner({super.key, required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final hint = game.activeHint;
    if (hint == null) return const SizedBox.shrink();
    final text = game.hintRevealed ? hint.explanation : hint.nudge;
    final String? revealLabel = game.hintRevealed || hint.cell == null
        ? null
        : (hint.kind == HintKind.fixMistake ? 'Clear it' : 'Show answer');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        Tokens.md,
        Tokens.sm,
        Tokens.xs,
        Tokens.sm,
      ),
      decoration: BoxDecoration(
        color: Tokens.tintYellow,
        borderRadius: BorderRadius.circular(Tokens.radiusLg),
        border: Border.all(color: Tokens.tintYellowBold),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline, size: 20, color: Tokens.charcoal),
          const SizedBox(width: Tokens.sm),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Tokens.charcoal,
              ),
            ),
          ),
          if (revealLabel != null)
            TextButton(onPressed: game.revealHint, child: Text(revealLabel)),
          IconButton(
            tooltip: 'Dismiss hint',
            icon: const Icon(Icons.close, size: 18, color: Tokens.steel),
            onPressed: game.dismissHint,
          ),
        ],
      ),
    );
  }
}
