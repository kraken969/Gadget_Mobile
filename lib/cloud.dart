import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth.dart';
import 'data.dart';
import 'models.dart';

/// Firestore: the live catalogue, home banners and the admin portal.
///
/// Collections (see firestore.rules):
///   products/{id}   shoppers read live ones; only admins write
///   banners/{id}    shoppers read live ones; only admins write
///   admins/{uid}    exists = that account is an admin (made in the console)
///
/// Without Firebase (not configured, Windows, offline first start) the app
/// keeps the built-in catalogue and banners, and the portal stays hidden.
class CloudStore {
  CloudStore(this.auth);

  final AuthService auth;

  /// True when the signed-in account has an admins/{uid} document.
  /// Only decides what the app shows: the security rules enforce access.
  final isAdmin = ValueNotifier<bool>(false);

  /// Live banners from Firestore, in display order. Empty = built-in ones.
  final banners = ValueNotifier<List<HeroBanner>>(const []);

  static const _cacheKey = 'catalogCache';

  bool get available => auth.available;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _products => _db.collection('products');
  CollectionReference<Map<String, dynamic>> get _banners => _db.collection('banners');

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _productSub, _bannerSub;
  SharedPreferences? _prefs;
  bool _started = false;

  /// Shows the last cloud catalogue straight away, then follows Firestore.
  /// Never throws.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs?.getString(_cacheKey);
      if (raw != null) {
        final list = _decodeProducts(jsonDecode(raw));
        if (list.isNotEmpty) catalog.replace(list, fromCloud: true);
      }
    } catch (e) {
      debugPrint('Catalogue cache unreadable: $e');
    }
    if (!available) return;

    // Shoppers may only read live products and banners, so the queries ask
    // for exactly those (Firestore refuses a query the rules don't allow).
    _productSub = _products.where('active', isEqualTo: true).snapshots().listen(
      (snap) {
        final list = [
          for (final d in snap.docs) Product.tryFromMap(d.id, d.data()),
        ].whereType<Product>().toList();
        catalog.replace(list, fromCloud: true);
        _saveCache(list);
      },
      onError: (Object e) => debugPrint('Products unavailable: $e'),
    );
    _bannerSub = _banners.where('active', isEqualTo: true).snapshots().listen(
      (snap) {
        final list = [
          for (final d in snap.docs) HeroBanner.tryFromMap(d.id, d.data()),
        ].whereType<HeroBanner>().toList()
          ..sort((a, b) => a.order.compareTo(b.order));
        banners.value = list;
      },
      onError: (Object e) => debugPrint('Banners unavailable: $e'),
    );

    auth.user.addListener(_checkAdmin);
    await _checkAdmin();
  }

  void dispose() {
    _productSub?.cancel();
    _bannerSub?.cancel();
    auth.user.removeListener(_checkAdmin);
  }

  List<Product> _decodeProducts(Object? json) => [
        for (final m in (json as List?) ?? const [])
          if (m is Map) Product.tryFromMap(m['id'] as String? ?? '', m.cast<String, dynamic>()),
      ].whereType<Product>().toList();

  void _saveCache(List<Product> list) {
    final p = _prefs;
    if (p == null) return;
    final json = jsonEncode([
      for (final x in list) {'id': x.id, ...x.toMap()},
    ]);
    unawaited(p.setString(_cacheKey, json).catchError((Object e) {
      debugPrint('Could not cache the catalogue: $e');
      return false;
    }));
  }

  Future<void> _checkAdmin() async {
    final uid = auth.user.value?.uid;
    if (uid == null || !available) {
      isAdmin.value = false;
      return;
    }
    try {
      final doc = await _db.collection('admins').doc(uid).get();
      // The account may have changed while we waited.
      if (auth.user.value?.uid == uid) isAdmin.value = doc.exists;
    } catch (e) {
      debugPrint('Admin check failed: $e');
      isAdmin.value = false;
    }
  }

  // ───────────────────────── Admin: products ─────────────────────────

  /// Every product, live and hidden, in no particular order. Admins only.
  Stream<List<Product>> watchAllProducts() => _products.snapshots().map((snap) => [
        for (final d in snap.docs) Product.tryFromMap(d.id, d.data()),
      ].whereType<Product>().toList());

  Future<void> saveProduct(Product p) =>
      _products.doc(p.id).set({...p.toMap(), 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> setProductActive(String id, bool active) =>
      _products.doc(id).update({'active': active, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> setProductStock(String id, int stock) => _products
      .doc(id)
      .update({'stock': stock.clamp(0, 100000), 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> deleteProduct(String id) => _products.doc(id).delete();

  /// Copies the built-in products (with their bundled photo paths) into
  /// Firestore, skipping ids that already exist. Returns how many it added.
  Future<int> importSampleProducts() async {
    final existing = (await _products.get()).docs.map((d) => d.id).toSet();
    final batch = _db.batch();
    var added = 0;
    for (final p in kSampleProducts) {
      if (existing.contains(p.id)) continue;
      batch.set(_products.doc(p.id), {
        ...p.toMap(),
        'photos': kProductImages[p.id] ?? const <String>[],
        'updatedAt': FieldValue.serverTimestamp(),
      });
      added++;
    }
    if (added > 0) await batch.commit();
    return added;
  }

  // ───────────────────────── Admin: banners ─────────────────────────

  Stream<List<HeroBanner>> watchAllBanners() => _banners.snapshots().map((snap) => [
        for (final d in snap.docs) HeroBanner.tryFromMap(d.id, d.data()),
      ].whereType<HeroBanner>().toList()
        ..sort((a, b) => a.order.compareTo(b.order)));

  /// Saves [b]; a new banner (empty id) gets a generated id.
  Future<void> saveBanner(HeroBanner b) {
    final ref = b.id.isEmpty ? _banners.doc() : _banners.doc(b.id);
    return ref.set({...b.toMap(), 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> setBannerActive(String id, bool active) =>
      _banners.doc(id).update({'active': active, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> deleteBanner(String id) => _banners.doc(id).delete();
}

/// Lower-case, dash-separated id from a product name: "Galaxy S26 Ultra" →
/// "galaxy-s26-ultra". [taken] ids get "-2", "-3" … added.
String slugFor(String text, Set<String> taken) {
  final base = text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final root = base.isEmpty ? 'product' : (base.length > 60 ? base.substring(0, 60) : base);
  var id = root;
  var n = 2;
  while (taken.contains(id)) {
    id = '$root-${n++}';
  }
  return id;
}
