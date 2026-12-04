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
    this.photos = const [],
    this.active = true,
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

  /// Photo sources set by an admin (https URLs or asset paths), main first.
  final List<String> photos;

  /// False = hidden from shoppers (only admins see it).
  final bool active;

  String get title => secondHand ? '[2nd Hand] $name' : name;

  int priceFor(int variant) => price + variants[variant].delta;

  int? get discountPct => oldPrice == null
      ? null
      : (((oldPrice! - price) / oldPrice!) * 100).round();

  /// Firestore / cache form. Specs are a list so their order is kept.
  Map<String, Object?> toMap() => {
        'brand': brand,
        'name': name,
        'category': category.name,
        'price': price,
        'oldPrice': oldPrice,
        'stock': stock,
        'secondHand': secondHand,
        'featured': featured,
        'chips': chips,
        'specs': [
          for (final e in specs.entries) {'label': e.key, 'value': e.value},
        ],
        'variants': [
          for (final v in variants) {'label': v.label, 'delta': v.delta},
        ],
        'description': description,
        'rating': rating,
        'reviews': reviews,
        'accent': colorHex(accent),
        'accent2': colorHex(accent2),
        'photos': photos,
        'active': active,
      };

  /// Reads a stored product; null when required fields are missing or wrong,
  /// so one bad document can't break the shop.
  static Product? tryFromMap(String id, Map<String, dynamic> m) {
    try {
      final name = (m['name'] as String?)?.trim() ?? '';
      final brand = (m['brand'] as String?)?.trim() ?? '';
      final price = (m['price'] as num?)?.toInt();
      if (name.isEmpty || brand.isEmpty || price == null || price <= 0) return null;
      final variants = [
        for (final v in (m['variants'] as List?) ?? const [])
          if (v is Map && v['label'] is String)
            Variant(v['label'] as String, (v['delta'] as num?)?.toInt() ?? 0),
      ];
      return Product(
        id: id,
        brand: brand,
        name: name,
        category: m['category'] == 'laptop' ? Category.laptop : Category.phone,
        price: price,
        oldPrice: (m['oldPrice'] as num?)?.toInt(),
        stock: ((m['stock'] as num?)?.toInt() ?? 0).clamp(0, 1000000),
        secondHand: m['secondHand'] == true,
        featured: m['featured'] == true,
        chips: [for (final c in (m['chips'] as List?) ?? const []) if (c is String) c],
        specs: {
          for (final e in (m['specs'] as List?) ?? const [])
            if (e is Map && e['label'] is String && e['value'] is String)
              e['label'] as String: e['value'] as String,
        },
        variants: variants.isEmpty ? const [Variant('Standard')] : variants,
        description: (m['description'] as String?) ?? '',
        rating: ((m['rating'] as num?)?.toDouble() ?? 0).clamp(0, 5).toDouble(),
        reviews: (m['reviews'] as num?)?.toInt() ?? 0,
        accent: parseHexColor(m['accent'], const Color(0xFFA78BFA)),
        accent2: parseHexColor(m['accent2'], const Color(0xFF6D28D9)),
        photos: [for (final u in (m['photos'] as List?) ?? const []) if (u is String && u.isNotEmpty) u],
        active: m['active'] != false,
      );
    } catch (_) {
      return null;
    }
  }
}

/// "#RRGGBB" for a colour (alpha dropped).
String colorHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Parses "#RRGGBB" (or "RRGGBB"); [fallback] for anything else.
Color parseHexColor(Object? v, Color fallback) {
  if (v is! String) return fallback;
  final hex = v.replaceFirst('#', '');
  if (hex.length != 6) return fallback;
  final n = int.tryParse(hex, radix: 16);
  return n == null ? fallback : Color(0xFF000000 | n);
}

