import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';
import '../widgets/product_art.dart';
import '../widgets/pills.dart';

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.processing => 'Processing',
        OrderStatus.shipped => 'Shipped',
        OrderStatus.delivered => 'Delivered',
        OrderStatus.cancelled => 'Cancelled',
      };

  /// Readable status colour for text and icons in the current theme.
  Color colorOf(Palette p) => switch (this) {
        OrderStatus.processing => p.warningText,
        OrderStatus.shipped => p.infoText,
        OrderStatus.delivered => p.successText,
        OrderStatus.cancelled => p.dangerText,
      };

  IconData get icon => switch (this) {
        OrderStatus.processing => Icons.inventory_2_rounded,
        OrderStatus.shipped => Icons.local_shipping_rounded,
        OrderStatus.delivered => Icons.check_circle_rounded,
        OrderStatus.cancelled => Icons.cancel_rounded,
      };
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final c = status.colorOf(context.pal);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(status.icon, size: 14, color: c),
        const SizedBox(width: 5),
        Text(status.label,
            style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12)),
      ]),
    );
  }
}

void openOrders(BuildContext context) =>
    Navigator.of(context).push(constrainedRoute<void>(const OrdersScreen(), maxWidth: 760));

void openOrder(BuildContext context, String id) => Navigator.of(context)
    .push(constrainedRoute<void>(OrderDetailScreen(orderId: id), maxWidth: 760));

// ───────────────────────── List ─────────────────────────

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  int _filter = 0;

  bool _match(Order o) => switch (_filter) {
        1 => o.isActive,
        2 => o.status == OrderStatus.delivered,
        3 => o.status == OrderStatus.cancelled,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: const PageTitleBar(title: 'My orders'),
          ),
          Expanded(
            child: ValueListenableBuilder<List<Order>>(
              valueListenable: s.orders,
              builder: (_, all, __) {
                int count(bool Function(Order) f) => all.where(f).length;
                final list = all.where(_match).toList();
                return Column(children: [
                  ChipRow(
                    labels: [
                      'All (${all.length})',
                      'Active (${count((o) => o.isActive)})',
                      'Delivered (${count((o) => o.status == OrderStatus.delivered)})',
                      'Cancelled (${count((o) => o.status == OrderStatus.cancelled)})',
                    ],
                    selected: _filter,
                    onSelect: (i) => setState(() => _filter = i),
                  ),
                  Expanded(
                    child: list.isEmpty
                        ? EmptyState(
                            icon: Icons.receipt_long_rounded,
                            title: all.isEmpty ? 'No orders yet' : 'Nothing here',
                            body: all.isEmpty
                                ? 'When you place an order it will show up here.'
                                : 'No orders match this filter.',
                            action: PrimaryButton(
                              label: 'Start shopping',
                              onTap: () {
                                s.tab.value = 0;
                                Navigator.of(context).popUntil((r) => r.isFirst);
                              },
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: list.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (_, i) => FadeSlideIn(
                              key: ValueKey(list[i].id),
                              index: i,
                              child: _OrderCard(order: list[i]),
                            ),
                          ),
                  ),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final shown = order.items.take(2).toList(); // 2 + "+N" tile always fits a 360px phone
    final extra = order.items.length - shown.length;
    final progress = switch (order.status) {
      OrderStatus.processing => 0.34,
      OrderStatus.shipped => 0.67,
      _ => 1.0,
    };
    final c = order.status.colorOf(p);
    final overdue = order.overdueAt(DateTime.now());
    return Pressable(
      scale: 0.985,
      semanticLabel: 'Order ${order.id}, ${order.status.label}, '
          '${order.itemCount} item${order.itemCount == 1 ? '' : 's'}, total ${baht(order.total)}. Open details',
      onTap: () => openOrder(context, order.id),
      child: SurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(order.id,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            StatusPill(order.status),
          ]),
          const SizedBox(height: 4),
          Text('${fmtDate(order.createdAt)} · ${order.itemCount} item${order.itemCount == 1 ? '' : 's'}',
              style: TextStyle(color: p.muted, fontSize: 13)),
          const SizedBox(height: 14),
          Row(children: [
            for (final i in shown)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 58, height: 58, child: OrderItemThumb(item: i)),
                ),
              ),
            if (extra > 0)
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surface2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Text('+$extra', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Total', style: TextStyle(color: p.muted, fontSize: 12)),
              Text(baht(order.total),
                  style: TextStyle(color: p.accent, fontWeight: FontWeight.w800, fontSize: 18)),
            ]),
          ]),
          if (order.isActive) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: p.surface2,
                valueColor: AlwaysStoppedAnimation(c),
              ),
            ),
            const SizedBox(height: 8),
            Text(overdue ? 'Awaiting a delivery update' : 'Arriving by ${fmtDate(order.eta)}',
                style: AppText.caption.copyWith(color: p.muted)),
          ],
        ]),
      ),
    );
  }
}

