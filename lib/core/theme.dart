import 'package:flutter/material.dart';

/// Brand tokens extracted from the approved blue reference screens.
class Brand {
  static const blue600 = Color(0xFF0F5BE0); // primary accent (reference CTA)
  static const blue700 = Color(0xFF0B4BC0);
  static const blue800 = Color(0xFF1E4B9C);
  static const sky400 = Color(0xFF3B9AF5);
  static const sky300 = Color(0xFF7DBDF5);
  static const sky200 = Color(0xFFBFDAF5);
  static const blue100 = Color(0xFFDCE9FB);
  static const blue50 = Color(0xFFEEF4FD);
  static const mist = Color(0xFFF4F8FC);
  static const navy = Color(0xFF0A1633);
  static const ok = Color(0xFF10A36B);
  static const warn = Color(0xFFD98A0B);
  static const bad = Color(0xFFE0464B);

  static const heroGradient = LinearGradient(
    begin: Alignment(-0.6, -1),
    end: Alignment(0.7, 1.2),
    colors: [Color(0xFF0B4FD6), Color(0xFF1F74EC), Color(0xFF5AAEF5), Color(0xFFA9CFF5)],
    stops: [0, .38, .8, 1],
  );
  static const deepGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A4ACB), Color(0xFF1767E4), Color(0xFF3D93EF)],
  );
}

/// Semantic palette resolved for light / dark.
class Pal {
  final Color bg, surface, surface2, surface3, ink, ink2, ink3, line, line2, accent, accentBg, accentInk, btn, btnInk, okBg, warnBg, badBg;
  final bool dark;
  const Pal({
    required this.bg, required this.surface, required this.surface2, required this.surface3,
    required this.ink, required this.ink2, required this.ink3, required this.line, required this.line2,
    required this.accent, required this.accentBg, required this.accentInk, required this.btn, required this.btnInk,
    required this.okBg, required this.warnBg, required this.badBg, required this.dark,
  });

  static const light = Pal(
    bg: Brand.mist, surface: Colors.white, surface2: Color(0xFFF6F9FD), surface3: Color(0xFFEEF3FA),
    ink: Brand.navy, ink2: Color(0xFF4A5878), ink3: Color(0xFF8A96AF), line: Color(0xFFE3EAF4), line2: Color(0xFFEEF2F8),
    accent: Brand.blue600, accentBg: Brand.blue50, accentInk: Brand.blue700, btn: Brand.navy, btnInk: Colors.white,
    okBg: Color(0xFFE6F6EF), warnBg: Color(0xFFFDF3E1), badBg: Color(0xFFFDECEC), dark: false,
  );
  static const darkP = Pal(
    bg: Color(0xFF070D1C), surface: Color(0xFF0E1729), surface2: Color(0xFF121D33), surface3: Color(0xFF18253F),
    ink: Color(0xFFEAF0FB), ink2: Color(0xFFA6B2CC), ink3: Color(0xFF6C7A97), line: Color(0xFF1E2A44), line2: Color(0xFF17223A),
    accent: Color(0xFF4C91F7), accentBg: Color(0xFF13254A), accentInk: Color(0xFF8DB8FA), btn: Color(0xFFEAF0FB), btnInk: Brand.navy,
    okBg: Color(0xFF0E2E24), warnBg: Color(0xFF33260C), badBg: Color(0xFF3A1518), dark: true,
  );

  static Pal of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? darkP : light;

  List<BoxShadow> get sh1 => dark
      ? const [BoxShadow(color: Color(0x80000000), blurRadius: 24, offset: Offset(0, 8), spreadRadius: -12)]
      : const [
          BoxShadow(color: Color(0x0A0A1633), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x1A0A1633), blurRadius: 20, offset: Offset(0, 6), spreadRadius: -10),
        ];
  List<BoxShadow> get sh2 => dark
      ? const [BoxShadow(color: Color(0xB3000000), blurRadius: 40, offset: Offset(0, 18), spreadRadius: -18)]
      : const [BoxShadow(color: Color(0x380F3C96), blurRadius: 40, offset: Offset(0, 18), spreadRadius: -18)];
}

ThemeData buildTheme(Brightness b, String lang) {
  final p = b == Brightness.dark ? Pal.darkP : Pal.light;
  final family = lang == 'ar' ? 'Plex' : 'Inter';
  final base = ThemeData(
    useMaterial3: true,
    brightness: b,
    fontFamily: family,
    fontFamilyFallback: const ['Plex', 'Inter'],
    scaffoldBackgroundColor: p.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: Brand.blue600, brightness: b).copyWith(
      primary: p.accent, surface: p.surface, onSurface: p.ink, error: Brand.bad,
    ),
    splashFactory: InkSparkle.splashFactory,
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.accent, selectionHandleColor: p.accent),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink, fontFamily: family),
  );
}
