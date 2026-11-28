import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku_app/main.dart';
import 'package:sudoku_app/screens/game_screen.dart';
import 'package:sudoku_engine/sudoku_engine.dart';

void main() {
  testWidgets('home shows difficulties and validates challenge codes', (
    tester,
  ) async {
    await tester.pumpWidget(const SudokuApp());
    for (final d in Difficulty.values) {
      expect(find.text(d.label), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), 'nonsense');
    await tester.tap(find.text('Play this board'));
    await tester.pump();
    expect(find.text('Codes look like v1-M-123456'), findsOneWidget);
  });

  testWidgets(
    'game screen: tap a cell, enter the right digit, keyboard works',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final puzzle = SudokuGenerator.generate(20261128, Difficulty.easy);
      await tester.pumpWidget(MaterialApp(home: GameScreen(puzzle: puzzle)));

      expect(
        find.bySemanticsLabel('Copy challenge code v1-E-20261128'),
        findsOneWidget,
      );
      final empty = puzzle.givens.indexOf(0);
      final r = empty ~/ 9 + 1, c = empty % 9 + 1;
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Row $r, column $c, empty')),
      );
      await tester.pump();
      await tester.tap(
        find.bySemanticsLabel('Enter ${puzzle.solution[empty]}'),
      );
      await tester.pump();
      expect(
        find.bySemanticsLabel(
          RegExp('^Row $r, column $c, ${puzzle.solution[empty]}\$'),
        ),
        findsOneWidget,
      );
      expect(find.text('Mistakes 0  ·  Hints 0'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(find.text('Mistakes 0  ·  Hints 1'), findsOneWidget);
      expect(find.text('Show answer'), findsOneWidget);

      // Leave no timers running.
      await tester.pumpWidget(const SizedBox());
    },
  );
}
