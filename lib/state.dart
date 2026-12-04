import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth.dart';
import 'cloud.dart';
import 'data.dart';
import 'models.dart';
import 'pricing.dart';

/// App-wide state using fine-grained [ValueNotifier]s, so only the widgets
/// that care about a change rebuild (heart icon, cart badge, etc.).
///
/// Shopper data (cart, wishlist, addresses, orders, recently viewed) is saved
/// on the device per account: signed-in users get their own storage scope
/// keyed by uid, everyone else shares the "guest" scope. Signing in or out
/// swaps the scope, so one person never sees another person's addresses.
/// The theme is a device setting and is shared.
class AppState {
  AppState({AuthService? auth}) : auth = auth ?? AuthService();

  /// Firestore: live catalogue, banners and the admin portal.
  late final CloudStore cloud = CloudStore(auth);

  final cart = ValueNotifier<List<CartLine>>(const []);
  final favorites = ValueNotifier<Set<String>>(const {});
  final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
  final tab = ValueNotifier<int>(0);

  /// Wide-screen side rail: false = icons only, true = full panel with labels.
  /// A device setting, like the theme.
  final railExpanded = ValueNotifier<bool>(false);
  final coupon = ValueNotifier<String?>(null);
  final orders = ValueNotifier<List<Order>>(const []);
  final addresses = ValueNotifier<List<Address>>(const []);
  final recent = ValueNotifier<List<String>>(const []);
  final AuthService auth;

  /// True when orders must be placed from an account: with Firebase every
  /// order is saved online so the store can track it. Guests can still
  /// browse, keep a cart and save favourites.
  bool get signInToOrder => auth.available;

  int _lastPaymentMethod = 0;

  /// Payment method index used last, pre-selected on the next checkout.
  int get lastPaymentMethod => _lastPaymentMethod;
  set lastPaymentMethod(int v) {
    if (v == _lastPaymentMethod) return;
    _lastPaymentMethod = v;
    _scheduleSave();
  }

  int _orderSeq = 24100;

  // ───────────────────────── Persistence ─────────────────────────
  SharedPreferences? _prefs;
  Timer? _saveTimer;
  bool _restoring = false;
  bool _loaded = false;
  String? _uid;
  String _scope = _scopeFor(null);

  static String _scopeFor(String? uid) => uid == null ? 'guest' : 'user.$uid';

  /// Storage scope currently in use ("guest" or "user.<uid>"). For tests.
  String get storageScope => _scope;

