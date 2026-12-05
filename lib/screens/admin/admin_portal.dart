import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:flutter/material.dart';

import '../../cloud.dart';
import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../typography.dart';
import '../../widgets/common.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../../widgets/product_art.dart';
import 'banner_editor.dart';
import 'order_manager.dart';
import 'product_editor.dart';

/// Opens the admin portal (shown in Profile only to admins).
void openAdminPortal(BuildContext context) =>
    Navigator.of(context).push(constrainedRoute(const AdminPortal(), maxWidth: 1280));

/// Plain-language message for a failed admin action.
String adminError(Object e) {
  if (e is FirebaseException && e.code == 'permission-denied') {
    return 'This account isn’t allowed to do that. Check that it is listed in '
        'the admins collection in Firebase.';
  }
  return 'That didn’t work. Check your connection and try again.';
}

/// Stock at or below this (but above 0) counts as low.
const int kLowStock = 5;

enum _Status { live, low, out, hidden }

_Status _statusOf(Product p) {
  if (!p.active) return _Status.hidden;
  if (p.stock == 0) return _Status.out;
  if (p.stock <= kLowStock) return _Status.low;
  return _Status.live;
}

extension on _Status {
  String get label => switch (this) {
        _Status.live => 'Live',
        _Status.low => 'Low stock',
        _Status.out => 'Out of stock',
        _Status.hidden => 'Hidden',
      };
  Color colorOf(Palette p) => switch (this) {
        _Status.live => p.successText,
        _Status.low => p.warningText,
        _Status.out => p.dangerText,
        _Status.hidden => p.muted,
      };
}

/// Products filter on the Products tab.
const _filters = ['All', 'Live', 'Low stock', 'Out of stock', 'Hidden'];

bool _matchesFilter(Product p, int filter) => switch (filter) {
      1 => p.active,
      2 => _statusOf(p) == _Status.low,
      3 => _statusOf(p) == _Status.out,
      4 => !p.active,
      _ => true,
    };

class AdminPortal extends StatefulWidget {
  const AdminPortal({super.key});

  @override
  State<AdminPortal> createState() => _AdminPortalState();
}

class _AdminPortalState extends State<AdminPortal> {
  late final CloudStore _cloud = AppScope.of(context).cloud;
  StreamSubscription<List<Product>>? _productSub;
  StreamSubscription<List<HeroBanner>>? _bannerSub;
  StreamSubscription<List<Order>>? _orderSub;

  /// Null while loading.
  List<Product>? _products;
  List<HeroBanner>? _banners;
  List<Order>? _orders;
  String? _error;

