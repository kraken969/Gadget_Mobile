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

  Map<String, Object?> toJson() => {'product': product.id, 'variant': variant, 'qty': qty};

  /// Null when the product is gone or sold out. Variant and quantity are
  /// clamped to what the current catalogue allows.
  static CartLine? fromJson(Map<String, dynamic> j, Product? Function(String id) lookup) {
    final p = lookup(j['product'] as String);
    if (p == null || p.stock <= 0) return null;
    final v = ((j['variant'] as num?)?.toInt() ?? 0).clamp(0, p.variants.length - 1);
    final q = ((j['qty'] as num?)?.toInt() ?? 1).clamp(1, p.stock);
    return CartLine(p, v, q);
  }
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

/// One purchased line, stored as a snapshot so an order still reads correctly
/// after the catalogue changes. [product] is the live catalogue entry when it
/// still exists (used for pictures and "Buy again"), otherwise null.
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.variantLabel,
    required this.unit,
    required this.qty,
    this.product,
  });

  factory OrderItem.fromLine(CartLine l) => OrderItem(
        productId: l.product.id,
        name: l.product.title,
        variantLabel: l.product.variants[l.variant].label,
        unit: l.unit,
        qty: l.qty,
        product: l.product,
      );

  final String productId, name, variantLabel;
  final int unit, qty;
  final Product? product;

  int get total => unit * qty;

  Map<String, Object?> toJson() => {
        'product': productId,
        'name': name,
        'variant': variantLabel,
        'unit': unit,
        'qty': qty,
      };

  /// [lookup] returns the live product or null if it was removed.
  factory OrderItem.fromJson(Map<String, dynamic> j, Product? Function(String id) lookup) {
    final id = j['product'] as String;
    final live = lookup(id);
    return OrderItem(
      productId: id,
      // Older saves had no name: fall back to the live product, then the id.
      name: j['name'] as String? ?? live?.title ?? id,
      variantLabel: j['variant'] as String? ?? '',
      unit: (j['unit'] as num).toInt(),
      qty: (j['qty'] as num).toInt(),
      product: live,
    );
  }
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
    this.coupon,
  });

  final String id, payment;
  final DateTime createdAt;
  final List<OrderItem> items;
  final int subtotal, discount, shipping;
  final OrderStatus status;
  final Address address;
  final bool express;
  final String? coupon;

  int get total => subtotal - discount + shipping;
  int get itemCount => items.fold(0, (s, i) => s + i.qty);
  bool get isActive => status == OrderStatus.processing || status == OrderStatus.shipped;
  DateTime get eta => createdAt.add(Duration(days: express ? 1 : 3));

  /// Active order whose estimated date has gone by without a status update.
  bool overdueAt(DateTime now) => isActive && now.isAfter(eta);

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
        if (coupon != null) 'coupon': coupon,
      };

  factory Order.fromJson(Map<String, dynamic> j, Product? Function(String id) lookup) => Order(
        id: j['id'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        items: [
          for (final i in (j['items'] as List).cast<Map<String, dynamic>>())
            OrderItem.fromJson(i, lookup),
        ],
        subtotal: (j['subtotal'] as num).toInt(),
        discount: (j['discount'] as num).toInt(),
        shipping: (j['shipping'] as num).toInt(),
        status: OrderStatus.values.firstWhere((x) => x.name == j['status'],
            orElse: () => OrderStatus.processing),
        address: Address.fromJson((j['address'] as Map).cast<String, dynamic>()),
        payment: j['payment'] as String,
        express: j['express'] as bool? ?? false,
        coupon: j['coupon'] as String?,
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
        coupon: coupon,
      );
}
