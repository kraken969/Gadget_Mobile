import 'package:flutter/material.dart';

import '../../cloud.dart';
import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../typography.dart';
import '../../widgets/common.dart';
import '../../widgets/layout.dart';
import '../../widgets/pills.dart';
import '../orders.dart';
import 'admin_portal.dart' show adminError;

/// Orders filter on the admin Orders tab. Index 0 is "All", the rest follow
/// [OrderStatus].
const kOrderFilters = ['All', 'Processing', 'Shipped', 'Delivered', 'Cancelled'];

bool orderMatchesFilter(Order o, int filter) =>
    filter == 0 || o.status == OrderStatus.values[filter - 1];

/// Couriers offered as one-tap choices; any other name can be typed.
const kCouriers = ['Kerry Express', 'Flash Express', 'Thailand Post', 'J&T Express'];

/// The admin Orders tab: every customer's orders, live, with filters and
/// search by order number, name, email or phone.
class AdminOrdersTab extends StatefulWidget {
  const AdminOrdersTab({super.key, required this.orders, this.filter = 0, this.onFilter});

  /// Null while loading.
  final List<Order>? orders;
  final int filter;
  final ValueChanged<int>? onFilter;

  @override
  State<AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<AdminOrdersTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final list = widget.orders;
    if (list == null) return const Center(child: CircularProgressIndicator());
    final q = _search.text.trim().toLowerCase();
    final shown = list
        .where((o) => orderMatchesFilter(o, widget.filter))
        .where((o) =>
            q.isEmpty ||
            '${o.id} ${o.address.name} ${o.email} ${o.address.phone} ${o.tracking}'
                .toLowerCase()
                .contains(q))
        .toList();
    final labels = [
      for (var i = 0; i < kOrderFilters.length; i++)
        '${kOrderFilters[i]} (${list.where((o) => orderMatchesFilter(o, i)).length})',
    ];

    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
      AppTextField(
        controller: _search,
        label: 'Search order no., customer, phone or tracking',
        icon: Icons.search_rounded,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      ChipRow(labels: labels, selected: widget.filter, onSelect: (i) => widget.onFilter?.call(i)),
      const SizedBox(height: 12),
      if (list.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 40),
          child: EmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'No orders yet',
            body: 'Orders placed by signed-in customers appear here as they come in.',
          ),
        )
      else if (shown.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 40),
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Nothing here',
            body: 'No order matches this search and filter.',
          ),
        ),
      for (final o in shown)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AdminOrderRow(
            order: o,
            onTap: () => Navigator.of(context).push(constrainedRoute(
              OrderManager(orderId: o.id, orders: list),
              maxWidth: 1000,
            )),
          ),
        ),
      if (list.isNotEmpty)
        Text('Newest first. Changes you make reach the customer\'s app within seconds.',
            style: AppText.caption.copyWith(color: p.muted)),
    ]);
  }
}

/// One order in the admin list: number, customer, total, status and age.
class AdminOrderRow extends StatelessWidget {
  const AdminOrderRow({super.key, required this.order, required this.onTap});
  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final o = order;
    final overdue = o.overdueAt(DateTime.now());
    return Pressable(
      scale: 0.99,
      onTap: onTap,
      semanticLabel: 'Order ${o.id} from ${o.address.name}, ${o.status.label}, '
          '${baht(o.total)}. Manage',
      child: SurfaceCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: o.status.colorOf(p).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(o.status.icon, color: o.status.colorOf(p)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(o.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyStrong.copyWith(color: p.text)),
                ),
                if (o.express) ...[
                  const SizedBox(width: 8),
                  _Tag(text: 'Express', color: p.accent),
                ],
                if (overdue) ...[
                  const SizedBox(width: 8),
                  _Tag(text: 'Overdue', color: p.dangerText),
                ],
              ]),
              const SizedBox(height: 2),
              Text(
                '${o.address.name} · ${o.itemCount} item${o.itemCount == 1 ? '' : 's'} · '
                '${fmtDateTime(o.createdAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: p.muted),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(baht(o.total), style: AppText.bodyStrong.copyWith(color: p.text)),
            const SizedBox(height: 4),
            StatusPill(o.status),
          ]),
        ]),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text, style: AppText.caption.copyWith(color: color, fontWeight: kBold, fontSize: 11)),
      );
}

/// Manage one order: customer and items, then status, courier, tracking
/// number and a note the customer sees on their order page.
class OrderManager extends StatefulWidget {
  const OrderManager({super.key, required this.orderId, required this.orders});
  final String orderId;

  /// The list the portal had when this opened; used for the first frame.
  final List<Order> orders;

  @override
  State<OrderManager> createState() => _OrderManagerState();
}

class _OrderManagerState extends State<OrderManager> {
  late final CloudStore _cloud = AppScope.of(context).cloud;
  late final Order _order = widget.orders.firstWhere((o) => o.id == widget.orderId);
  late OrderStatus _status = _order.status;
  late final _courier = TextEditingController(text: _order.courier);
  late final _tracking = TextEditingController(text: _order.tracking);
  late final _note = TextEditingController(text: _order.note);
  final _message = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _courier.dispose();
    _tracking.dispose();
    _note.dispose();
    _message.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _status != _order.status ||
      _courier.text.trim() != _order.courier ||
      _tracking.text.trim() != _order.tracking ||
      _note.text.trim() != _order.note;