  int _tab = 0; // 0 overview, 1 orders, 2 products, 3 banners
  int _filter = 0;
  int _orderFilter = 0;
  final _search = TextEditingController();
  bool _importing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_productSub != null || !_cloud.available) return;
    // One live subscription each for the whole portal (a Firestore stream
    // can only be listened to once).
    _productSub = _cloud.watchAllProducts().listen(
      (list) => setState(() {
        _products = list..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        _error = null;
      }),
      onError: (Object e) => setState(() => _error = adminError(e)),
    );
    _bannerSub = _cloud.watchAllBanners().listen(
      (list) => setState(() => _banners = list),
      onError: (Object e) => setState(() => _error = adminError(e)),
    );
    _orderSub = _cloud.watchAllOrders().listen(
      (list) => setState(() => _orders = list),
      // Products load but orders don't: almost always rules published
      // before order tracking was added.
      onError: (Object e) => setState(() {
        _orders = const [];
        _error = e is FirebaseException && e.code == 'permission-denied'
            ? 'Orders can’t be loaded: Firebase is using older security rules. '
                'Publish the latest firestore.rules (Firestore → Rules), then reopen the portal.'
            : adminError(e);
      }),
    );
  }

  @override
  void dispose() {
    _productSub?.cancel();
    _bannerSub?.cancel();
    _orderSub?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    try {
      await action();
      if (mounted && done != null) toast(context, done);
    } catch (e) {
      if (mounted) toast(context, adminError(e), icon: Icons.error_outline_rounded);
    }
  }

  Future<void> _import() async {
    setState(() => _importing = true);
    try {
      final n = await _cloud.importSampleProducts();
      if (mounted) {
        toast(context, n == 0 ? 'All built-in products are already here' : 'Imported $n products');
      }
    } catch (e) {
      if (mounted) toast(context, adminError(e), icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _openEditor([Product? product]) {
    final taken = {for (final p in _products ?? const <Product>[]) p.id};
    Navigator.of(context).push(constrainedRoute(
      ProductEditor(product: product, takenIds: taken),
      maxWidth: 1100,
    ));
  }

  void _openBanner([HeroBanner? banner]) {
    final next = (_banners ?? const <HeroBanner>[])
        .fold<int>(0, (m, b) => b.order >= m ? b.order + 1 : m);
    Navigator.of(context).push(constrainedRoute(
      BannerEditor(banner: banner, nextOrder: next),
      maxWidth: 1100,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ValueListenableBuilder<bool>(
          valueListenable: _cloud.isAdmin,
          builder: (context, admin, _) {
            if (!admin) {
              return Column(children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: PageTitleBar(title: 'Admin portal'),
                ),
                const Expanded(
                  child: EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Admins only',
                    body: 'Sign in with an account that is listed in the admins '
                        'collection in Firebase.',
                  ),
                ),
              ]);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: PageTitleBar(
                  title: 'Admin portal',
                  trailing: _RoleBadge(color: p.accent),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ChipRow(
                  labels: [
                    'Overview',
                    switch (_orders?.where((o) => o.status == OrderStatus.processing).length ?? 0) {
                      0 => 'Orders',
                      final n => 'Orders ($n to ship)',
                    },
                    'Products',
                    'Banners',
                  ],
                  selected: _tab,
                  onSelect: (i) => setState(() => _tab = i),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _Notice(text: _error!, color: p.dangerText),
                ),
              Expanded(
                child: switch (_tab) {
                  0 => _overview(context),
                  1 => AdminOrdersTab(
                      orders: _orders,
                      filter: _orderFilter,
                      onFilter: (i) => setState(() => _orderFilter = i),
                    ),
                  2 => _productsTab(context),
                  _ => _bannersTab(context),
                },
              ),
            ]);
          },
        ),
      ),
    );
  }

  // ───────────────────────── Overview ─────────────────────────

  Widget _overview(BuildContext context) {
    final p = context.pal;
    final list = _products;
    if (list == null) return _loading();
    if (list.isEmpty) return _importPrompt();

    int count(_Status s) => list.where((x) => _statusOf(x) == s).length;
    final live = list.where((x) => x.active).length;
    final attention = list.where((x) => x.active && x.stock <= kLowStock).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));
    final units = list.where((x) => x.active).fold<int>(0, (t, x) => t + x.stock);

    void show(int filter) => setState(() {
          _tab = 2;
          _filter = filter;
        });
    void showOrders(OrderStatus s) => setState(() {
          _tab = 1;
          _orderFilter = s.index + 1;
        });
    final orders = _orders ?? const <Order>[];
    int orderCount(OrderStatus s) => orders.where((o) => o.status == s).length;
    final overdue = orders.where((o) => o.overdueAt(DateTime.now())).toList();

    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
      const SectionHeader(title: 'Orders'),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 12, children: [
        _StatCard(label: 'To ship', value: '${orderCount(OrderStatus.processing)}', icon: Icons.inventory_2_rounded, color: p.warningText, onTap: () => showOrders(OrderStatus.processing)),
        _StatCard(label: 'In transit', value: '${orderCount(OrderStatus.shipped)}', icon: Icons.local_shipping_rounded, color: p.infoText, onTap: () => showOrders(OrderStatus.shipped)),
        _StatCard(label: 'Delivered', value: '${orderCount(OrderStatus.delivered)}', icon: Icons.check_circle_rounded, color: p.successText, onTap: () => showOrders(OrderStatus.delivered)),
        _StatCard(label: 'Cancelled', value: '${orderCount(OrderStatus.cancelled)}', icon: Icons.cancel_rounded, color: p.dangerText, onTap: () => showOrders(OrderStatus.cancelled)),
      ]),
      if (overdue.isNotEmpty) ...[
        const SizedBox(height: 12),
        _Notice(
          text: '${overdue.length} active order${overdue.length == 1 ? ' is' : 's are'} past the '
              'estimated delivery date: ${overdue.take(3).map((o) => o.id).join(', ')}'
              '${overdue.length > 3 ? '…' : ''}',
          color: p.dangerText,
        ),
      ],
      const SizedBox(height: 24),
      const SectionHeader(title: 'Products'),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 12, children: [
        _StatCard(label: 'Products', value: '${list.length}', icon: Icons.inventory_2_outlined, color: p.accent, onTap: () => show(0)),
        _StatCard(label: 'Live', value: '$live', icon: Icons.visibility_outlined, color: p.successText, onTap: () => show(1)),
        _StatCard(label: 'Low stock', value: '${count(_Status.low)}', icon: Icons.trending_down_rounded, color: p.warningText, onTap: () => show(2)),
        _StatCard(label: 'Out of stock', value: '${count(_Status.out)}', icon: Icons.remove_shopping_cart_outlined, color: p.dangerText, onTap: () => show(3)),
        _StatCard(label: 'Hidden', value: '${count(_Status.hidden)}', icon: Icons.visibility_off_outlined, color: p.muted, onTap: () => show(4)),
        _StatCard(label: 'Units in stock', value: '$units', icon: Icons.warehouse_outlined, color: p.infoText),
      ]),
      const SizedBox(height: 24),
      SectionHeader(
        title: 'Needs attention',
        subtitle: attention.isEmpty
            ? 'Every live product has more than $kLowStock in stock'
            : 'Live products with $kLowStock or fewer left',
      ),
      const SizedBox(height: 12),
      for (final x in attention.take(12))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ProductRow(
            product: x,
            onEdit: () => _openEditor(x),
            onStock: (n) => _run(() => _cloud.setProductStock(x.id, n)),
            onActive: (v) => _run(() => _cloud.setProductActive(x.id, v)),
          ),
        ),
      const SizedBox(height: 16),
      _Notice(
        text: live == 0
            ? 'No product is live, so shoppers see the built-in catalogue.'
            : 'Shoppers see the $live live products here. Changes reach the app within seconds.',
        color: p.muted,
      ),
    ]);
  }

  Widget _importPrompt() => EmptyState(
        icon: Icons.cloud_upload_outlined,
        title: 'No products in Firebase yet',
        body: 'Shoppers see the 30 built-in products. Import them to manage '
            'stock, prices and visibility from here, then add your own. '
            'Customers can place orders once products are in Firebase.',
        action: PrimaryButton(
          label: 'Import built-in products',
          icon: Icons.download_rounded,
          loading: _importing,
          onTap: _importing ? null : _import,
        ),
      );

  Widget _loading() => const Center(child: CircularProgressIndicator());

  // ───────────────────────── Products ─────────────────────────

  Widget _productsTab(BuildContext context) {
    final list = _products;
    if (list == null) return _loading();
    if (list.isEmpty) return _importPrompt();
    final q = _search.text.trim().toLowerCase();
    final shown = list
        .where((x) => _matchesFilter(x, _filter))
        .where((x) => q.isEmpty || '${x.brand} ${x.name} ${x.id}'.toLowerCase().contains(q))
        .toList();
    final labels = [
      for (var i = 0; i < _filters.length; i++)
        '${_filters[i]} (${list.where((x) => _matchesFilter(x, i)).length})',
    ];

    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
      Row(children: [
        Expanded(
          child: AppTextField(
            controller: _search,
            label: 'Search products',
            icon: Icons.search_rounded,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 170,
          child: PrimaryButton(
            label: 'Add product',
            icon: Icons.add_rounded,
            onTap: () => _openEditor(),
          ),
        ),
      ]),
      const SizedBox(height: 12),
      ChipRow(labels: labels, selected: _filter, onSelect: (i) => setState(() => _filter = i)),
      const SizedBox(height: 12),
      if (shown.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 40),
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Nothing here',
            body: 'No product matches this search and filter.',
          ),
        ),
      for (final x in shown)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ProductRow(
            product: x,
            onEdit: () => _openEditor(x),
            onStock: (n) => _run(() => _cloud.setProductStock(x.id, n)),
            onActive: (v) => _run(
              () => _cloud.setProductActive(x.id, v),
              done: v ? '${x.name} is live' : '${x.name} is hidden',
            ),
          ),
        ),
    ]);
  }

  // ───────────────────────── Banners ─────────────────────────

  Widget _bannersTab(BuildContext context) {
    final p = context.pal;
    final list = _banners;
    if (list == null) return _loading();
    final anyLive = list.any((b) => b.active);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
      Row(children: [
        Expanded(
          child: Text(
            anyLive
                ? 'Live banners replace the built-in slides on Home, in this order.'
                : 'No banner is live, so Home shows the built-in slides.',
            style: AppText.caption.copyWith(color: p.muted),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 170,
          child: PrimaryButton(label: 'Add banner', icon: Icons.add_rounded, onTap: () => _openBanner()),
        ),
      ]),
      const SizedBox(height: 16),
      if (list.isEmpty)
        const EmptyState(
          icon: Icons.view_carousel_outlined,
          title: 'No banners yet',
          body: 'Add one to change the big slideshow at the top of Home.',
        ),
      for (final b in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SurfaceCard(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(height: 210, child: HeroBannerCard(banner: b)),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Text('Order ${b.order}', style: AppText.caption.copyWith(color: p.muted)),
                const Spacer(),
                Text(b.active ? 'Live' : 'Hidden',
                    style: AppText.caption.copyWith(
                        color: b.active ? p.successText : p.muted, fontWeight: kBold)),
                Switch(
                  value: b.active,
                  activeTrackColor: p.accent,
                  onChanged: (v) => _run(() => _cloud.setBannerActive(b.id, v)),
                ),
                RoundIconButton(
                  icon: Icons.edit_outlined,
                  semanticLabel: 'Edit banner',
                  onTap: () => _openBanner(b),
                ),
              ]),
            ]),
          ),
        ),
    ]);
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.admin_panel_settings_rounded, size: 16, color: color),
        const SizedBox(width: 6),
        Text('Admin', style: AppText.caption.copyWith(color: color, fontWeight: kBold)),
      ]),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface2,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: p.border),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: AppText.caption.copyWith(color: color))),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });
  final String label, value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      semanticLabel: '$label: $value',
      child: Container(
        width: 176,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: p.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(value, style: AppText.headline.copyWith(fontSize: 28, color: p.text)),
          Text(label, style: AppText.caption.copyWith(color: p.muted)),
        ]),
      ),
    );
  }
}

