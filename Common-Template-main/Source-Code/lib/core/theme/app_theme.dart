import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const ink = Color(0xFF20352B);
  static const muted = Color(0xFF718078);
  static const green = Color(0xFF24513B);
  static const greenDark = Color(0xFF193D2D);
  static const greenSoft = Color(0xFFE7EFE5);
  static const lime = Color(0xFFDCE8B3);
  static const paper = Color(0xFFFCFDFB);
  static const line = Color(0xFFE6E9DF);
  static const danger = Color(0xFFA33B32);

  static final light = ThemeData(
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.light,
        ).copyWith(
          primary: green,
          onPrimary: const Color(0xFFFFFFFF),
          primaryContainer: greenSoft,
          onPrimaryContainer: ink,
          secondary: const Color(0xFF64804F),
          secondaryContainer: const Color(0xFFF1F4EC),
          surface: const Color(0xFFFFFFFF),
          onSurface: ink,
          onSurfaceVariant: muted,
          outline: line,
          error: danger,
        ),
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: paper,
    dividerColor: line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFFBFCF9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      labelStyle: const TextStyle(color: muted),
      hintStyle: const TextStyle(color: Color(0xFFAEB8AC)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E6DC)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E6DC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6B906B), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: danger, width: 1.5),
      ),
    ),
  );
}
