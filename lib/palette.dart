import 'package:flutter/material.dart';

/// 앱 전체에 쓰는 글꼴. 굵기 축이 있는 가변 글꼴 하나라 FontWeight만 바꾸면 된다.
const font = 'NotoSansKR';

/// 핀 돌림판 색. 밝은 테마는 낮의 나무판, 어두운 테마는 같은 판의 밤.
class Palette {
  const Palette({
    required this.bg,
    required this.card,
    required this.ink,
    required this.muted,
    required this.btn,
    required this.onBtn,
    required this.rimHi,
    required this.rimMid,
    required this.rimLo,
    required this.hub,
    required this.hubHi,
    required this.hubLo,
    required this.pin,
    required this.flap,
    required this.flapLine,
    required this.wood,
    required this.woodLo,
    required this.sep,
    required this.slots,
    required this.slotInk,
  });

  final Color bg, card, ink, muted, btn, onBtn;
  final Color rimHi, rimMid, rimLo, hub, hubHi, hubLo, pin, flap, flapLine, wood, woodLo, sep;

  /// 후보 색 12개와 그 위에 쓰는 글자색. i번째 후보가 i번째 색을 쓴다.
  final List<Color> slots, slotInk;

  static const light = Palette(
    bg: Color(0xFFF5F0E6),
    card: Color(0xFFFFFDF8),
    ink: Color(0xFF2A1D14),
    muted: Color(0xFF6B5B4E),
    btn: Color(0xFFC8372D),
    onBtn: Color(0xFFFFF8EA),
    rimHi: Color(0xFFE6C877),
    rimMid: Color(0xFFB8892E),
    rimLo: Color(0xFF8A6420),
    hub: Color(0xFF3A2A1E),
    hubHi: Color(0xFF4E3A29),
    hubLo: Color(0xFF221810),
    pin: Color(0xFFF4F4F0),
    flap: Color(0xFFEFE2C6),
    flapLine: Color(0xFF3A2A1E),
    wood: Color(0xFFE8D6B4),
    woodLo: Color(0xFFD2B88E),
    sep: Color(0x802A1D14),
    slots: [
      Color(0xFFC8372D), Color(0xFFF3E3B5), Color(0xFF1F6F64), Color(0xFFF2B632),
      Color(0xFF2F4A7A), Color(0xFFF4C7B8), Color(0xFF5B3A7A), Color(0xFFBFD8A5),
      // 9~12번째: 하늘·캐러멜·주황·숲초록. 마지막 후보가 첫 칸(빨강) 옆에 와도 구분되는 순서.
      Color(0xFF9CCBD6), Color(0xFF8C5A2E), Color(0xFFE8A15A), Color(0xFF3E6B3A),
    ],
    slotInk: [
      Color(0xFFFFF8EA), Color(0xFF2A1D14), Color(0xFFFFF8EA), Color(0xFF2A1D14),
      Color(0xFFFFF8EA), Color(0xFF2A1D14), Color(0xFFFFF8EA), Color(0xFF2A1D14),
      Color(0xFF2A1D14), Color(0xFFFFF8EA), Color(0xFF2A1D14), Color(0xFFFFF8EA),
    ],
  );

  static const dark = Palette(
    bg: Color(0xFF17120E),
    card: Color(0xFF241C16),
    ink: Color(0xFFF2E9DC),
    muted: Color(0xFFB5A797),
    btn: Color(0xFFE0CFA0),
    onBtn: Color(0xFF21170F),
    rimHi: Color(0xFFC9AD63),
    rimMid: Color(0xFF9A7226),
    rimLo: Color(0xFF6E4F19),
    hub: Color(0xFF2A1E15),
    hubHi: Color(0xFF3B2B1E),
    hubLo: Color(0xFF140E0A),
    pin: Color(0xFFDAD8D0),
    flap: Color(0xFFD8C9A8),
    flapLine: Color(0xFF120D09),
    wood: Color(0xFF4A3828),
    woodLo: Color(0xFF36281C),
    sep: Color(0x8C000000),
    slots: [
      Color(0xFFA93226), Color(0xFFE0CFA0), Color(0xFF1B5E55), Color(0xFFD9A02B),
      Color(0xFF2A416B), Color(0xFFDDAE9F), Color(0xFF4F3369), Color(0xFFA6BF8E),
      Color(0xFF86B2BD), Color(0xFF7A4E28), Color(0xFFCC8A4C), Color(0xFF345C31),
    ],
    slotInk: [
      Color(0xFFFFF4E0), Color(0xFF21170F), Color(0xFFFFF4E0), Color(0xFF21170F),
      Color(0xFFFFF4E0), Color(0xFF21170F), Color(0xFFFFF4E0), Color(0xFF21170F),
      Color(0xFF21170F), Color(0xFFFFF4E0), Color(0xFF21170F), Color(0xFFFFF4E0),
    ],
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  ThemeData theme(Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: btn,
      onPrimary: onBtn,
      secondary: btn,
      onSecondary: onBtn,
      error: b == Brightness.light ? const Color(0xFFB3261E) : const Color(0xFFF2B8B5),
      onError: b == Brightness.light ? Colors.white : const Color(0xFF601410),
      surface: bg,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: card,
      surfaceContainerHighest: card,
      outline: muted,
    );
    final base = ThemeData(
        colorScheme: scheme, useMaterial3: true, fontFamily: font, scaffoldBackgroundColor: bg);
    // 테마에 직접 넣는 글자 모양은 주변 글꼴을 물려받지 않으니 글꼴을 함께 적는다.
    const label = TextStyle(fontFamily: font, fontSize: 17, fontWeight: FontWeight.w700);
    final round16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actionsIconTheme: IconThemeData(color: muted),
        titleTextStyle: TextStyle(
            fontFamily: font, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: ink),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: label.copyWith(fontSize: 16),
          minimumSize: const Size(48, 48),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: round16,
          textStyle: label,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: btn,
        foregroundColor: onBtn,
        shape: round16,
        extendedTextStyle: label,
        extendedPadding: const EdgeInsetsDirectional.only(start: 16, end: 22),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