/// One product with its status, a stock stepper, a live switch and Edit.
class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.onEdit,
    required this.onStock,
    required this.onActive,
  });
  final Product product;
  final VoidCallback onEdit;
  final ValueChanged<int> onStock;
  final ValueChanged<bool> onActive;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final x = product;
    final status = _statusOf(x);
    final c = status.colorOf(p);

    final info = Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(width: 56, height: 56, child: ProductArt(product: x, decodeWidth: 256)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(x.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyStrong.copyWith(color: p.text)),
          const SizedBox(height: 2),
          Text('${x.brand} · ${x.category.singular} · ${baht(x.price)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: p.muted)),
        ]),
      ),
    ]);

    final controls = Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(status.label, style: AppText.caption.copyWith(color: c, fontWeight: kBold)),
      ),
      const SizedBox(width: 8),
      RoundIconButton(
        icon: Icons.remove_rounded,
        size: 32,
        semanticLabel: 'One less in stock',
        onTap: () {
          if (x.stock > 0) onStock(x.stock - 1);
        },
      ),
      SizedBox(
        width: 44,
        child: Text('${x.stock}',
            textAlign: TextAlign.center,
            semanticsLabel: '${x.stock} in stock',
            style: AppText.bodyStrong.copyWith(color: p.text)),
      ),
      RoundIconButton(
        icon: Icons.add_rounded,
        size: 32,
        semanticLabel: 'One more in stock',
        onTap: () => onStock(x.stock + 1),
      ),
      const SizedBox(width: 4),
      Tooltip(
        message: x.active ? 'Live: shoppers can see it' : 'Hidden from shoppers',
        child: Switch(
          value: x.active,
          activeTrackColor: p.accent,
          onChanged: onActive,
        ),
      ),
      RoundIconButton(icon: Icons.edit_outlined, semanticLabel: 'Edit ${x.name}', onTap: onEdit),
    ]);

    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, c) => c.maxWidth >= 720
            ? Row(children: [Expanded(child: info), const SizedBox(width: 12), controls])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                info,
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(fit: BoxFit.scaleDown, child: controls),
                ),
              ]),
      ),
    );
  }
}
