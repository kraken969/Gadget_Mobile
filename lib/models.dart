import 'package:flutter/material.dart';

enum Category { laptop, phone }

extension CategoryX on Category {
  String get plural => this == Category.laptop ? 'Laptops' : 'Phones';
  String get singular => this == Category.laptop ? 'Laptop' : 'Phone';
  IconData get icon =>
      this == Category.laptop ? Icons.laptop_mac_rounded : Icons.smartphone_rounded;
}

/// A purchasable configuration (storage size) with a price delta.
class Variant {
  const Variant(this.label, [this.delta = 0]);
  final String label;
  final int delta;
}

class Product {
  const Product({
    required this.id,
    required this.brand,
    required this.name,
    required this.category,
    required this.price,
    this.oldPrice,
    required this.stock,
    this.secondHand = false,
    this.featured = false,
    required this.chips,
    required this.specs,
    required this.variants,
    required this.description,
    required this.rating,
    required this.reviews,
    required this.accent,
    required this.accent2,
  });

  final String id, brand, name, description;
  final Category category;
  final int price, stock, reviews;
  final int? oldPrice;
  final bool secondHand, featured;
  final double rating;
  final List<String> chips;
  final Map<String, String> specs;
  final List<Variant> variants;
  final Color accent, accent2;

  String get title => secondHand ? '[2nd Hand] $name' : name;

  int priceFor(int variant) => price + variants[variant].delta;

  int? get discountPct => oldPrice == null
      ? null
      : (((oldPrice! - price) / oldPrice!) * 100).round();
}

class CartLine {
  const CartLine(this.product, this.variant, this.qty);
  final Product product;
  final int variant;
  final int qty;

  String get key => '${product.id}:$variant';
  int get unit => product.priceFor(variant);
  int get total => unit * qty;

  CartLine withQty(int q) => CartLine(product, variant, q);
}

// ───────────────────────── Addresses & orders ─────────────────────────

class Address {
  const Address({
    required this.id,
    required this.label,
    required this.name,
    required this.phone,
    required this.line,
    required this.district,
    required this.province,
    required this.postcode,
    this.isDefault = false,
  });

  final String id, label, name, phone, line, district, province, postcode;
  final bool isDefault;

  Address copyWith({
    String? label,
    String? name,
    String? phone,
    String? line,
    String? district,
    String? province,
    String? postcode,
    bool? isDefault,
  }) =>
      Address(
        id: id,
        label: label ?? this.label,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        line: line ?? this.line,
        district: district ?? this.district,
        province: province ?? this.province,
        postcode: postcode ?? this.postcode,
        isDefault: isDefault ?? this.isDefault,
      );

  String get oneLine => '$line, $district, $province $postcode';

  Map<String, Object?> toJson() => {
        'id': id,
        'label': label,
        'name': name,
        'phone': phone,
        'line': line,
        'district': district,
        'province': province,
        'postcode': postcode,
        'isDefault': isDefault,
      };

  factory Address.fromJson(Map<String, dynamic> j) => Address(
        id: j['id'] as String,
        label: j['label'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String,
        line: j['line'] as String,
        district: j['district'] as String,
        province: j['province'] as String,
        postcode: j['postcode'] as String,
        isDefault: j['isDefault'] as bool? ?? false,
      );
}

enum OrderStatus { processing, shipped, delivered, cancelled }

class OrderItem {
  const OrderItem(this.product, this.variantLabel, this.unit, this.qty);
  final Product product;
  final String variantLabel;
  final int unit, qty;
  int get total => unit * qty;

  Map<String, Object?> toJson() =>
      {'product': product.id, 'variant': variantLabel, 'unit': unit, 'qty': qty};
}

class Order {
  const Order({
    required this.id,
    required this.createdAt,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.shipping,
    required this.status,
    required this.address,
    required this.payment,
    required this.express,
  });

  final String id, payment;
  final DateTime createdAt;
  final List<OrderItem> items;
  final int subtotal, discount, shipping;
  final OrderStatus status;
  final Address address;
  final bool express;

  int get total => subtotal - discount + shipping;
  int get itemCount => items.fold(0, (s, i) => s + i.qty);
  bool get isActive => status == OrderStatus.processing || status == OrderStatus.shipped;
  DateTime get eta => createdAt.add(Duration(days: express ? 1 : 3));

  Map<String, Object?> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'items': [for (final i in items) i.toJson()],
        'subtotal': subtotal,
        'discount': discount,
        'shipping': shipping,
        'status': status.name,
        'address': address.toJson(),
        'payment': payment,
        'express': express,
      };

  /// [lookup] resolves a product id (so stored orders follow catalog changes).
  factory Order.fromJson(Map<String, dynamic> j, Product Function(String id) lookup) => Order(
        id: j['id'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        items: [
          for (final i in (j['items'] as List).cast<Map<String, dynamic>>())
            OrderItem(lookup(i['product'] as String), i['variant'] as String, i['unit'] as int,
                i['qty'] as int),
        ],
        subtotal: j['subtotal'] as int,
        discount: j['discount'] as int,
        shipping: j['shipping'] as int,
        status: OrderStatus.values.firstWhere((x) => x.name == j['status'],
            orElse: () => OrderStatus.processing),
        address: Address.fromJson(j['address'] as Map<String, dynamic>),
        payment: j['payment'] as String,
        express: j['express'] as bool,
      );

  Order withStatus(OrderStatus s) => Order(
        id: id,
        createdAt: createdAt,
        items: items,
        subtotal: subtotal,
        discount: discount,
        shipping: shipping,
        status: s,
        address: address,
        payment: payment,
        express: express,
      );
}