/// A home-page banner slide, as an admin set it up.
class HeroBanner {
  const HeroBanner({
    required this.id,
    required this.badge,
    required this.lead,
    required this.highlight,
    required this.subtitle,
    required this.cta,
    this.icon = 'bolt',
    this.target = Category.laptop,
    this.art = Category.laptop,
    this.imageUrl = '',
    this.active = true,
    this.order = 0,
  });

  final String id, badge, lead, highlight, subtitle, cta;

  /// Badge icon key: bolt, tag, sparkle or star.
  final String icon;

  /// Which tab the button opens.
  final Category target;

  /// Painted devices shown when there is no [imageUrl].
  final Category art;

  /// Optional picture (https URL) shown instead of the painted devices.
  final String imageUrl;
  final bool active;
  final int order;

  Map<String, Object?> toMap() => {
        'badge': badge,
        'lead': lead,
        'highlight': highlight,
        'subtitle': subtitle,
        'cta': cta,
        'icon': icon,
        'target': target.name,
        'art': art.name,
        'imageUrl': imageUrl,
        'active': active,
        'order': order,
      };

  static HeroBanner? tryFromMap(String id, Map<String, dynamic> m) {
    final lead = (m['lead'] as String?)?.trim() ?? '';
    final highlight = (m['highlight'] as String?)?.trim() ?? '';
    if (lead.isEmpty && highlight.isEmpty) return null;
    String text(String k, String fallback) {
      final v = (m[k] as String?)?.trim() ?? '';
      return v.isEmpty ? fallback : v;
    }

    return HeroBanner(
      id: id,
      badge: text('badge', 'Gadget Mobile'),
      lead: lead,
      highlight: highlight,
      subtitle: (m['subtitle'] as String?)?.trim() ?? '',
      cta: text('cta', 'Shop now'),
      icon: text('icon', 'bolt'),
      target: m['target'] == 'phone' ? Category.phone : Category.laptop,
      art: m['art'] == 'phone' ? Category.phone : Category.laptop,
      imageUrl: (m['imageUrl'] as String?)?.trim() ?? '',
      active: m['active'] != false,
      order: (m['order'] as num?)?.toInt() ?? 0,
    );
  }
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
    this.variant = 0,
    this.product,
  });

  factory OrderItem.fromLine(CartLine l) => OrderItem(
        productId: l.product.id,
        name: l.product.title,
        variantLabel: l.product.variants[l.variant].label,
        variant: l.variant,
        unit: l.unit,
        qty: l.qty,
        product: l.product,
      );

  final String productId, name, variantLabel;
  final int unit, qty;

  /// Index into the product's variants; the security rules use it to check
  /// [unit] against the stored price.
  final int variant;
  final Product? product;

  int get total => unit * qty;

  Map<String, Object?> toJson() => {
        'product': productId,
        'name': name,
        'variant': variantLabel,
        'v': variant,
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
      variant: (j['v'] as num?)?.toInt() ?? 0,
      unit: (j['unit'] as num).toInt(),
      qty: (j['qty'] as num).toInt(),
      product: live,
    );
  }
}

/// A status change on an order: when it happened and an optional message
/// for the customer ("Handed to Kerry Express").
class StatusEvent {
  const StatusEvent(this.status, this.at, {this.note = ''});

  final OrderStatus status;
  final DateTime at;
  final String note;

  Map<String, Object?> toJson() => {
        'status': status.name,
        'at': at.toIso8601String(),
        if (note.isNotEmpty) 'note': note,
      };

  static StatusEvent? tryFromJson(Object? j) {
    if (j is! Map) return null;
    final st = orderStatusFrom(j['status']);
    final at = readDate(j['at']);
    if (st == null || at == null) return null;
    return StatusEvent(st, at, note: j['note'] as String? ?? '');
  }
}

OrderStatus? orderStatusFrom(Object? name) =>
    OrderStatus.values.where((x) => x.name == name).firstOrNull;