  /// Restores saved data and starts following sign-in changes. Never throws.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('Saved data unavailable, nothing will persist: $e');
    }
    final prefs = _prefs;
    if (prefs != null) {
      try {
        final t = prefs.getString('theme');
        if (t != null) {
          themeMode.value =
              ThemeMode.values.firstWhere((m) => m.name == t, orElse: () => themeMode.value);
        }
        railExpanded.value = prefs.getBool('railExpanded') ?? false;
      } catch (e) {
        debugPrint('Saved theme could not be read: $e');
      }
      await _migrateLegacy(prefs);
    }
    _uid = auth.user.value?.uid;
    _scope = _scopeFor(_uid);
    _restore();
    _followOrders();

    themeMode.addListener(_saveTheme);
    railExpanded.addListener(_saveRail);
    for (final n in <Listenable>[favorites, recent, orders, addresses, cart, coupon]) {
      n.addListener(_scheduleSave);
    }
    auth.user.addListener(_onUserChanged);
    catalog.addListener(_onCatalogChanged);
  }

  /// Keeps cart lines in step with the catalogue: new prices and photos,
  /// quantities within stock, and products that were removed or sold out
  /// taken out.
  void _onCatalogChanged() {
    var changed = false;
    final lines = <CartLine>[];
    for (final l in cart.value) {
      final p = findProduct(l.product.id);
      if (p == null || p.stock <= 0) {
        changed = true;
        continue;
      }
      final v = l.variant.clamp(0, p.variants.length - 1);
      final q = l.qty.clamp(1, p.stock);
      if (!identical(p, l.product) || v != l.variant || q != l.qty) changed = true;
      lines.add(CartLine(p, v, q));
    }
    if (changed) cart.value = lines;
  }

  /// Writes pending changes now (call when the app goes to the background).
  Future<void> flush() async {
    if (_saveTimer?.isActive ?? false) await _save();
  }

  void dispose() {
    _saveTimer?.cancel();
    _orderSub?.cancel();
    auth.user.removeListener(_onUserChanged);
    themeMode.removeListener(_saveTheme);
    railExpanded.removeListener(_saveRail);
    catalog.removeListener(_onCatalogChanged);
    cloud.dispose();
    auth.dispose();
  }

  /// Reads one saved value of the current scope. A value that can't be
  /// decoded is copied to "<key>.corrupt" so a later save can't destroy it.
  T? _decode<T>(String name, T Function(Object? json) parse) {
    final prefs = _prefs;
    if (prefs == null) return null;
    final key = '$_scope.$name';
    String? raw;
    try {
      raw = prefs.getString(key);
      if (raw == null) return null;
      return parse(jsonDecode(raw));
    } catch (e) {
      debugPrint('Saved "$key" could not be read; a backup was kept. ($e)');
      if (raw != null) unawaited(prefs.setString('$key.corrupt', raw));
      return null;
    }
  }

  /// Replaces in-memory shopper data with what is saved for [_scope].
  void _restore() {
    _restoring = true;
    try {
      favorites.value = _decode<Set<String>>('favorites',
              (j) => (j as List).cast<String>().where(_known).toSet()) ??
          const <String>{};
      recent.value =
          _decode<List<String>>('recent', (j) => (j as List).cast<String>().where(_known).toList()) ??
              const [];
      addresses.value = _decode<List<Address>>(
              'addresses',
              (j) => [
                    for (final m in j as List) Address.fromJson((m as Map).cast<String, dynamic>()),
                  ]) ??
          const [];
      orders.value = _decode<List<Order>>(
              'orders',
              (j) => [
                    for (final m in j as List)
                      Order.fromJson((m as Map).cast<String, dynamic>(), findProduct),
                  ]) ??
          const [];
      cart.value = _decode<List<CartLine>>(
              'cart',
              (j) => [
                    for (final m in j as List)
                      CartLine.fromJson((m as Map).cast<String, dynamic>(), findProduct),
                  ].whereType<CartLine>().toList()) ??
          const [];
      coupon.value = _decode<String?>('coupon', (j) => couponByCode(j as String?)?.code);
      _lastPaymentMethod = _decode<int>('payment', (j) => (j as num).toInt()) ?? 0;
      _orderSeq = _decode<int>('orderSeq', (j) => (j as num).toInt()) ?? 24100;
    } finally {
      _restoring = false;
    }
  }

  bool _known(String id) => findProduct(id) != null;

  void _scheduleSave() {
    if (_restoring || !_loaded) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _save);
  }

  Future<void> _save() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    final p = _prefs;
    if (p == null) return;
    // Snapshot synchronously: the scope may change while we await below.
    final scope = _scope;
    final data = <String, Object?>{
      'favorites': favorites.value.toList(),
      'recent': recent.value,
      'addresses': [for (final a in addresses.value) a.toJson()],
      'orders': [for (final o in orders.value) o.toJson()],
      'cart': [for (final l in cart.value) l.toJson()],
      'coupon': coupon.value,
      'payment': _lastPaymentMethod,
      'orderSeq': _orderSeq,
    };
    try {
      // All writes start at once: each one updates the in-memory cache right
      // away, so switching accounts straight after can't read a half save.
      await Future.wait([
        for (final e in data.entries) p.setString('$scope.${e.key}', jsonEncode(e.value)),
      ]);
    } catch (e) {
      debugPrint('Could not save: $e');
    }
  }

  void _saveTheme() {
    final p = _prefs;
    if (p == null) return;
    unawaited(p.setString('theme', themeMode.value.name).catchError((Object e) {
      debugPrint('Could not save theme: $e');
      return false;
    }));
  }

  void _saveRail() {
    final p = _prefs;
    if (p == null) return;
    unawaited(p.setBool('railExpanded', railExpanded.value).catchError((Object e) {
      debugPrint('Could not save the sidebar setting: $e');
      return false;
    }));
  }

  void _onUserChanged() {
    final uid = auth.user.value?.uid;
    if (uid == _uid) return;
    final signingIn = _uid == null && uid != null;

    // A guest who signs in keeps the cart and hearts they just collected.
    final carryCart = signingIn ? cart.value : const <CartLine>[];
    final carryFavs = signingIn ? favorites.value : const <String>{};
    if (signingIn) {
      _restoring = true;
      cart.value = const [];
      coupon.value = null;
      _restoring = false;
    }

    // Save the outgoing scope (snapshot is taken before the switch).
    unawaited(_save());

    _uid = uid;
    _scope = _scopeFor(uid);
    _restore();
    _followOrders();

    for (final l in carryCart) {
      add(l.product, l.variant, qty: l.qty);
    }
    if (carryFavs.isNotEmpty) favorites.value = {...favorites.value, ...carryFavs};
  }

  /// One-time move of pre-v2 saves (unscoped keys) into the guest scope.
  /// Sample data the old version injected is dropped on the way.
  Future<void> _migrateLegacy(SharedPreferences prefs) async {
    try {
      if (prefs.getBool('storageV2') == true) return;
      const sampleOrders = {'GM-24101', 'GM-24102'};
      Future<void> put(String name, Object? json) =>
          prefs.setString('guest.$name', jsonEncode(json));

      final fav = prefs.get('favorites');
      if (fav is List) await put('favorites', fav.cast<String>());
      final rec = prefs.get('recent');
      if (rec is List) await put('recent', rec.cast<String>());
      final adr = prefs.get('addresses');
      if (adr is String) {
        await put('addresses',
            (jsonDecode(adr) as List).where((m) => (m as Map)['id'] != 'a-sample').toList());
      }
      final ord = prefs.get('orders');
      if (ord is String) {
        await put('orders', (jsonDecode(ord) as List)
            .where((m) => !sampleOrders.contains((m as Map)['id']))
            .toList());
      }
      final pay = prefs.get('payment');
      if (pay is int) await put('payment', pay);
      final seq = prefs.get('orderSeq');
      if (seq is int) await put('orderSeq', seq);

      for (final k in ['favorites', 'recent', 'addresses', 'orders', 'payment', 'orderSeq']) {
        await prefs.remove(k);
      }
      await prefs.setBool('storageV2', true);
    } catch (e) {
      // Old keys are left untouched, so nothing is lost; we retry next launch.
      debugPrint('Could not migrate saved data: $e');
    }
  }

  /// Remembers the last few products the shopper opened (newest first).
  void markViewed(String id) {
    if (recent.value.isNotEmpty && recent.value.first == id) return;
    final list = [id, ...recent.value.where((x) => x != id)];
    recent.value = list.take(8).toList();
  }

  // ───────────────────────── Cart ─────────────────────────
  int get cartCount => cart.value.fold(0, (s, l) => s + l.qty);
  int get subtotal => cart.value.fold(0, (s, l) => s + l.total);

  void add(Product p, int variant, {int qty = 1}) {
    if (p.stock <= 0) return;
    final v = variant.clamp(0, p.variants.length - 1);
    final lines = [...cart.value];
    final i = lines.indexWhere((l) => l.product.id == p.id && l.variant == v);
    if (i >= 0) {
      lines[i] = lines[i].withQty((lines[i].qty + qty).clamp(1, p.stock));
    } else {
      lines.add(CartLine(p, v, qty.clamp(1, p.stock)));
    }
    cart.value = lines;
  }

  void setQty(CartLine line, int qty) {
    if (qty <= 0) {
      remove(line);
      return;
    }
    cart.value = [
      for (final l in cart.value)
        if (l.key == line.key) l.withQty(qty.clamp(1, l.product.stock)) else l,
    ];
  }

  /// Removes [line] and returns the index it had, so [restore] can undo it.
  int remove(CartLine line) {
    final i = cart.value.indexWhere((l) => l.key == line.key);
    cart.value = cart.value.where((l) => l.key != line.key).toList();
    return i;
  }

  /// Puts a removed line back at [index] with its original quantity.
  void restore(CartLine line, int index) {
    if (cart.value.any((l) => l.key == line.key)) return;
    final lines = [...cart.value];
    lines.insert(index.clamp(0, lines.length), line);
    cart.value = lines;
  }

  void clearCart() {
    cart.value = const [];
    coupon.value = null;
  }

  // ───────────────────────── Coupons ─────────────────────────
  Coupon? get appliedCoupon => couponByCode(coupon.value);

  /// Discount the applied code gives the current cart.
  int get discount => discountFor(coupon.value, subtotal);

  /// Why the applied code isn't giving a discount right now, or null.
  String? get couponProblem => appliedCoupon?.problemFor(subtotal);

  /// Returns an error message, or null when the code was applied.
  String? applyCoupon(String raw) {
    final c = couponByCode(raw);
    if (c == null) return 'This code is not valid';
    final problem = c.problemFor(subtotal);
    if (problem != null) return problem;
    coupon.value = c.code;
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

  void toggleRail() => railExpanded.value = !railExpanded.value;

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
  /// Discount a checkout would get. "Buy now" ([fromCart] false) never uses
  /// the cart's promo code.
  int checkoutDiscount(int subtotal, {required bool fromCart}) =>
      fromCart ? discountFor(coupon.value, subtotal) : 0;

  StreamSubscription<List<Order>>? _orderSub;

  /// Signed in with Firebase: orders come live from Firestore, so status,
  /// courier and tracking changes made in the admin portal show up straight
  /// away. Orders made earlier without Firebase (no uid) are kept alongside.
  void _followOrders() {
    _orderSub?.cancel();
    _orderSub = null;
    final uid = _uid;
    if (uid == null || !cloud.available) return;
    _orderSub = cloud.watchMyOrders(uid).listen(
      (list) {
        if (_uid != uid) return; // account changed while this was in flight
        orders.value = [...list, ...orders.value.where((o) => !o.tracked)];
      },
      onError: (Object e) => debugPrint('Orders unavailable: $e'),
    );
  }

  /// Places an order for the cart, or for just [lines] ("Buy now") — in that
  /// case the cart and its promo code are left untouched.
  ///
  /// With Firebase the order is saved to Firestore under the signed-in
  /// account (required) and this waits until the server accepts it; it
  /// throws [OrderException] with a message to show if it can't.
  /// Without Firebase it is kept on this device only.
  ///
  /// Demo only: no payment is taken.
  Future<Order> placeOrder({
    required Address address,
    required String payment,
    required bool express,
    List<CartLine>? lines,
  }) async {
    final fromCart = lines == null;
    final src = lines ?? cart.value;
    if (src.isEmpty) throw StateError('Cannot place an empty order');
    final user = auth.user.value;
    final online = cloud.available;
    if (online && user == null) {
      throw const OrderException('Please sign in to place your order.');
    }
    if (online && src.length > kMaxOrderLines) {
      throw const OrderException('An order can have up to $kMaxOrderLines different items. '
          'Remove a few and order them separately.');
    }
    if (online && !catalog.fromCloud) {
      throw const OrderException(
          'Ordering opens once the store\'s products are set up in the admin portal.');
    }
    final sub = src.fold<int>(0, (t, l) => t + l.total);
    final disc = checkoutDiscount(sub, fromCart: fromCart);
    final order = Order(
      id: online ? newOrderId() : _nextOrderId(),
      createdAt: DateTime.now(),
      items: [for (final l in src) OrderItem.fromLine(l)],
      subtotal: sub,
      discount: disc,
      shipping: shippingFor(express: express),
      status: OrderStatus.processing,
      address: address,
      payment: payment,
      express: express,
      coupon: disc > 0 ? coupon.value : null,
      uid: online ? user!.uid : null,
      email: online ? (user!.email ?? '') : '',
    );
    if (online) {
      try {
        await cloud.placeOrder(order);
      } on TimeoutException {
        throw const OrderException('The store didn\'t answer in time. It may still go through: '
            'check My orders before trying again.');
      } catch (e) {
        debugPrint('Order refused: $e');
        final refused = e.toString().contains('permission-denied');
        throw OrderException(refused
            ? 'The store refused this order. Prices or stock may have just changed: '
                'refresh your cart and try again.'
            : 'Couldn\'t place the order. Check your connection and try again.');
      }
      // The live list may already hold it; add it now in case it doesn't.
      if (!orders.value.any((o) => o.id == order.id)) {
        orders.value = [order, ...orders.value];
      }
    } else {
      orders.value = [order, ...orders.value];
    }
    if (fromCart) clearCart();
    return order;
  }

  String _nextOrderId() {
    String id;
    do {
      id = 'GM-${++_orderSeq}';
    } while (orders.value.any((o) => o.id == id));
    return id;
  }

  /// Cancels an order that hasn't shipped. Tracked orders are cancelled in
  /// Firestore (the live list then updates); throws [OrderException] on failure.
  Future<void> cancelOrder(String id) async {
    final o = orders.value.where((x) => x.id == id).firstOrNull;
    if (o == null || o.status != OrderStatus.processing) return;
    if (o.tracked && cloud.available) {
      try {
        await cloud.cancelOrder(o);
      } catch (e) {
        debugPrint('Cancel refused: $e');
        throw const OrderException(
            'Couldn\'t cancel. The store may have already shipped it.');
      }
    }
    orders.value = [
      for (final x in orders.value)
        if (x.id == id && x.status == OrderStatus.processing)
          x.withStatus(OrderStatus.cancelled, note: 'Cancelled by customer')
        else
          x,
    ];
  }

  /// Adds the order's items back to the cart. Returns how many lines could be
  /// added (products that were removed or sold out are skipped).
  int reorder(Order o) {
    var added = 0;
    for (final i in o.items) {
      final p = i.product;
      if (p == null || p.stock <= 0) continue;
      final v = p.variants.indexWhere((x) => x.label == i.variantLabel);
      add(p, v < 0 ? 0 : v, qty: i.qty);
      added++;
    }
    return added;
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

/// Most different products (cart lines) in one online order. The Firestore
/// rules check each line's price and can look up at most 10 products.
const int kMaxOrderLines = 10;

/// A problem placing or changing an order, with a message for the shopper.
class OrderException implements Exception {
  const OrderException(this.message);
  final String message;

  @override
  String toString() => message;
}
