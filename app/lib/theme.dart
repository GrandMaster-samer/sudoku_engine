import 'package:material_ui/material_ui.dart';

/// Design tokens from DESIGN.md (Notion style). Only the subset the app uses.
abstract final class Tokens {
  // Brand
  static const primary = Color(0xFF5645D4);
  static const primaryPressed = Color(0xFF4534B3);
  static const onPrimary = Color(0xFFFFFFFF);

  // Surfaces
  static const canvas = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF6F5F4);
  static const surfaceSoft = Color(0xFFFAFAF9);
  static const hairline = Color(0xFFE5E3DF);
  static const hairlineStrong = Color(0xFFC8C4BE);

  // Text
  static const inkDeep = Color(0xFF000000);
  static const ink = Color(0xFF1A1A1A);
  static const charcoal = Color(0xFF37352F);
  static const slate = Color(0xFF5D5B54);
  static const steel = Color(0xFF787671);
  static const muted = Color(0xFFBBB8B1);
  static const onDark = Color(0xFFFFFFFF);

  // Tints
  static const tintLavender = Color(0xFFE6E0F5);
  static const tintRose = Color(0xFFFDE0EC);
  static const tintYellow = Color(0xFFFEF7D6);
  static const tintYellowBold = Color(0xFFF9E79F);
  static const tintMint = Color(0xFFD9F3E1);
  static const purple800 = Color(0xFF391C57);

  // Semantic
  static const success = Color(0xFF1AAE39);
  static const error = Color(0xFFE03131);

  // Shape
  static const radiusSm = 6.0;
  static const radiusMd = 8.0; // buttons, inputs
  static const radiusLg = 12.0; // cards

  // Spacing (4px base)
  static const xxs = 4.0,
      xs = 8.0,
      sm = 12.0,
      md = 16.0,
      lg = 20.0,
      xl = 24.0,
      xxl = 32.0;

  /// Notion Sans is proprietary; DESIGN.md lists these fallbacks.
  static const fontFallback = [
    'Inter',
    'Segoe UI',
    'Roboto',
    'Helvetica',
    'sans-serif',
  ];
}

ThemeData buildTheme() {
  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(Tokens.radiusMd)),
  );
  const buttonText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 18, vertical: 10);

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Tokens.primary,
      primary: Tokens.primary,
      onPrimary: Tokens.onPrimary,
      surface: Tokens.canvas,
      onSurface: Tokens.ink,
      error: Tokens.error,
    ),
    scaffoldBackgroundColor: Tokens.canvas,
  );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(
          bodyColor: Tokens.ink,
          displayColor: Tokens.ink,
          fontFamilyFallback: Tokens.fontFallback,
        )
        .copyWith(
          headlineMedium: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w600,
            height: 1.2,
            letterSpacing: -0.5,
            color: Tokens.ink,
          ),
          titleLarge: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            height: 1.3,
            color: Tokens.ink,
          ),
          titleMedium: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: Tokens.ink,
          ),
          bodyLarge: const TextStyle(
            fontSize: 16,
            height: 1.55,
            color: Tokens.ink,
          ),
          bodyMedium: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Tokens.charcoal,
          ),
          labelSmall: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: Tokens.steel,
          ),
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Tokens.primary,
        foregroundColor: Tokens.onPrimary,
        disabledBackgroundColor: Tokens.hairline,
        disabledForegroundColor: Tokens.muted,
        shape: buttonShape,
        textStyle: buttonText,
        padding: buttonPadding,
        minimumSize: const Size(0, 44),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Tokens.ink,
        side: const BorderSide(color: Tokens.hairlineStrong),
        shape: buttonShape,
        textStyle: buttonText,
        padding: buttonPadding,
        minimumSize: const Size(0, 44),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Tokens.ink,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Tokens.radiusSm)),
        ),
        textStyle: buttonText,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 44),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Tokens.canvas,
      contentPadding: EdgeInsets.symmetric(
        horizontal: Tokens.md,
        vertical: Tokens.sm,
      ),
      hintStyle: TextStyle(color: Tokens.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Tokens.radiusMd)),
        borderSide: BorderSide(color: Tokens.hairlineStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Tokens.radiusMd)),
        borderSide: BorderSide(color: Tokens.hairlineStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Tokens.radiusMd)),
        borderSide: BorderSide(color: Tokens.primary, width: 2),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Tokens.canvas,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Tokens.radiusLg)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Tokens.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Tokens.radiusMd)),
      ),
    ),
  );
}

/// `card-base`: white, 1px hairline border, 12px radius.
BoxDecoration cardDecoration({Color color = Tokens.canvas}) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(Tokens.radiusLg),
  border: Border.all(color: Tokens.hairline),
);
