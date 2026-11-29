import 'package:flutter/material.dart';

/// Plus Jakarta Sans, bundled in assets/fonts (weights 400-800, SIL OFL).
const String kFontFamily = 'PlusJakartaSans';

const FontWeight kRegular = FontWeight.w400;
const FontWeight kMedium = FontWeight.w500;
const FontWeight kSemiBold = FontWeight.w600;
const FontWeight kBold = FontWeight.w700;
const FontWeight kExtraBold = FontWeight.w800;

/// Single source of truth for type. Styles carry size / weight / spacing only;
/// colour comes from the theme (or `.copyWith(color: ...)` at the call site).
///
/// Scale (logical px): 12 · 12.5 · 14 · 15 · 17 · 22 · 28 · 34. Nothing below 12.
abstract final class AppText {
  /// Hero headline.
  static const display = TextStyle(
      fontSize: 34, height: 1.12, fontWeight: kExtraBold, letterSpacing: -0.8);

  /// Page / large section headline.
  static const headline = TextStyle(
      fontSize: 28, height: 1.15, fontWeight: kExtraBold, letterSpacing: -0.6);

  /// Section titles ("Shop by Category", "Featured Products").
  static const title = TextStyle(
      fontSize: 22, height: 1.2, fontWeight: kBold, letterSpacing: -0.3);

  /// Sub-section / card-group titles, app bar titles.
  static const titleSmall =
      TextStyle(fontSize: 17, height: 1.25, fontWeight: kBold, letterSpacing: -0.1);

  /// Product name on cards and lists.
  static const productName =
      TextStyle(fontSize: 15, height: 1.3, fontWeight: kBold);

  /// Reading text (descriptions, order details).
  static const body = TextStyle(fontSize: 14, height: 1.5, fontWeight: kRegular);
  static const bodyStrong =
      TextStyle(fontSize: 14, height: 1.4, fontWeight: kSemiBold);

  /// Secondary text: specs, meta lines, helper text.
  static const caption =
      TextStyle(fontSize: 12.5, height: 1.35, fontWeight: kMedium);

  /// Badges, chips, tiny labels.
  static const label = TextStyle(fontSize: 12, height: 1.2, fontWeight: kSemiBold);

  /// Prices.
  static const price = TextStyle(
      fontSize: 20, height: 1.15, fontWeight: kExtraBold, letterSpacing: -0.4);
  static const priceLarge = TextStyle(
      fontSize: 28, height: 1.1, fontWeight: kExtraBold, letterSpacing: -0.6);
  static const priceOld = TextStyle(
      fontSize: 12.5,
      height: 1.2,
      fontWeight: kMedium,
      decoration: TextDecoration.lineThrough);

  /// Buttons.
  static const button = TextStyle(fontSize: 14, height: 1.2, fontWeight: kBold);
  static const buttonSmall =
      TextStyle(fontSize: 13.5, height: 1.2, fontWeight: kBold);

  /// Navigation labels (bottom bar, sidebar).
  static const nav = TextStyle(fontSize: 12, height: 1.2, fontWeight: kSemiBold);
  static const navSelected =
      TextStyle(fontSize: 12, height: 1.2, fontWeight: kBold);
  static const sidebar = TextStyle(fontSize: 14.5, height: 1.2, fontWeight: kMedium);
  static const sidebarSelected =
      TextStyle(fontSize: 14.5, height: 1.2, fontWeight: kBold);

  /// Material text theme built from the styles above, so any widget that
  /// uses `Theme.of(context).textTheme` (dialogs, inputs, pickers...) matches.
  static TextTheme textTheme(Color text) {
    TextStyle s(TextStyle b) => b.copyWith(fontFamily: kFontFamily, color: text);
    return TextTheme(
      displayLarge: s(display),
      displayMedium: s(display),
      displaySmall: s(headline),
      headlineLarge: s(headline),
      headlineMedium: s(headline),
      headlineSmall: s(title),
      titleLarge: s(title),
      titleMedium: s(titleSmall.copyWith(fontSize: 16, fontWeight: kSemiBold)),
      titleSmall: s(bodyStrong),
      bodyLarge: s(body.copyWith(fontSize: 15)),
      bodyMedium: s(body),
      bodySmall: s(caption),
      labelLarge: s(button),
      labelMedium: s(label),
      labelSmall: s(label),
    );
  }
}
