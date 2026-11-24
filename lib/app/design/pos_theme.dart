import 'package:material_ui/material_ui.dart';

/// Deliberately compact desktop design system. No image assets are required to
/// make the retail catalog usable, and color never carries meaning alone.
abstract final class PosPalette {
  static const accent = Color(0xFFC8EF5B);
  static const ink = Color(0xFF202A24);
  static const background = Color(0xFFF5F6F2);
  static const divider = Color(0xFFE4E8E1);
  static const secondary = Color(0xFF68746B);

  // Neutral surfaces: the green belongs to the accent, not the canvas.
  static const darkAccent = Color(0xFFA4ED64);
  static const darkCanvas = Color(0xFF0C0D0D);
  static const darkPanel = Color(0xFF161717);
  static const darkDialog = Color(0xFF1B1C1C);
  static const darkField = Color(0xFF242525);
  static const darkLine = Color(0xFF383A3A);
  static const darkInk = Color(0xFF14200B);

  static Color selectionColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkAccent : accent;

  static Color selectionInk(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkInk : ink;

  static ThemeData dark() {
    const canvas = darkCanvas;
    const panel = darkPanel;
    const field = darkField;
    const text = Color(0xFFF2F3F2);
    const muted = Color(0xFFB8BCBA);
    const line = darkLine;
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF777A79),
      brightness: Brightness.dark,
      primary: darkAccent,
      onPrimary: darkInk,
      primaryContainer: const Color(0xFF293A1C),
      onPrimaryContainer: const Color(0xFFCAEEAF),
      surface: panel,
      onSurface: text,
      surfaceDim: canvas,
      surfaceBright: const Color(0xFF303232),
      surfaceContainerLowest: canvas,
      surfaceContainerLow: const Color(0xFF111212),
      surfaceContainer: darkDialog,
      surfaceContainerHigh: field,
      surfaceContainerHighest: const Color(0xFF2C2E2E),
      onSurfaceVariant: muted,
      outline: const Color(0xFF777C79),
      outlineVariant: line,
      surfaceTint: Colors.transparent,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colors,
      scaffoldBackgroundColor: canvas,
      fontFamily: 'Segoe UI',
      dividerColor: line,
      dialogTheme: const DialogThemeData(
        backgroundColor: darkDialog,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: darkLine),
        ),
      ),
      cardTheme: const CardThemeData(
        color: panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          side: BorderSide(color: darkLine),
        ),
      ),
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
          borderSide: const BorderSide(color: darkAccent, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: darkAccent,
          foregroundColor: darkInk,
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
        selectedColor: darkAccent,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: const TextStyle(color: text, fontWeight: FontWeight.w600),
        secondaryLabelStyle: const TextStyle(
          color: darkInk,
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