// ───────────────────────── Detail ─────────────────────────

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ValueListenableBuilder<List<Order>>(
          valueListenable: s.orders,
          builder: (context, all, _) {
            final o = all.where((x) => x.id == orderId).firstOrNull;
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: PageTitleBar(
                  title: o == null ? 'Order' : 'Order ${o.id}',
                  trailing: o == null ? null : StatusPill(o.status),
                ),
              ),
              Expanded(
                child: o == null
                    ? const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Order not found',
                        body: 'This order is no longer available.')
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _DemoNote(tracked: o.tracked),
                          const SizedBox(height: 14),
                          _TimelineCard(order: o),
                          if (o.courier.isNotEmpty || o.tracking.isNotEmpty || o.note.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _ShipmentCard(order: o),
                          ],
                          if (o.history.any((e) => e.note.isNotEmpty)) ...[
                            const SizedBox(height: 14),
                            _UpdatesCard(order: o),
                          ],
                          const SizedBox(height: 14),
                          _ItemsCard(order: o),
                          const SizedBox(height: 14),
                          _InfoCard(
                            icon: Icons.location_on_rounded,
                            title: 'Delivery address',
                            lines: [
                              '${o.address.name} · ${o.address.phone}',
                              o.address.oneLine,
                            ],
                          ),
                          const SizedBox(height: 14),
                          _InfoCard(
                            icon: Icons.payments_rounded,
                            title: 'Payment & delivery',
                            lines: [
                              o.payment,
                              o.express ? 'Express delivery (next day)' : 'Standard delivery (2–3 days)',
                            ],
                          ),
                          const SizedBox(height: 14),
                          OrderSummary(
                              subtotal: o.subtotal, discount: o.discount, shipping: o.shipping),
                          const SizedBox(height: 18),
                          PrimaryButton(
                            label: 'Buy again',
                            icon: Icons.replay_rounded,
                            height: 52,
                            onTap: () {
                              final added = s.reorder(o);
                              if (added == 0) {
                                toast(context, 'These items are no longer available',
                                    icon: Icons.info_outline_rounded);
                                return;
                              }
                              s.tab.value = 3;
                              Navigator.of(context).popUntil((r) => r.isFirst);
                            },
                          ),
                          if (o.status == OrderStatus.processing) ...[
                            const SizedBox(height: 10),
                            PrimaryButton(
                              label: 'Cancel order',
                              filled: false,
                              height: 52,
                              onTap: () => _confirmCancel(context, s, o),
                            ),
                          ],
                          const SizedBox(height: 10),
                          PrimaryButton(
                            label: 'Need help?',
                            filled: false,
                            icon: Icons.support_agent_rounded,
                            height: 52,
                            onTap: () => toast(context, 'Support chat coming soon',
                                icon: Icons.support_agent_rounded),
                          ),
                        ],
                      ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, AppState s, Order o) async {
    final p = context.pal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Cancel this order?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Order ${o.id} will be cancelled. This can\'t be undone.',
            style: TextStyle(color: p.muted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Keep order', style: TextStyle(color: p.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cancel order', style: TextStyle(color: Color(0xFFEF4444)))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await s.cancelOrder(o.id);
      if (context.mounted) toast(context, 'Order cancelled', icon: Icons.cancel_rounded);
    } on OrderException catch (e) {
      if (context.mounted) toast(context, e.message, icon: Icons.error_outline_rounded);
    }
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (order.status == OrderStatus.cancelled) {
      return SurfaceCard(
        child: Row(children: [
          Icon(Icons.cancel_rounded, color: p.dangerText, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
                switch (order.reachedAt(OrderStatus.cancelled)) {
                  final at? => 'This order was cancelled on ${fmtDateTime(at)}.',
                  null => 'This order was cancelled.',
                },
                style: TextStyle(color: p.muted, height: 1.4)),
          ),
        ]),
      );
    }
    final current = switch (order.status) {
      OrderStatus.processing => 1,
      OrderStatus.shipped => 2,
      _ => 4, // delivered: every step is done
    };
    final shippedAt = order.reachedAt(OrderStatus.shipped);
    final deliveredAt = order.reachedAt(OrderStatus.delivered);
    final steps = [
      ('Order placed', order.tracked ? fmtDateTime(order.createdAt) : fmtDate(order.createdAt)),
      ('Processing', 'We are preparing your device'),
      (
        'Shipped',
        shippedAt != null
            ? [fmtDateTime(shippedAt), if (order.courier.isNotEmpty) order.courier].join(' · ')
            : 'On its way to you'
      ),
      (
        'Delivered',
        deliveredAt != null
            ? fmtDateTime(deliveredAt)
            : order.status == OrderStatus.delivered
                ? 'Delivered successfully'
                : order.overdueAt(DateTime.now())
                    ? 'Was estimated for ${fmtDate(order.eta)}'
                    : 'Estimated ${fmtDate(order.eta)}'
      ),
    ];
    return SurfaceCard(
      child: Column(children: [
        for (var i = 0; i < steps.length; i++)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              _Dot(done: i < current, active: i == current),
              if (i < steps.length - 1)
                Container(
                  width: 2,
                  height: 36,
                  color: i < current ? order.status.colorOf(p) : p.border,
                ),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(steps[i].$1,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: i <= current ? p.text : p.muted)),
                  const SizedBox(height: 2),
                  Text(steps[i].$2, style: TextStyle(color: p.muted, fontSize: 12.5)),
                ]),
              ),
            ),
          ]),
      ]),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.done, required this.active});
  final bool done, active;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final on = done || active;
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: done ? LinearGradient(colors: [p.accent, p.accent2]) : null,
        color: done ? null : (active ? p.accent.withValues(alpha: 0.2) : p.surface2),
        border: Border.all(color: on ? p.accent : p.border, width: active ? 2 : 1),
      ),
      child: done
          ? Icon(Icons.check_rounded, size: 15, color: p.onAccent)
          : active
              ? Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent),
                  ),
                )
              : null,
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SurfaceCard(
      child: Column(children: [
        for (var i = 0; i < order.items.length; i++) ...[
          if (i > 0) Divider(color: p.border, height: 24),
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                  width: 64, height: 64, child: OrderItemThumb(item: order.items[i])),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(order.items[i].name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, height: 1.25)),
                const SizedBox(height: 3),
                Text('${order.items[i].variantLabel} · Qty ${order.items[i].qty}',
                    style: TextStyle(color: p.muted, fontSize: 12.5)),
              ]),
            ),
            const SizedBox(width: 8),
            Text(baht(order.items[i].total),
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
        ],
      ]),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.lines});
  final IconData icon;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SurfaceCard(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: p.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(l, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35)),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// Product picture for an order line; a neutral tile when the product has
