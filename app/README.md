# sudoku_app

Flutter Sudoku game built on the `sudoku_engine` package one folder up.
Styling follows [DESIGN.md](DESIGN.md) (Notion style, from awesome-design-md).

**Play online:** https://grandmaster-samer.github.io/sudoku_engine/
On a phone, use the browser's "Add to Home Screen" to get an app icon.

## Run it

```
cd app
flutter pub get
flutter run -d chrome      # web
flutter run -d windows     # desktop (needs Visual Studio "Desktop development with C++")
flutter run                # a connected Android/iOS device or emulator
```

## How to play

- Tap a cell, then a number. Wrong digits turn red and count as a mistake.
- **Notes** switches the number pad to pencil marks. Placing a digit removes it from notes in the same row, column and box.
- **Hint**: the first tap says where to look ("Look for a Hidden Single in box 6"). Then **Show answer** fills the cell and explains why. Each hint counts once toward your score.
- **Friend challenge**: tap the code under the difficulty (e.g. `v1-M-123456`) to copy it, or copy the challenge from the score screen. A friend pastes it under **Join a friend** and gets the exact same board.

Keyboard (desktop/web): `1-9` enter, `Backspace`/`0` erase, arrows move, `N` notes, `H` hint, `Ctrl+Z` undo.

## Tests

```
flutter test
```

`test/game_controller_test.dart` covers the game rules (mistakes, notes, undo, hints, scoring), with no UI.
`test/widget_test.dart` covers the home screen and the board.
