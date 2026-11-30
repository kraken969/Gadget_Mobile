import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';
import '../widgets/product_art.dart';
import 'addresses.dart';
import 'orders.dart';

/// Demo notice is hidden in release builds.
const bool kDemoCheckout = !kReleaseMode;

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.buyNow});

  /// When set, only this line is purchased and the cart is left untouched.
  final CartLine? buyNow;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const _methods = [
    (Icons.qr_code_2_rounded, 'PromptPay QR', 'Instant, no fees'),
    (Icons.credit_card_rounded, 'Credit / debit card', 'Visa, Mastercard, JCB'),
    (Icons.local_shipping_outlined, 'Cash on delivery', 'Pay when it arrives'),
  ];

  Address? _address;
  bool _express = false;
  int _method = 0;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_init) {
      _init = true;
      final s = AppScope.of(context);
      _address = s.defaultAddress;
      _method = s.lastPaymentMethod;
    }
  }

  Future<void> _pickAddress() async {
    final s = AppScope.of(context);
    if (s.addresses.value.isEmpty) {
      await Navigator.of(context)
          .push(constrainedRoute<void>(const AddressFormScreen(), maxWidth: 640));
      if (!mounted) return;
      setState(() => _address = s.defaultAddress);
      return;
    }
    final a = await Navigator.of(context).push(constrainedRoute<Address>(
        AddressesScreen(selectMode: true, selectedId: _address?.id),
        maxWidth: 760));
    if (!mounted) return;
    setState(() {
      if (a != null) {
        _address = a;
      } else {
        // Refresh in case the address was edited or removed.
        _address = s.addresses.value.where((x) => x.id == _address?.id).firstOrNull ??
            s.defaultAddress;
      }
    });
  }

  void _place(AppState s) {
    final order = s.placeOrder(
      address: _address!,
      payment: _methods[_method].$2,
      express: _express,
      lines: widget.buyNow == null ? null : [widget.buyNow!],
    );
    s.lastPaymentMethod = _method;
    Navigator.of(context).pushReplacement(
        constrainedRoute<void>(OrderSuccessScreen(order: order), maxWidth: 560));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([s.cart, s.coupon]),
          builder: (context, _) {
            final lines = widget.buyNow != null ? [widget.buyNow!] : s.cart.value;
            final count = lines.fold<int>(0, (t, l) => t + l.qty);
            final sub = lines.fold<int>(0, (t, l) => t + l.total);
            final disc = s.discountFor(sub);
            final ship = _express ? 150 : 0;
            final total = sub - disc + ship;
            final canPay = _address != null && lines.isNotEmpty;

            final sections = <Widget>[
              _Section(title: 'Delivery address', child: _addressTile(p)),
              _Section(
                title: 'Delivery option',
                child: Column(children: [
                  _OptionTile(
                    icon: Icons.local_shipping_outlined,
                    title: 'Standard',
                    subtitle: '2–3 business days',
                    trailing: 'Free',
                    selected: !_express,
                    onTap: () => setState(() => _express = false),
                  ),
                  const SizedBox(height: 10),
                  _OptionTile(
                    icon: Icons.bolt_rounded,
                    title: 'Express',
                    subtitle: 'Next business day',
                    trailing: baht(150),
                    selected: _express,
                    onTap: () => setState(() => _express = true),
                  ),
                ]),
              ),
              _Section(
                title: 'Payment method',
                child: Column(children: [
                  for (var i = 0; i < _methods.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _OptionTile(
                      icon: _methods[i].$1,
                      title: _methods[i].$2,
                      subtitle: _methods[i].$3,
                      selected: _method == i,
                      onTap: () => setState(() => _method = i),
                    ),
                  ],
                ]),
              ),
              _Section(
                title: 'Items ($count)',
                child: SurfaceCard(
                  child: Column(children: [
                    for (var i = 0; i < lines.length; i++) ...[
                      if (i > 0) Divider(color: p.border, height: 22),
                      Row(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                              width: 52, height: 52, child: ProductArt(product: lines[i].product, decodeWidth: 200)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(lines[i].product.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                                '${lines[i].product.variants[lines[i].variant].label} · Qty ${lines[i].qty}',
                                style: TextStyle(color: p.muted, fontSize: 12.5)),
                          ]),
                        ),
                        const SizedBox(width: 8),
                        Text(baht(lines[i].total),
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ],
                  ]),
                ),
              ),
            ];

            final summary = OrderSummary(subtotal: sub, discount: disc, shipping: ship);

            Widget payButton() => PrimaryButton(
                  label: 'Place order · ${baht(total)}',
                  icon: Icons.lock_rounded,
                  height: 54,
                  onTap: canPay ? () => _place(s) : null,
                );

            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(children: [
                  RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      semanticLabel: 'Back',
                      onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  const Text('Checkout',
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                ]),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  if (c.maxWidth >= 860) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: ListView(children: sections)),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 340,
                          child: ListView(children: [
                            summary,
                            const SizedBox(height: 16),
                            payButton(),
                            if (_address == null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text('Add a delivery address to continue.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: p.muted, fontSize: 12.5)),
                              ),
                          ]),
                        ),
                      ]),
                    );
                  }
                  return Column(children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [...sections, summary],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border(top: BorderSide(color: p.border)),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        // Pinned recap so people needn't scroll up to confirm.
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(children: [
                            for (final l in lines.take(3))
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SizedBox(
                                      width: 32,
                                      height: 32,
                                      child: ProductArt(product: l.product, decodeWidth: 100)),
                                ),
                              ),
                            if (lines.length > 3)
                              Text('+${lines.length - 3}',
                                  style: AppText.caption.copyWith(color: p.muted)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '$count ${count == 1 ? 'item' : 'items'}'
                                '${disc > 0 ? ' · saving ${baht(disc)}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption.copyWith(color: p.muted),
                              ),
                            ),
                            Text('Total ${baht(total)}', style: AppText.bodyStrong),
                          ]),
                        ),
                        payButton(),
                      ]),
                    ),
                  ]);
                }),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _addressTile(Palette p) {
    final a = _address;
    if (a == null) {
      return Pressable(
        onTap: _pickAddress,
        child: SurfaceCard(
          child: Row(children: [
            Icon(Icons.add_location_alt_rounded, color: p.accent),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Add delivery address',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ]),
        ),
      );
    }
    return Pressable(
      scale: 0.99,
      onTap: _pickAddress,
      child: SurfaceCard(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.location_on_rounded, color: p.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${a.label} · ${a.name}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(a.phone, style: TextStyle(color: p.muted, fontSize: 13)),
              const SizedBox(height: 4),
              Text(a.oneLine, style: TextStyle(color: p.muted, height: 1.4)),
            ]),
          ),
          Text('Change',
              style: TextStyle(color: p.accent, fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        child,
      ]),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailing,
  });
  final IconData icon;
  final String title, subtitle;
  final String? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      scale: 0.99,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected ? p.accent.withValues(alpha: 0.1) : p.surface,
          border: Border.all(color: selected ? p.accent : p.border, width: selected ? 1.6 : 1),
        ),
        child: Row(children: [
          Icon(icon, color: selected ? p.accent : p.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(subtitle, style: TextStyle(color: p.muted, fontSize: 12.5)),
            ]),
          ),
          if (trailing != null)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(trailing!,
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: trailing == 'Free' ? p.successText : p.text)),
            ),
          Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? p.accent : p.muted),
        ]),
      ),
    );
  }
}

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [p.accent, p.accent2]),
                    boxShadow: [BoxShadow(color: p.accent.withValues(alpha: 0.4), blurRadius: 30)],
                  ),
                  child: Icon(Icons.check_rounded, color: p.onAccent, size: 56),
                ),
              ),
              const SizedBox(height: 24),
              const Text('Order placed!',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Thanks for shopping with Gadget Mobile.',
                  textAlign: TextAlign.center, style: TextStyle(color: p.muted)),
              const SizedBox(height: 22),
              SurfaceCard(
                child: Column(children: [
                  _Row('Order number', order.id),
                  _Row('Total', baht(order.total)),
                  _Row('Estimated delivery', fmtDate(order.eta)),
                  _Row('Payment', order.payment),
                ]),
              ),
              // Shown only in debug/profile builds; set kDemoCheckout=false to hide
              // it everywhere once a real payment provider is wired in.
              if (kDemoCheckout) ...[
                const SizedBox(height: 8),
                Text('Demo checkout — no payment was taken.',
                    style: AppText.caption.copyWith(color: p.muted)),
              ],
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'Track order',
                icon: Icons.local_shipping_rounded,
                height: 54,
                onTap: () => Navigator.of(context).pushReplacement(constrainedRoute<void>(
                    OrderDetailScreen(orderId: order.id),
                    maxWidth: 760)),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Continue shopping',
                filled: false,
                height: 54,
                onTap: () {
                  s.tab.value = 0;
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.a, this.b);
  final String a, b;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Text(a, style: TextStyle(color: p.muted)),
        const Spacer(),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w800)),
      ]),
    );
  }
}
