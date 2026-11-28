import 'package:material_ui/material_ui.dart';
import 'package:sudoku_engine/sudoku_engine.dart';

import '../game/game_controller.dart';
import '../theme.dart';

class SudokuBoard extends StatelessWidget {
  const SudokuBoard({super.key, required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final sel = game.selected;
    final selDigit = sel == null ? 0 : game.board[sel];
    final hint = game.hintHighlight;
    final hintTarget = game.hintRevealed ? game.activeHint?.cell : null;

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: Tokens.canvas,
          borderRadius: BorderRadius.circular(Tokens.radiusMd),
          border: Border.all(color: Tokens.charcoal, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        // Measured inside the 2px frame, so 9 cells fit exactly.
        child: LayoutBuilder(
          builder: (context, box) {
            final cellSize = box.maxWidth / 9;
            return Stack(
              children: [
                Column(
                  children: [
                    for (var r = 0; r < 9; r++)
                      Row(
                        children: [
                          for (var c = 0; c < 9; c++)
                            _Cell(
                              cell: r * 9 + c,
                              size: cellSize,
                              game: game,
                              background: _background(
                                r * 9 + c,
                                sel,
                                selDigit,
                                hint,
                                hintTarget,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                IgnorePointer(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _GridPainter(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Color _background(
    int cell,
    int? sel,
    int selDigit,
    Set<int> hint,
    int? hintTarget,
  ) {
    if (cell == hintTarget) return Tokens.tintYellowBold;
    if (cell == sel) return Tokens.tintLavender;
    if (game.isWrong(cell)) return Tokens.tintRose;
    if (hint.contains(cell)) return Tokens.tintYellow;
    if (selDigit != 0 && game.board[cell] == selDigit) {
      return Tokens.tintLavender.withValues(alpha: 0.55);
    }
    if (sel != null && peers[sel].contains(cell)) return Tokens.surface;
    return Tokens.canvas;
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.cell,
    required this.size,
    required this.game,
    required this.background,
  });
  final int cell;
  final double size;
  final GameController game;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final value = game.board[cell];
    final given = game.isGiven(cell);
    final wrong = game.isWrong(cell);
    final label =
        'Row ${cell ~/ 9 + 1}, column ${cell % 9 + 1}, '
        '${value == 0 ? 'empty' : '$value'}${given ? ', given' : ''}${wrong ? ', incorrect' : ''}';

    return Semantics(
      label: label,
      button: !given,
      selected: game.selected == cell,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => game.select(cell),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size,
          height: size,
          color: background,
          alignment: Alignment.center,
          child: value != 0
              ? Text(
                  '$value',
                  style: TextStyle(
                    fontSize: size * 0.52,
                    height: 1,
                    fontWeight: given ? FontWeight.w600 : FontWeight.w500,
                    color: wrong
                        ? Tokens.error
                        : (given ? Tokens.ink : Tokens.primary),
                  ),
                )
              : _Notes(mask: game.notes[cell], size: size),
        ),
      ),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes({required this.mask, required this.size});
  final int mask;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (mask == 0) return const SizedBox.shrink();
    final style = TextStyle(
      fontSize: size * 0.22,
      height: 1,
      color: Tokens.steel,
    );
    return Padding(
      padding: EdgeInsets.all(size * 0.06),
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            Expanded(
              child: Row(
                children: [
                  for (var c = 0; c < 3; c++)
                    Expanded(
                      child: Center(
                        child: Text(
                          mask & (1 << (r * 3 + c)) != 0
                              ? '${r * 3 + c + 1}'
                              : '',
                          style: style,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final thin = Paint()
      ..color = Tokens.hairline
      ..strokeWidth = 1;
    final thick = Paint()
      ..color = Tokens.charcoal
      ..strokeWidth = 2;
    final step = size.width / 9;
    for (var i = 1; i < 9; i++) {
      final p = i % 3 == 0 ? thick : thin;
      canvas.drawLine(Offset(i * step, 0), Offset(i * step, size.height), p);
      canvas.drawLine(Offset(0, i * step), Offset(size.width, i * step), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
