import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'auth.dart';
import 'data.dart';
import 'models.dart';

/// App-wide state using fine-grained [ValueNotifier]s, so only the widgets
/// that care about a change rebuild (heart icon, cart badge, etc.).
class AppState {
  AppState() {
    _seed();
  }

  final cart = ValueNotifier<List<CartLine>>(const []);
  final favorites = ValueNotifier<Set<String>>(const {});
  final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
  final tab = ValueNotifier<int>(0);
  final coupon = ValueNotifier<String?>(null);
  final orders = ValueNotifier<List<Order>>(const []);
  final addresses = ValueNotifier<List<Address>>(const []);
  final recent = ValueNotifier<List<String>>(const []);
  final auth = AuthService();

  /// Set when the shopper chooses "Continue as guest" at checkout.
  bool guestCheckout = false;

  int _orderSeq = 24102;

  /// Remembers the last few products the shopper opened (newest first).
  void markViewed(String id) {
    final list = [id, ...recent.value.where((x) => x != id)];
    recent.value = list.take(8).toList();
  }

  // ───────────────────────── Cart ─────────────────────────
  int get cartCount => cart.value.fold(0, (s, l) => s + l.qty);
  int get subtotal => cart.value.fold(0, (s, l) => s + l.total);

  void add(Product p, int variant, {int qty = 1}) {
    final lines = [...cart.value];
    final i = lines.indexWhere((l) => l.product.id == p.id && l.variant == variant);
    if (i >= 0) {
      lines[i] = lines[i].withQty((lines[i].qty + qty).clamp(1, p.stock));
    } else {
      lines.add(CartLine(p, variant, qty.clamp(1, p.stock)));
    }
    cart.value = lines;
  }

  void setQty(CartLine line, int qty) {
    if (qty <= 0) return remove(line);
    cart.value = [
      for (final l in cart.value)
        if (l.key == line.key) l.withQty(qty.clamp(1, l.product.stock)) else l,
    ];
  }

  void remove(CartLine line) =>
      cart.value = cart.value.where((l) => l.key != line.key).toList();

  void clearCart() {
    cart.value = const [];
    coupon.value = null;
  }

  // ───────────────────────── Coupons ─────────────────────────
  static const couponInfo = {
    'ZAW500': '฿500 off orders over ฿10,000',
    'WELCOME5': '5% off, up to ฿3,000',
  };

  int discountFor(int sub) {
    switch (coupon.value) {
      case 'ZAW500':
        return sub >= 10000 ? 500 : 0;
      case 'WELCOME5':
        return math.min((sub * 0.05).round(), 3000);
      default:
        return 0;
    }
  }

  int get discount => discountFor(subtotal);

  /// Returns an error message, or null when the code was applied.
  String? applyCoupon(String raw) {
    final c = raw.trim().toUpperCase();
    if (!couponInfo.containsKey(c)) return 'This code is not valid';
    if (c == 'ZAW500' && subtotal < 10000) return 'Spend ฿10,000 or more to use this code';
    coupon.value = c;
    return null;
  }

  void removeCoupon() => coupon.value = null;

  // ───────────────────────── Wishlist & theme ─────────────────────────
  void toggleFavorite(String id) {
    final s = {...favorites.value};
    s.contains(id) ? s.remove(id) : s.add(id);
    favorites.value = s;
  }

  void toggleTheme() => themeMode.value =
      themeMode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;

  // ───────────────────────── Addresses ─────────────────────────
  Address? get defaultAddress {
    final l = addresses.value;
    if (l.isEmpty) return null;
    return l.firstWhere((a) => a.isDefault, orElse: () => l.first);
  }

  String newAddressId() => 'a${DateTime.now().microsecondsSinceEpoch}';

  void saveAddress(Address a) {
    var list = [...addresses.value];
    final i = list.indexWhere((x) => x.id == a.id);
    final makeDefault = a.isDefault || list.isEmpty || (list.length == 1 && i == 0);
    final saved = a.copyWith(isDefault: makeDefault);
    if (makeDefault) list = [for (final x in list) x.copyWith(isDefault: false)];
    if (i >= 0) {
      list[i] = saved;
    } else {
      list.add(saved);
    }
    addresses.value = list;
  }

  void deleteAddress(String id) {
    final list = addresses.value.where((a) => a.id != id).toList();
    if (list.isNotEmpty && !list.any((a) => a.isDefault)) {
      list[0] = list[0].copyWith(isDefault: true);
    }
    addresses.value = list;
  }

  void setDefaultAddress(String id) => addresses.value = [
        for (final a in addresses.value) a.copyWith(isDefault: a.id == id),
      ];

  // ───────────────────────── Orders ─────────────────────────
  Order placeOrder({required Address address, required String payment, required bool express}) {
    final sub = subtotal;
    final order = Order(
      id: 'GM-${++_orderSeq}',
      createdAt: DateTime.now(),
      items: [
        for (final l in cart.value)
          OrderItem(l.product, l.product.variants[l.variant].label, l.unit, l.qty),
      ],
      subtotal: sub,
      discount: discountFor(sub),
      shipping: express ? 150 : 0,
      status: OrderStatus.processing,
      address: address,
      payment: payment,
      express: express,
    );
    orders.value = [order, ...orders.value];
    clearCart();
    return order;
  }

  void cancelOrder(String id) => orders.value = [
        for (final o in orders.value)
          if (o.id == id && o.status == OrderStatus.processing)
            o.withStatus(OrderStatus.cancelled)
          else
            o,
      ];

  void reorder(Order o) {
    for (final i in o.items) {
      final v = i.product.variants.indexWhere((x) => x.label == i.variantLabel);
      if (i.product.stock > 0) add(i.product, v < 0 ? 0 : v, qty: i.qty);
    }
  }

  // Sample data so the Orders / Addresses screens aren't empty on first run.
  void _seed() {
    const home = Address(
      id: 'a-sample',
      label: 'Home',
      name: 'Sample Customer',
      phone: '0812345678',
      line: '123/45 Sukhumvit Road',
      district: 'Khlong Toei',
      province: 'Bangkok',
      postcode: '10110',
      isDefault: true,
    );
    addresses.value = const [home];
    final now = DateTime.now();
    orders.value = [
      Order(
        id: 'GM-24102',
        createdAt: now.subtract(const Duration(days: 1)),
        items: [OrderItem(productById('iphone-18-pro-max'), '256GB', 59900, 1)],
        subtotal: 59900,
        discount: 0,
        shipping: 0,
        status: OrderStatus.shipped,
        address: home,
        payment: 'PromptPay QR',
        express: false,
      ),
      Order(
        id: 'GM-24101',
        createdAt: now.subtract(const Duration(days: 12)),
        items: [OrderItem(productById('thinkpad-t14'), '16GB / 512GB', 34900, 1)],
        subtotal: 34900,
        discount: 0,
        shipping: 0,
        status: OrderStatus.delivered,
        address: home,
        payment: 'Cash on delivery',
        express: false,
      ),
    ];
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.state, required super.child});
  final AppState state;

  static AppState of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.state;

  @override
  bool updateShouldNotify(AppScope old) => false;
}
