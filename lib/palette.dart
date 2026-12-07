import 'package:flutter/material.dart';

/// 순환 보드 색. 밝은 테마는 낮의 판, 어두운 테마는 같은 판의 밤.
class Palette {
  const Palette({
    required this.bg,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.tiles,
    required this.empty,
  });

  final Color bg, surface, ink, muted, accent, onAccent, empty;
  final List<Color> tiles;

  static const light = Palette(
    bg: Color(0xFFF1F4EE),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF29382B),
    muted: Color(0xFF4A5A4C),
    accent: Color(0xFF47783D),
    onAccent: Color(0xFFFFFFFF),
    tiles: [Color(0xFFDBE8CB), Color(0xFFEDE3AC), Color(0xFFD2E4DE)],
    empty: Color(0xFFE4E9E0),
  );

  static const dark = Palette(
    bg: Color(0xFF1C231C),
    surface: Color(0xFF283128),
    ink: Color(0xFFEEF3E8),
    muted: Color(0xFFB5C2B0),
    accent: Color(0xFFB0D778),
    onAccent: Color(0xFF1C2A12),
    tiles: [Color(0xFF3D4B31), Color(0xFF514B2E), Color(0xFF304B42)],
    empty: Color(0xFF262E25),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  Color tile(int i) => tiles[i % tiles.length];

  ThemeData theme(Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: accent,
      onPrimary: onAccent,
      secondary: accent,
      onSecondary: onAccent,
      error: b == Brightness.light ? const Color(0xFFB3261E) : const Color(0xFFF2B8B5),
      onError: b == Brightness.light ? Colors.white : const Color(0xFF601410),
      surface: bg,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: surface,
      outline: muted,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, scaffoldBackgroundColor: bg);
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink, letterSpacing: -0.4),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          minimumSize: const Size(48, 48),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
