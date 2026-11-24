import 'package:material_ui/material_ui.dart';

/// Deliberately compact desktop design system. No image assets are required to
/// make the retail catalog usable, and color never carries meaning alone.
abstract final class PosPalette {
  static const accent = Color(0xFFC8EF5B);
  static const ink = Color(0xFF202A24);
  static const background = Color(0xFFF5F6F2);
  static const divider = Color(0xFFE4E8E1);
  static const secondary = Color(0xFF68746B);

  static ThemeData dark() {
    const canvas = Color(0xFF101713);
    const panel = Color(0xFF1B2420);
    const field = Color(0xFF25302A);
    const text = Color(0xFFF0F4EC);
    const muted = Color(0xFFB8C8BA);
    const line = Color(0xFF39483E);
    final colors = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
      primary: accent,
      onPrimary: ink,
      surface: panel,
      onSurface: text,
      surfaceContainerLow: canvas,
      surfaceContainerHigh: field,
      onSurfaceVariant: muted,
      outlineVariant: line,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colors,
      scaffoldBackgroundColor: canvas,
      fontFamily: 'Segoe UI',
      dividerColor: line,
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: ink,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: const BorderSide(color: line),
          minimumSize: const Size(48, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: field,
        selectedColor: accent,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: const TextStyle(color: text, fontWeight: FontWeight.w600),
        secondaryLabelStyle: const TextStyle(
          color: ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static ThemeData light() {
    final colors = ColorScheme.fromSeed(
      seedColor: ink,
      brightness: Brightness.light,
      primary: ink,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: background,
      fontFamily: 'Segoe UI',
      visualDensity: VisualDensity.standard,
      dividerColor: divider,
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ink, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: divider),
          minimumSize: const Size(48, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: accent,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// Intentional dark mode: low-glare surfaces and a restrained lime accent.
// Surfaces use theme colors rather than applying a global inversion filter.
