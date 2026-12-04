import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_mobile/auth.dart';
import 'package:gadget_mobile/cloud.dart';
import 'package:gadget_mobile/data.dart';
import 'package:gadget_mobile/models.dart';
import 'package:gadget_mobile/pricing.dart';
import 'package:gadget_mobile/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _address = Address(
  id: 'a1',
  label: 'Home',
  name: 'Test Buyer',
  phone: '0800000000',
  line: '1 Test Road',
  district: 'Pathum Wan',
  province: 'Bangkok',
  postcode: '10330',
);

/// Lets queued microtasks and async saves finish.
Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<AppState> _loaded([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  final s = AppState();
  await s.load();
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final phone = findProduct('iphone-18-pro-max')!; // ฿59,900, stock 8
  final laptop = findProduct('thinkpad-t14')!; // ฿34,900

  group('pricing', () {
    test('GM500 needs ฿10,000 and gives ฿500', () {
      expect(discountFor('GM500', 9999), 0);
      expect(discountFor('GM500', 10000), 500);
      expect(couponByCode('gm500 ')?.code, 'GM500');
    });

    test('WELCOME5 is 5% capped at ฿3,000', () {
      expect(discountFor('WELCOME5', 20000), 1000);
      expect(discountFor('WELCOME5', 100000), 3000);
    });

    test('unknown codes give nothing', () {
      expect(discountFor('NOPE', 50000), 0);
      expect(discountFor(null, 50000), 0);
    });

    test('express delivery fee', () {
      expect(shippingFor(express: true), kExpressFee);
      expect(shippingFor(express: false), 0);
    });
  });

  group('search', () {
    test('matches every word in any order', () {
      final words = queryWords('  Ultra   SAMSUNG ');
      final hits = kProducts.where((p) => matchesQuery(p, words)).map((p) => p.id);
      expect(hits, contains('galaxy-s26-ultra'));
      expect(hits, isNot(contains('iphone-18-pro-max')));
    });

    test('empty query matches everything', () {
      expect(kProducts.every((p) => matchesQuery(p, queryWords(''))), isTrue);
    });
  });

  group('cart', () {
    test('quantity is clamped to stock', () {
      final s = AppState();
      s.add(phone, 0, qty: 100);
      expect(s.cartCount, phone.stock);
    });

    test('same product and variant merge into one line', () {
      final s = AppState();
      s.add(phone, 1);
      s.add(phone, 1);
      s.add(phone, 0);
      expect(s.cart.value.length, 2);
      expect(s.subtotal, phone.priceFor(1) * 2 + phone.priceFor(0));
    });

    test('remove and undo restore the line in place', () {
      final s = AppState();
      s.add(phone, 0);
      s.add(laptop, 0);
      final line = s.cart.value.first;
      final i = s.remove(line);
      expect(s.cart.value.length, 1);
      s.restore(line, i);
      expect(s.cart.value.first.key, line.key);
    });

    test('a code that stops qualifying is reported, not silently kept', () {
      final s = AppState();
      s.add(laptop, 0); // ฿34,900
      expect(s.applyCoupon('GM500'), isNull);
      expect(s.discount, 500);
      s.cart.value = const [];
      expect(s.discount, 0);
      expect(s.couponProblem, isNotNull);
    });
  });

  group('orders', () {
    test('cart checkout applies the code and empties the cart', () async {
      final s = AppState();
      s.add(laptop, 0);
      s.applyCoupon('WELCOME5');
      final o = await s.placeOrder(address: _address, payment: 'Cash', express: true);
      expect(o.discount, (laptop.price * 0.05).round());
      expect(o.shipping, kExpressFee);
      expect(o.total, laptop.price - o.discount + kExpressFee);
      expect(o.coupon, 'WELCOME5');
      expect(s.cart.value, isEmpty);
      expect(s.coupon.value, isNull);
    });

    test('Buy now ignores the cart code and leaves the cart alone', () async {
      final s = AppState();
      s.add(laptop, 0);
      s.applyCoupon('WELCOME5');
      final o = await s.placeOrder(
          address: _address, payment: 'Cash', express: false, lines: [CartLine(phone, 0, 1)]);
      expect(o.discount, 0);
      expect(o.total, phone.price);
      expect(s.cart.value.length, 1);
      expect(s.coupon.value, 'WELCOME5');
    });

    test('order ids are unique', () async {
      final s = AppState();
      final ids = <String>{};
      for (var i = 0; i < 5; i++) {
        s.add(phone, 0);
        ids.add((await s.placeOrder(address: _address, payment: 'Cash', express: false)).id);
      }
      expect(ids.length, 5);
    });

    test('an empty order is refused', () {
      final s = AppState();
      expect(s.placeOrder(address: _address, payment: 'Cash', express: false),
          throwsStateError);
    });

    test('only processing orders can be cancelled', () async {
      final s = AppState();
      s.add(phone, 0);
      final o = await s.placeOrder(address: _address, payment: 'Cash', express: false);
      expect(o.tracked, isFalse, reason: 'no Firebase in tests: saved on the device');
      await s.cancelOrder(o.id);
      final c = s.orders.value.first;
      expect(c.status, OrderStatus.cancelled);
      expect(c.history.single.status, OrderStatus.cancelled);
      expect(c.reachedAt(OrderStatus.cancelled), isNotNull);

      // Already cancelled: nothing changes.
      await s.cancelOrder(o.id);
      expect(s.orders.value.first.history.length, 1);
    });

    test('tracking details and history survive a save', () {
      final o = Order(
        id: 'GM-261205-ABCDE',
        createdAt: DateTime(2026, 12, 5, 10),
        items: [OrderItem.fromLine(CartLine(phone, 1, 2))],
        subtotal: phone.priceFor(1) * 2,
        discount: 0,
        shipping: 0,
        status: OrderStatus.processing,
        address: _address,
        payment: 'Cash',
        express: false,
        uid: 'u1',
        email: 'a@b.co',
      ).withStatus(OrderStatus.shipped, at: DateTime(2026, 12, 6, 9), note: 'Handed to Kerry')
          .copyWith(courier: 'Kerry Express', tracking: 'KEX123');
      final back = Order.fromJson(o.toJson(), findProduct);
      expect(back.tracked, isTrue);
      expect(back.courier, 'Kerry Express');
      expect(back.tracking, 'KEX123');
      expect(back.items.single.variant, 1);
      expect(back.reachedAt(OrderStatus.shipped), DateTime(2026, 12, 6, 9));
      expect(back.history.single.note, 'Handed to Kerry');
    });

    test('online order numbers are readable and unambiguous', () {
      final id = newOrderId(DateTime(2026, 12, 5), Random(1));
      expect(id, matches(RegExp(r'^GM-261205-[A-HJ-NP-Z2-9]{5}$')));
    });
  });

  group('persistence', () {
    test('a fresh install has no sample data', () async {
      final s = await _loaded();
      expect(s.orders.value, isEmpty);
      expect(s.addresses.value, isEmpty);
    });

    test('cart, wishlist, addresses and orders survive a restart', () async {
      final s = await _loaded();
      s.add(phone, 1, qty: 2);
      s.toggleFavorite(laptop.id);
      s.saveAddress(_address);
      s.add(laptop, 0);
      await s.placeOrder(
          address: _address, payment: 'Cash', express: false, lines: [CartLine(laptop, 0, 1)]);
      await s.flush();

      final again = AppState();
      await again.load();
      expect(again.cartCount, 3);
      expect(again.favorites.value, {laptop.id});
      expect(again.addresses.value.single.isDefault, isTrue);
      expect(again.orders.value.single.items.single.name, laptop.title);
    });

    test('an order for a removed product still loads', () async {
      final order = {
        'id': 'GM-1',
        'createdAt': DateTime(2026, 1, 1).toIso8601String(),
        'items': [
          {'product': 'retired-phone', 'name': 'Old Phone', 'variant': '128GB', 'unit': 9900, 'qty': 1},
        ],
        'subtotal': 9900,
        'discount': 0,
        'shipping': 0,
        'status': 'delivered',
        'address': _address.toJson(),
        'payment': 'Cash',
        'express': false,
      };
      final s = await _loaded({'guest.orders': jsonEncode([order])});
      final item = s.orders.value.single.items.single;
      expect(item.product, isNull);
      expect(item.name, 'Old Phone');
      expect(s.reorder(s.orders.value.single), 0);
    });

    test('unreadable data is backed up and the rest still loads', () async {
      final s = await _loaded({
        'guest.orders': '{not json',
        'guest.favorites': jsonEncode([phone.id]),
      });
      expect(s.orders.value, isEmpty);
      expect(s.favorites.value, {phone.id});
      await _settle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('guest.orders.corrupt'), '{not json');
    });

    test('old unscoped saves migrate to guest without sample data', () async {
      final sample = {
        'id': 'a-sample',
        ..._address.toJson()..remove('id'),
      };
      final s = await _loaded({
        'favorites': [phone.id],
        'addresses': jsonEncode([sample, _address.toJson()]),
        'orders': jsonEncode([]),
      });
      expect(s.favorites.value, {phone.id});
      expect(s.addresses.value.map((a) => a.id), ['a1']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('favorites'), isFalse);
      expect(prefs.getBool('storageV2'), isTrue);
    });
  });

  group('accounts', () {
    test('signing in swaps data and keeps the guest cart', () async {
      final s = await _loaded();
      s.saveAddress(_address);
      s.add(phone, 0);
      await s.flush();

      s.auth.user.value = const AppUser(uid: 'u1', email: 'a@b.co');
      expect(s.storageScope, 'user.u1');
      expect(s.addresses.value, isEmpty, reason: 'guest addresses stay with guest');
      expect(s.cartCount, 1, reason: 'cart carried over on sign-in');

      s.auth.user.value = null;
      await _settle();
      expect(s.storageScope, 'guest');
      expect(s.addresses.value.single.id, 'a1');
      expect(s.cart.value, isEmpty, reason: 'the cart moved to the account');
    });

    test('one account never sees another account\'s data', () async {
      final s = await _loaded();
      s.auth.user.value = const AppUser(uid: 'u1');
      s.saveAddress(_address);
      await s.flush();
      s.auth.user.value = const AppUser(uid: 'u2');
      expect(s.addresses.value, isEmpty);
      expect(s.signInToOrder, isFalse, reason: 'no Firebase in tests');
    });
  });
}
