import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_mobile/cloud.dart';
import 'package:gadget_mobile/data.dart';
import 'package:gadget_mobile/models.dart';
import 'package:gadget_mobile/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Product _copy(Product p, {int? price, int? stock, bool? active}) => Product.tryFromMap(p.id, {
      ...p.toMap(),
      if (price != null) 'price': price,
      if (stock != null) 'stock': stock,
      if (active != null) 'active': active,
    })!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The catalogue is shared by the whole app: put the samples back each time.
  tearDown(() => catalog.replace(kSampleProducts, fromCloud: false));

  final phone = kSampleProducts.firstWhere((p) => p.id == 'iphone-18-pro-max');

  group('Product storage format', () {
    test('round-trips every field', () {
      final back = Product.tryFromMap(phone.id, phone.toMap())!;
      expect(back.name, phone.name);
      expect(back.price, phone.price);
      expect(back.category, phone.category);
      expect(back.specs.keys.toList(), phone.specs.keys.toList(), reason: 'spec order kept');
      expect(back.variants.map((v) => '${v.label}:${v.delta}'),
          phone.variants.map((v) => '${v.label}:${v.delta}'));
      expect(back.accent.toARGB32(), phone.accent.toARGB32());
      expect(back.active, isTrue);
    });

    test('refuses a document without a name or price', () {
      expect(Product.tryFromMap('x', {'brand': 'Acme', 'price': 100}), isNull);
      expect(Product.tryFromMap('x', {'brand': 'Acme', 'name': 'Phone'}), isNull);
      expect(Product.tryFromMap('x', {'brand': 'Acme', 'name': 'Phone', 'price': 'cheap'}), isNull);
    });

    test('fills safe defaults', () {
      final p = Product.tryFromMap('x', {'brand': 'Acme', 'name': 'Phone', 'price': 9900})!;
      expect(p.variants.single.label, 'Standard');
      expect(p.stock, 0);
      expect(p.reviews, 0);
    });

    test('colour hex', () {
      expect(colorHex(const Color(0xFF6D28D9)), '#6D28D9');
      expect(parseHexColor('#6D28D9', Colors.black).toARGB32(), 0xFF6D28D9);
      expect(parseHexColor('nope', Colors.black), Colors.black);
    });
  });

  group('Banner storage format', () {
    test('round-trips', () {
      const b = HeroBanner(
        id: 'b1',
        badge: 'Sale',
        lead: 'Phones from',
        highlight: '฿9,900',
        subtitle: 'This week only',
        cta: 'Shop phones',
        icon: 'tag',
        target: Category.phone,
        art: Category.phone,
        order: 2,
      );
      final back = HeroBanner.tryFromMap('b1', b.toMap())!;
      expect(back.highlight, '฿9,900');
      expect(back.target, Category.phone);
      expect(back.order, 2);
    });

    test('refuses a banner with no headline', () {
      expect(HeroBanner.tryFromMap('b', {'lead': '', 'highlight': ''}), isNull);
    });
  });

  group('Catalog', () {
    test('an empty cloud list keeps the built-in products', () {
      catalog.replace(const [], fromCloud: true);
      expect(kProducts.length, kSampleProducts.length);
      expect(catalog.fromCloud, isFalse);
    });

    test('hidden products are left out; lookup and search follow the list', () {
      final cheap = _copy(phone, price: 100);
      final hidden = _copy(kSampleProducts[1], active: false);
      catalog.replace([cheap, hidden], fromCloud: true);
      expect(catalog.fromCloud, isTrue);
      expect(kProducts.map((p) => p.id), [phone.id]);
      expect(findProduct(phone.id)!.price, 100);
      expect(findProduct(hidden.id), isNull);
      expect(matchesQuery(cheap, queryWords('iphone pro')), isTrue);
      expect(kBrands, ['Apple']);
    });

    test('ids for new products are unique slugs', () {
      expect(slugFor('Samsung Galaxy S26 Ultra!', {}), 'samsung-galaxy-s26-ultra');
      expect(slugFor('Pixel 10', {'pixel-10'}), 'pixel-10-2');
      expect(slugFor('???', {}), 'product');
    });
  });

  group('Cart follows the catalogue', () {
    test('new prices apply, removed and sold-out products leave the cart', () async {
      SharedPreferences.setMockInitialValues({});
      final s = AppState();
      await s.load();
      final laptop = kSampleProducts.firstWhere((p) => p.id == 'thinkpad-t14');
      final other = kSampleProducts.firstWhere((p) => p.id == 'galaxy-s26-ultra');
      s.add(phone, 0, qty: 3);
      s.add(laptop, 0);
      s.add(other, 0);

      catalog.replace([
        _copy(phone, price: 50000, stock: 2),
        _copy(other, stock: 0),
      ], fromCloud: true);

      expect(s.cart.value.length, 1, reason: 'laptop removed, galaxy sold out');
      final line = s.cart.value.single;
      expect(line.unit, 50000);
      expect(line.qty, 2, reason: 'clamped to the new stock');
    });
  });
}
