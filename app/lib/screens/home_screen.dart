import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:sudoku_engine/sudoku_engine.dart';

import '../game/game_controller.dart';
import '../theme.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Difficulty _difficulty = Difficulty.easy;
  final _codeField = TextEditingController();
  String? _codeError;
  bool _loading = false;

  @override
  void dispose() {
    _codeField.dispose();
    super.dispose();
  }

  Future<void> _start(ChallengeCode code) async {
    setState(() => _loading = true);
    try {
      final puzzle = await generatePuzzle(code);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => GameScreen(puzzle: puzzle)),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // 0x100000000, not `1 << 32`: shifts are 32-bit on web, so that would be 0.
  void _newGame() =>
      _start(ChallengeCode(Random().nextInt(0x100000000), _difficulty));

  void _join() {
    final code = ChallengeCode.tryParse(_codeField.text);
    if (code == null) {
      setState(() => _codeError = 'Codes look like v1-M-123456');
      return;
    }
    if (code.version != kGeneratorVersion) {
      setState(
        () => _codeError =
            'This code needs a different app version (v${code.version}).',
      );
      return;
    }
    setState(() => _codeError = null);
    _start(code);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Tokens.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Sudoku', style: text.headlineMedium),
                  const SizedBox(height: Tokens.xs),
                  Text(
                    'Play solo, or send a code so a friend gets the exact same board.',
                    style: text.bodyLarge?.copyWith(color: Tokens.slate),
                  ),
                  const SizedBox(height: Tokens.xl),
                  _Card(
                    title: 'New game',
                    children: [
                      Wrap(
                        spacing: Tokens.xs,
                        runSpacing: Tokens.xs,
                        children: [
                          for (final d in Difficulty.values)
                            _PillTab(
                              label: d.label,
                              active: d == _difficulty,
                              onTap: () => setState(() => _difficulty = d),
                            ),
                        ],
                      ),
                      const SizedBox(height: Tokens.md),
                      FilledButton(
                        onPressed: _loading ? null : _newGame,
                        child: _loading
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Tokens.muted,
                                ),
                              )
                            : const Text('Start game'),
                      ),
                    ],
                  ),
                  const SizedBox(height: Tokens.md),
                  _Card(
                    title: 'Join a friend',
                    children: [
                      TextField(
                        controller: _codeField,
                        enabled: !_loading,
                        decoration: InputDecoration(
                          hintText: 'Challenge code, e.g. v1-H-4242',
                          errorText: _codeError,
                        ),
                        textInputAction: TextInputAction.go,
                        onSubmitted: (_) => _join(),
                      ),
                      const SizedBox(height: Tokens.sm),
                      OutlinedButton(
                        onPressed: _loading ? null : _join,
                        child: const Text('Play this board'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Tokens.xl),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Tokens.sm),
          ...children,
        ],
      ),
    );
  }
}

/// DESIGN.md `pill-tab` / `pill-tab-active`.
class _PillTab extends StatelessWidget {
  const _PillTab({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? Tokens.inkDeep : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: active ? Tokens.inkDeep : Tokens.hairline),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.md,
                vertical: Tokens.xs,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: active ? Tokens.onDark : Tokens.steel,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
