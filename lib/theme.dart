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
    required this.success,
    required this.warning,
    required this.danger,
    required this.rating,
    this.onBadge = const Color(0xFFFFFFFF),
  });

  final Color bg, surface, surface2, border, text, muted, accent, accent2, onAccent;

  /// Semantic colours. `success`/`warning`/`danger` are dark enough to carry
  /// white [onBadge] text at WCAG AA (>= 4.5:1) as badge fills; the `*Text`
  /// getters give readable text colours on the surface.
  final Color success, warning, danger, rating, onBadge;

  bool get isDark => identical(this, Palette.dark);

  /// Readable semantic colours for *text and icons* on this theme's surfaces
  /// (all >= 4.5:1 against `surface`).
  Color get successText => isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
  Color get warningText => isDark ? const Color(0xFFFB923C) : const Color(0xFFC2410C);
  Color get dangerText => isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
  Color get infoText => isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);

  /// Wishlist heart.
  Color get heart => isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);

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
    success: Color(0xFF15803D),
    warning: Color(0xFFC2410C),
    danger: Color(0xFFB91C1C),
    rating: Color(0xFFFBBF24),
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
    success: Color(0xFF15803D),
    warning: Color(0xFFC2410C),
    danger: Color(0xFFB91C1C),
    rating: Color(0xFFD97706),
  );
}

/// Spacing scale (logical px). Use these instead of ad-hoc numbers.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Corner radii.
abstract final class Radii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}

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

/// Gradient behind product photos (also their loading placeholder).
LinearGradient photoBackdrop(bool dark) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: dark
          ? const [Color(0xFF14102E), Color(0xFF0A0820)]
          : const [Color(0xFFF1EDFD), Color(0xFFE3DCF7)],
    );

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
