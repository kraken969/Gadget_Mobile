import 'dart:math' as math;

import 'format.dart';

/// Display-side pricing rules for the demo store.
///
/// Everything here runs on the device, so it is only an *estimate*: a real
/// backend must recompute prices, discounts and delivery from its own data
/// before taking payment (see README, "Backend status").

/// Express delivery fee in THB. Standard delivery is free.
const int kExpressFee = 150;

/// Delivery fee for an order.
int shippingFor({required bool express}) => express ? kExpressFee : 0;

class Coupon {
  const Coupon({
    required this.code,
    required this.description,
    this.minSubtotal = 0,
    this.percent = 0,
    this.amount = 0,
    this.maxDiscount,
  });

  final String code, description;

  /// Minimum subtotal for the code to apply.
  final int minSubtotal;

  /// Either a percentage (0-100) or a fixed [amount] in THB.
  final int percent, amount;
  final int? maxDiscount;

  /// Discount for [subtotal], 0 when the code does not apply.
  int discountFor(int subtotal) {
    if (subtotal <= 0 || subtotal < minSubtotal) return 0;
    var d = amount + (subtotal * percent / 100).round();
    if (maxDiscount != null) d = math.min(d, maxDiscount!);
    return math.min(d, subtotal);
  }

  /// Why the code doesn't apply to [subtotal] right now, or null if it does.
  String? problemFor(int subtotal) => subtotal < minSubtotal
      ? 'Spend ${baht(minSubtotal)} or more to use $code'
      : null;
}

/// Demo promo codes. In production these live on the server with usage limits.
const List<Coupon> kCoupons = [
  Coupon(
    code: 'GM500',
    description: '฿500 off orders over ฿10,000',
    minSubtotal: 10000,
    amount: 500,
  ),
  Coupon(
    code: 'WELCOME5',
    description: '5% off, up to ฿3,000',
    percent: 5,
    maxDiscount: 3000,
  ),
];

Coupon? couponByCode(String? code) {
  if (code == null) return null;
  final c = code.trim().toUpperCase();
  for (final x in kCoupons) {
    if (x.code == c) return x;
  }
  return null;
}

int discountFor(String? code, int subtotal) =>
    couponByCode(code)?.discountFor(subtotal) ?? 0;
