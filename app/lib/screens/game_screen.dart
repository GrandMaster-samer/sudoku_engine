import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku_engine/sudoku_engine.dart';

import '../game/game_controller.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/sudoku_board.dart';
import 'result_dialog.dart';

String formatTime(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.puzzle});
  final Puzzle puzzle;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final GameController game = GameController(widget.puzzle)
    ..addListener(_onChange);
  late final Timer _ticker;
  final _focus = FocusNode();
  bool _resultShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Only repaints the clock; the controller owns the real time.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !game.isComplete && !game.isPaused) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.cancel();
    _focus.dispose();
    game.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      game.resume();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      game.pause();
    }
  }

  void _onChange() {
    setState(() {});
    if (game.isComplete && !_resultShown) {
      _resultShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showResultDialog(context, game);
      });
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final k = e.logicalKey;
    final ch = e.character;
    if (ch != null && RegExp(r'^[1-9]$').hasMatch(ch)) {
      game.input(int.parse(ch));
    } else if (k == LogicalKeyboardKey.backspace ||
        k == LogicalKeyboardKey.delete ||
        ch == '0') {
      game.erase();
    } else if (k == LogicalKeyboardKey.arrowUp) {
      game.moveSelection(-1, 0);
    } else if (k == LogicalKeyboardKey.arrowDown) {
      game.moveSelection(1, 0);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      game.moveSelection(0, -1);
    } else if (k == LogicalKeyboardKey.arrowRight) {
      game.moveSelection(0, 1);
    } else if (ch == 'n' || ch == 'N') {
      game.toggleNotesMode();
    } else if (ch == 'h' || ch == 'H') {
      game.requestHint();
    } else if (k == LogicalKeyboardKey.keyZ &&
        HardwareKeyboard.instance.isControlPressed) {
      game.undo();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.puzzle.code;
    return Scaffold(
      body: SafeArea(
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Tokens.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopBar(game: game, code: code),
                    const SizedBox(height: Tokens.md),
                    SudokuBoard(game: game),
                    const SizedBox(height: Tokens.sm),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 150),
                      child: game.activeHint == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(bottom: Tokens.sm),
                              child: HintBanner(game: game),
                            ),
                    ),
                    ActionRow(game: game),
                    const SizedBox(height: Tokens.sm),
                    NumberPad(game: game),
                    if (game.isComplete) ...[
                      const SizedBox(height: Tokens.md),
                      FilledButton(
                        onPressed: () => showResultDialog(context, game),
                        child: const Text('See score'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.game, required this.code});
  final GameController game;
  final ChallengeCode code;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 13, color: Tokens.steel);
    return Row(
      children: [
        IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back, color: Tokens.charcoal),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: Tokens.xxs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                code.difficulty.label,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              GestureDetector(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: code.toString()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Copied $code. Send it to a friend.'),
                      ),
                    );
                  }
                },
                child: Semantics(
                  label: 'Copy challenge code $code',
                  button: true,
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          '$code',
                          style: small,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Tokens.xxs),
                      const Icon(
                        Icons.content_copy,
                        size: 13,
                        color: Tokens.steel,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Semantics(
              label: 'Time ${formatTime(game.elapsedSeconds)}',
              excludeSemantics: true,
              child: Text(
                formatTime(game.elapsedSeconds),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Tokens.ink,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text(
              'Mistakes ${game.mistakes}  ·  Hints ${game.hintsUsed}',
              style: small,
            ),
          ],
        ),
      ],
    );
  }
}