/// since been removed from the catalogue.
class OrderItemThumb extends StatelessWidget {
  const OrderItemThumb({super.key, required this.item});
  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    if (product != null) return ProductArt(product: product, decodeWidth: 256);
    final p = context.pal;
    return ColoredBox(
      color: p.surface2,
      child: Center(child: Icon(Icons.devices_other_rounded, color: p.muted)),
    );
  }
}

/// Explains, on every order page, what this demo store does and doesn't do.
class _DemoNote extends StatelessWidget {
  const _DemoNote({required this.tracked});
  final bool tracked;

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
        Icon(Icons.info_outline_rounded, size: 18, color: p.muted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            tracked
                ? 'Demo store: no payment was taken. Updates from the store appear here as soon as they are made.'
                : 'Demo store: no payment was taken. This order is saved on this device only, so its status is not updated.',
            style: AppText.caption.copyWith(color: p.muted),
          ),
        ),
      ]),
    );
  }
}

/// Courier, tracking number and the store's note, as set in the admin portal.
class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.local_shipping_rounded, color: p.accent),
          const SizedBox(width: 12),
          Text('Shipment',
              style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ]),
        if (order.courier.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(order.courier, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
        if (order.tracking.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: SelectableText(order.tracking,
                  style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            ),
            RoundIconButton(
              icon: Icons.copy_rounded,
              size: 36,
              semanticLabel: 'Copy tracking number',
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: order.tracking));
                if (context.mounted) {
                  toast(context, 'Tracking number copied', icon: Icons.check_rounded);
                }
              },
            ),
          ]),
        ],
        if (order.note.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.surface2,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: Text(order.note, style: const TextStyle(height: 1.4)),
          ),
        ],
      ]),
    );
  }
}

/// Status changes that came with a message, newest first.
class _UpdatesCard extends StatelessWidget {
  const _UpdatesCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final events = order.history.where((e) => e.note.isNotEmpty).toList().reversed.toList();
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Updates', style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
        for (final e in events) ...[
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(e.status.icon, size: 18, color: e.status.colorOf(p)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.note, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35)),
                const SizedBox(height: 2),
                Text('${e.status.label} · ${fmtDateTime(e.at)}',
                    style: TextStyle(color: p.muted, fontSize: 12)),
              ]),
            ),
          ]),
        ],
      ]),
    );
  }
}
