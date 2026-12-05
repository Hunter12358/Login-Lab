import 'package:flutter/material.dart';

abstract final class LabColors {
  static const bg = Color(0xFF0B0D0C);
  static const panel = Color(0xFF111513);
  static const panel2 = Color(0xFF171C19);
  static const line = Color(0xFF232A26);
  static const lineStrong = Color(0xFF34403A);
  static const text = Color(0xFFE6EBE6);
  static const muted = Color(0xFF8A968D);
  static const dim = Color(0xFF5E6962);
  static const green = Color(0xFFA7C96D);
  static const red = Color(0xFFE0786E);
  static const amber = Color(0xFFDDB06A);
}

abstract final class LabText {
  static const sans = 'Inter';
  static const mono = 'JetBrainsMono';
  static const sansFallback = ['Segoe UI', 'Roboto', 'Arial'];
  static const monoFallback = [
    'Cascadia Mono',
    'Consolas',
    'Menlo',
    'monospace',
  ];

  /// Monospace style with tabular figures, for logs, ids and numbers.
  static TextStyle code({
    double size = 12,
    Color color = LabColors.text,
    FontWeight weight = FontWeight.w400,
    double? letterSpacing,
    double? height,
  }) => TextStyle(
    fontFamily: mono,
    fontFamilyFallback: monoFallback,
    fontSize: size,
    height: height,
    color: color,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Small uppercase label style used for section headings.
  static TextStyle label({Color color = LabColors.muted, double size = 10.5}) =>
      code(
        size: size,
        color: color,
        weight: FontWeight.w500,
        letterSpacing: 1.2,
      );
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final radius = BorderRadius.circular(6);
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: color),
  );

  return base.copyWith(
    scaffoldBackgroundColor: LabColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: LabColors.green,
      onPrimary: LabColors.bg,
      secondary: LabColors.amber,
      surface: LabColors.panel,
      onSurface: LabColors.text,
      error: LabColors.red,
      outline: LabColors.line,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: LabText.sans,
      fontFamilyFallback: LabText.sansFallback,
      bodyColor: LabColors.text,
      displayColor: LabColors.text,
    ),
    splashFactory: InkRipple.splashFactory,
    splashColor: LabColors.green.withValues(alpha: .07),
    highlightColor: Colors.transparent,
    dividerColor: LabColors.line,
    dividerTheme: const DividerThemeData(
      color: LabColors.line,
      thickness: 1,
      space: 1,
    ),
    cardTheme: const CardThemeData(
      color: LabColors.panel,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: LabColors.green,
      selectionColor: LabColors.green.withValues(alpha: .25),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: LabColors.green,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: LabColors.green,
        foregroundColor: LabColors.bg,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: LabColors.text,
        side: const BorderSide(color: LabColors.lineStrong),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: LabColors.green,
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12.5),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LabColors.bg,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: LabColors.dim, fontSize: 13.5),
      labelStyle: const TextStyle(color: LabColors.muted, fontSize: 13),
      suffixStyle: LabText.code(size: 11, color: LabColors.dim),
      border: border(LabColors.line),
      enabledBorder: border(LabColors.line),
      focusedBorder: border(LabColors.green),
      errorBorder: border(LabColors.red),
      focusedErrorBorder: border(LabColors.red),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? LabColors.bg
            : LabColors.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? LabColors.green
            : LabColors.panel2,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : LabColors.lineStrong,
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: LabColors.panel,
      elevation: 0,
      useIndicator: true,
      indicatorColor: LabColors.green.withValues(alpha: .13),
      indicatorShape: RoundedRectangleBorder(borderRadius: radius),
      selectedIconTheme: const IconThemeData(
        color: LabColors.green,
        size: 20,
      ),
      unselectedIconTheme: const IconThemeData(
        color: LabColors.muted,
        size: 20,
      ),
      selectedLabelTextStyle: const TextStyle(
        color: LabColors.text,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: const TextStyle(
        color: LabColors.muted,
        fontSize: 13,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: LabColors.panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: LabColors.lineStrong),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: LabColors.panel2,
      contentTextStyle: const TextStyle(color: LabColors.text, fontSize: 13),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: LabColors.lineStrong),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      textStyle: const TextStyle(color: LabColors.text, fontSize: 11.5),
      decoration: BoxDecoration(
        color: LabColors.panel2,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: LabColors.lineStrong),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStateProperty.all(LabColors.lineStrong),
    ),
  );
}