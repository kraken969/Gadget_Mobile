import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'typography.dart';

/// Design tokens for both themes. Access with `context.pal`.
class Palette {
  const Palette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accent2,
    required this.onAccent,
  });

  final Color bg, surface, surface2, border, text, muted, accent, accent2, onAccent;

  static const dark = Palette(
    bg: Color(0xFF080618),
    surface: Color(0xFF0F0C26),
    surface2: Color(0xFF181440),
    border: Color(0xFF251F57),
    text: Color(0xFFF6F4FF),
    muted: Color(0xFF9A93C4),
    accent: Color(0xFF8B5CF6),
    accent2: Color(0xFF6D28D9),
    onAccent: Color(0xFFFFFFFF),
  );

  static const light = Palette(
    bg: Color(0xFFF6F3FF),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEFEAFE),
    border: Color(0xFFE2DAF8),
    text: Color(0xFF140D2E),
    muted: Color(0xFF6B6490),
    accent: Color(0xFF7C3AED),
    accent2: Color(0xFF5B21B6),
    onAccent: Color(0xFFFFFFFF),
  );
}

const Color kOrange = Color(0xFFF97316);
const Color kGreen = Color(0xFF22C55E);
const Color kRed = Color(0xFFEF4444);

/// Badge fills that pass WCAG AA (>= 4.5:1) with white 12px text.
const Color kBadgeGreen = Color(0xFF15803D);
const Color kBadgeOrange = Color(0xFFC2410C);
const Color kBadgeRed = Color(0xFFB91C1C);
const Color kBadgeViolet = Color(0xFF6D28D9);
const Color kOnBadge = Color(0xFFFFFFFF);

/// Brand gradient used for primary buttons, selected nav items and banners.
const LinearGradient kBrandGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFF6D28D9), Color(0xFF8B5CF6)],
);

extension PaletteX on BuildContext {
  Palette get pal =>
      Theme.of(this).brightness == Brightness.dark ? Palette.dark : Palette.light;
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: kFontFamily,
    brightness: b,
    scaffoldBackgroundColor: p.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: b,
      surface: p.surface,
    ).copyWith(primary: p.accent, secondary: p.accent2),
    splashFactory: InkRipple.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
  return base.copyWith(
    textTheme: AppText.textTheme(p.text),
    primaryTextTheme: AppText.textTheme(p.text),
    dividerColor: p.border,
  );
}