  /// Message suggested for a status change, so the customer gets a
  /// readable update without the admin typing one each time.
  String _suggested(OrderStatus s) => switch (s) {
        OrderStatus.processing => 'We are preparing your order.',
        OrderStatus.shipped => _courier.text.trim().isEmpty
            ? 'Your order is on its way.'
            : 'Handed to ${_courier.text.trim()}.',
        OrderStatus.delivered => 'Delivered. Enjoy your new device!',
        OrderStatus.cancelled => 'Your order was cancelled by the store.',
      };

  void _pickStatus(OrderStatus s) => setState(() {
        final wasSuggested =
            _message.text.isEmpty || _message.text == _suggested(_status);
        _status = s;
        if (wasSuggested) _message.text = s == _order.status ? '' : _suggested(s);
      });

  Future<void> _save() async {
    if (_status == OrderStatus.shipped && _tracking.text.trim().isEmpty) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No tracking number'),
          content: const Text('Mark as shipped without a tracking number? '
              'The customer won\'t be able to follow the parcel.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Add one')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ship anyway')),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await _cloud.updateOrder(
        _order,
        status: _status,
        courier: _courier.text,
        tracking: _tracking.text,
        note: _note.text,
        message: _message.text,
      );
      if (!mounted) return;
      toast(context, 'Order ${_order.id} updated');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      toast(context, adminError(e), icon: Icons.error_outline_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final o = _order;
    final a = o.address;

    final details = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Section(
        icon: Icons.person_outline_rounded,
        title: 'Customer',
        children: [
          Text(a.name, style: AppText.bodyStrong.copyWith(color: p.text)),
          if (o.email.isNotEmpty) SelectableText(o.email, style: TextStyle(color: p.muted)),
          SelectableText(a.phone, style: TextStyle(color: p.muted)),
          const SizedBox(height: 6),
          SelectableText(a.oneLine, style: const TextStyle(height: 1.35)),
        ],
      ),
      const SizedBox(height: 12),
      _Section(
        icon: Icons.shopping_bag_outlined,
        title: '${o.itemCount} item${o.itemCount == 1 ? '' : 's'}',
        children: [
          for (final i in o.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Expanded(
                  child: Text('${i.qty} × ${i.name} (${i.variantLabel})',
                      style: const TextStyle(height: 1.3)),
                ),
                const SizedBox(width: 8),
                Text(baht(i.total), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
          Text(
            '${o.payment} · ${o.express ? 'Express (next day)' : 'Standard (2–3 days)'}'
            '${o.coupon != null ? ' · Code ${o.coupon}' : ''}',
            style: AppText.caption.copyWith(color: p.muted),
          ),
        ],
      ),
      const SizedBox(height: 12),
      OrderSummary(subtotal: o.subtotal, discount: o.discount, shipping: o.shipping),
      const SizedBox(height: 12),
      _Section(
        icon: Icons.history_rounded,
        title: 'History',
        children: [
          _HistoryLine(status: OrderStatus.processing, at: o.createdAt, note: 'Order placed'),
          for (final e in o.history) _HistoryLine(status: e.status, at: e.at, note: e.note),
        ],
      ),
    ]);

    final form = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Section(
        icon: Icons.flag_outlined,
        title: 'Status',
        children: [
          ChipRow(
            labels: [for (final s in OrderStatus.values) s.label],
            selected: _status.index,
            onSelect: (i) => _pickStatus(OrderStatus.values[i]),
          ),
          if (_status != o.status) ...[
            const SizedBox(height: 12),
            AppTextField(
              controller: _message,
              label: 'Update message for the customer (optional)',
              icon: Icons.chat_bubble_outline_rounded,
              maxLines: 2,
            ),
          ],
        ],
      ),
      const SizedBox(height: 12),
      _Section(
        icon: Icons.local_shipping_outlined,
        title: 'Shipment',
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in kCouriers)
              FilterPill(
                label: c,
                selected: _courier.text.trim() == c,
                onTap: () => setState(() => _courier.text = c),
              ),
          ]),
          const SizedBox(height: 12),
          AppTextField(
            controller: _courier,
            label: 'Courier',
            icon: Icons.local_shipping_outlined,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _tracking,
            label: 'Tracking number',
            icon: Icons.qr_code_rounded,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _note,
            label: 'Note shown on the customer\'s order',
            icon: Icons.sticky_note_2_outlined,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        label: _dirty ? 'Save and notify customer' : 'No changes',
        icon: Icons.check_rounded,
        height: 52,
        loading: _saving,
        onTap: _dirty && !_saving ? _save : null,
      ),
      const SizedBox(height: 8),
      Text(
        'The customer sees the new status, courier, tracking number and note in '
        'My orders straight away. No email or SMS is sent.',
        style: AppText.caption.copyWith(color: p.muted),
      ),
    ]);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: PageTitleBar(title: 'Order ${o.id}', trailing: StatusPill(o.status)),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => c.maxWidth >= 860
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: details),
                        const SizedBox(width: 16),
                        Expanded(child: form),
                      ]),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      children: [form, const SizedBox(height: 16), details],
                    ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.children});
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 20, color: p.accent),
          const SizedBox(width: 10),
          Text(title, style: AppText.bodyStrong.copyWith(color: p.text)),
        ]),
        const SizedBox(height: 12),
        ...children,
      ]),
    );
  }
}

class _HistoryLine extends StatelessWidget {
  const _HistoryLine({required this.status, required this.at, required this.note});
  final OrderStatus status;
  final DateTime at;
  final String note;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(status.icon, size: 18, color: status.colorOf(p)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${status.label} · ${fmtDateTime(at)}',
                style: AppText.caption.copyWith(color: p.muted, fontWeight: kBold)),
            if (note.isNotEmpty) Text(note, style: const TextStyle(height: 1.35)),
          ]),
        ),
      ]),
    );
  }
}