/// A date saved as text (on the device) or a DateTime (converted from a
/// Firestore Timestamp by cloud.dart). Null when missing or unreadable.
DateTime? readDate(Object? v) => switch (v) {
      DateTime d => d,
      String t => DateTime.tryParse(t),
      num ms => DateTime.fromMillisecondsSinceEpoch(ms.toInt()),
      _ => null,
    };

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
    this.uid,
    this.email = '',
    this.courier = '',
    this.tracking = '',
    this.note = '',
    this.history = const [],
  });

  final String id, payment;
  final DateTime createdAt;
  final List<OrderItem> items;
  final int subtotal, discount, shipping;
  final OrderStatus status;
  final Address address;
  final bool express;
  final String? coupon;

  /// Account that placed the order. Null = saved on this device only (made
  /// without Firebase), so nobody else can see or update it.
  final String? uid;
  final String email;

  /// Filled in by the store in the admin portal.
  final String courier, tracking, note;

  /// Status changes after the order was placed, oldest first.
  final List<StatusEvent> history;

  /// True when the order lives in Firestore and the store can update it.
  bool get tracked => uid != null;

  int get total => subtotal - discount + shipping;
  int get itemCount => items.fold(0, (s, i) => s + i.qty);
  bool get isActive => status == OrderStatus.processing || status == OrderStatus.shipped;
  DateTime get eta => createdAt.add(Duration(days: express ? 1 : 3));

  /// Active order whose estimated date has gone by without a status update.
  bool overdueAt(DateTime now) => isActive && now.isAfter(eta);

  /// When the order first reached [s], or null if it hasn't.
  DateTime? reachedAt(OrderStatus s) =>
      history.where((e) => e.status == s).firstOrNull?.at;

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
        if (uid != null) 'uid': uid,
        if (email.isNotEmpty) 'email': email,
        'courier': courier,
        'tracking': tracking,
        'note': note,
        'history': [for (final e in history) e.toJson()],
      };

  factory Order.fromJson(Map<String, dynamic> j, Product? Function(String id) lookup) => Order(
        id: j['id'] as String,
        // A just-placed cloud order has no server time yet: show "now".
        createdAt: readDate(j['createdAt']) ?? DateTime.now(),
        items: [
          for (final i in (j['items'] as List).cast<Map>())
            OrderItem.fromJson(i.cast<String, dynamic>(), lookup),
        ],
        subtotal: (j['subtotal'] as num).toInt(),
        discount: (j['discount'] as num).toInt(),
        shipping: (j['shipping'] as num).toInt(),
        status: orderStatusFrom(j['status']) ?? OrderStatus.processing,
        address: Address.fromJson((j['address'] as Map).cast<String, dynamic>()),
        payment: j['payment'] as String,
        express: j['express'] as bool? ?? false,
        coupon: j['coupon'] as String?,
        uid: j['uid'] as String?,
        email: j['email'] as String? ?? '',
        courier: j['courier'] as String? ?? '',
        tracking: j['tracking'] as String? ?? '',
        note: j['note'] as String? ?? '',
        history: [
          for (final e in (j['history'] as List?) ?? const []) StatusEvent.tryFromJson(e),
        ].whereType<StatusEvent>().toList(),
      );

  Order copyWith({
    OrderStatus? status,
    String? courier,
    String? tracking,
    String? note,
    List<StatusEvent>? history,
  }) =>
      Order(
        id: id,
        createdAt: createdAt,
        items: items,
        subtotal: subtotal,
        discount: discount,
        shipping: shipping,
        status: status ?? this.status,
        address: address,
        payment: payment,
        express: express,
        coupon: coupon,
        uid: uid,
        email: email,
        courier: courier ?? this.courier,
        tracking: tracking ?? this.tracking,
        note: note ?? this.note,
        history: history ?? this.history,
      );

  /// This order moved to [s] at [at], with the change recorded in [history].
  Order withStatus(OrderStatus s, {DateTime? at, String note = ''}) => s == status
      ? this
      : copyWith(status: s, history: [...history, StatusEvent(s, at ?? DateTime.now(), note: note)]);
}
