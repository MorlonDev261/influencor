import 'package:flutter/material.dart';

/// Meaning of a colour, so a screen never picks one by hand.
enum Tone { accent, success, warning, danger, muted }

/// Colours of the reseller space: same values as the website
/// (`influencor-theme.css` in poma-original).
class SpaceColors extends ThemeExtension<SpaceColors> {
  const SpaceColors({
    required this.primary,
    required this.onPrimary,
    required this.background,
    required this.surface,
    required this.soft,
    required this.border,
    required this.text,
    required this.muted,
    required this.success,
    required this.warning,
    required this.danger,
    required this.chart1,
    required this.chart2,
    required this.levels,
  });

  static const light = SpaceColors(
    primary: Color(0xFF204DA1),
    onPrimary: Color(0xFFFFFFFF),
    background: Color(0xFFF3F7FF),
    surface: Color(0xFFFFFFFF),
    soft: Color(0xFFE6EFFF),
    border: Color(0xFFD3E0F7),
    text: Color(0xFF0F1B33),
    muted: Color(0xFF5B6B85),
    success: Color(0xFF15803D),
    warning: Color(0xFF975A00),
    danger: Color(0xFFDC2626),
    chart1: Color(0xFF204DA1),
    chart2: Color(0xFFD9660A),
    levels: {
      'BRONZE': Color(0xFFA0592A),
      'SILVER': Color(0xFF64748B),
      'GOLD': Color(0xFFA87400),
      'VIP': Color(0xFF7C3AED),
    },
  );

  static const dark = SpaceColors(
    primary: Color(0xFF7FB0FF),
    onPrimary: Color(0xFF071426),
    background: Color(0xFF071426),
    surface: Color(0xFF101D30),
    soft: Color(0xFF1A2A42),
    border: Color(0xFF22334B),
    text: Color(0xFFF8FAFC),
    muted: Color(0xFF9AA9BE),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    chart1: Color(0xFF5B93F0),
    chart2: Color(0xFFE0701A),
    levels: {
      'BRONZE': Color(0xFFD99062),
      'SILVER': Color(0xFFCBD5E1),
      'GOLD': Color(0xFFFBBF24),
      'VIP': Color(0xFFC4A5FF),
    },
  );

  static SpaceColors of(BuildContext context) =>
      Theme.of(context).extension<SpaceColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  final Color primary;
  final Color onPrimary;
  final Color background;
  final Color surface;
  final Color soft;
  final Color border;
  final Color text;
  final Color muted;
  final Color success;
  final Color warning;
  final Color danger;
  final Color chart1;
  final Color chart2;
  final Map<String, Color> levels;

  /// Dark blue band of the balance, the same in both themes: always white text.
  static const hero = LinearGradient(
    colors: [Color(0xFF173A7D), Color(0xFF2A62C9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  Color tone(Tone tone) => switch (tone) {
        Tone.accent => primary,
        Tone.success => success,
        Tone.warning => warning,
        Tone.danger => danger,
        Tone.muted => muted,
      };

  Color level(String level) => levels[level] ?? muted;

  @override
  SpaceColors copyWith() => this;

  /// Light and dark are switched, never blended.
  @override
  SpaceColors lerp(SpaceColors? other, double t) =>
      t < 0.5 ? this : other ?? this;
}

/// The app theme, repainted with the colours of the reseller space.
ThemeData spaceTheme(ThemeData base) {
  final dark = base.brightness == Brightness.dark;
  final c = dark ? SpaceColors.dark : SpaceColors.light;
  final scheme = base.colorScheme.copyWith(
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.soft,
    onPrimaryContainer: c.primary,
    secondary: c.primary,
    onSecondary: c.onPrimary,
    secondaryContainer: c.soft,
    onSecondaryContainer: c.primary,
    surface: c.surface,
    onSurface: c.text,
    onSurfaceVariant: c.muted,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surface,
    surfaceContainerHighest: c.soft,
    outline: c.border,
    outlineVariant: c.border,
    error: c.danger,
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  final buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const buttonSize = Size(48, 48);
  const buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
    dividerTheme: DividerThemeData(color: c.border, space: 1, thickness: 1),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: c.surface,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: c.border)),
    ),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      backgroundColor: c.surface,
      indicatorColor: c.soft,
      surfaceTintColor: Colors.transparent,
    ),
    navigationRailTheme: base.navigationRailTheme.copyWith(
      backgroundColor: c.surface,
      indicatorColor: c.soft,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: c.surface,
      selectedColor: c.primary,
      side: BorderSide(color: c.border),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      hintStyle: TextStyle(color: c.muted),
      helperStyle: TextStyle(color: c.muted),
      helperMaxLines: 5,
      errorMaxLines: 5,
      border: border(c.border),
      enabledBorder: border(c.border),
      focusedBorder: border(c.primary, 2),
      errorBorder: border(c.danger),
      focusedErrorBorder: border(c.danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        foregroundColor: c.primary,
        side: BorderSide(color: c.border),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: buttonSize,
        foregroundColor: c.primary,
        textStyle: buttonText,
      ),
    ),
    extensions: [c],
  );
}
