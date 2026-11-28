import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_controller.dart';
import '../theme.dart';
import 'game_screen.dart' show formatTime;

Future<void> showResultDialog(BuildContext context, GameController game) {
  final s = game.result!;
  final code = game.puzzle.code;
  final share =
      'I scored ${s.total} on Sudoku $code in ${formatTime(s.elapsedSeconds)}. '
      'Enter the code in the app to play the same board!';

  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(Tokens.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Solved!', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: Tokens.xxs),
              Text(
                '${s.difficulty.label} · $code',
                style: const TextStyle(fontSize: 13, color: Tokens.steel),
              ),
              const SizedBox(height: Tokens.md),
              Text(
                '${s.total}',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  letterSpacing: -0.5,
                ),
              ),
              const Text(
                'points',
                style: TextStyle(fontSize: 14, color: Tokens.slate),
              ),
              const SizedBox(height: Tokens.md),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Tokens.radiusMd),
                  border: Border.all(color: Tokens.hairline),
                ),
                child: Column(
                  children: [
                    _Row('Base (${s.difficulty.label})', '${s.basePoints}'),
                    _Row(
                      'Time ${formatTime(s.elapsedSeconds)} (par ${formatTime(s.parSeconds)})',
                      '+${s.timeBonus}',
                    ),
                    _Row('Mistakes × ${s.mistakes}', '−${s.mistakePenalty}'),
                    _Row('Hints × ${s.hints}', '−${s.hintPenalty}'),
                    _Row(
                      s.floorApplied ? 'Total (minimum score)' : 'Total',
                      '${s.total}',
                      bold: true,
                      last: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Tokens.xl),
              FilledButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: share));
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Challenge copied. Paste it to a friend.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Copy challenge for a friend'),
              ),
              const SizedBox(height: Tokens.xs),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).maybePop();
                },
                child: const Text('New game'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// DESIGN.md `comparison-row`.
class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false, this.last = false});
  final String label;
  final String value;
  final bool bold;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 14,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      color: Tokens.ink,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.md,
        vertical: Tokens.sm,
      ),
      decoration: BoxDecoration(
        color: bold ? Tokens.surface : null,
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFEDE9E4))),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
