import 'package:flutter/material.dart';

import '../models.dart';
import '../pricing.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';
import '../widgets/product_art.dart';
import 'auth.dart';
import 'checkout.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([s.cart, s.coupon]),
          builder: (context, _) {
            final lines = s.cart.value;
            final sub = s.subtotal;
            final disc = s.discount;

            Future<void> checkout() async {
              // With Firebase every order belongs to an account, so the store
              // can track it. Guests sign in here and keep their cart.
              if (s.signInToOrder && s.auth.user.value == null) {
                final ok = await openAuth(context, forCheckout: true);
                if (ok != true || !context.mounted) return;
              }
              if (!context.mounted) return;
              Navigator.of(context)
                  .push(constrainedRoute<void>(const CheckoutScreen(), maxWidth: 1000));
            }

            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Row(children: [
                  Semantics(
                    header: true,
                    child: Text('Your cart', style: AppText.headline),
                  ),
                  if (lines.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Text('${s.cartCount} item${s.cartCount == 1 ? '' : 's'}',
                        style: TextStyle(color: p.muted, fontWeight: FontWeight.w600)),
                  ],
                  const Spacer(),
                  if (lines.isNotEmpty)
                    Pressable(
                      onTap: () {
                        final saved = lines;
                        final code = s.coupon.value;
                        s.clearCart();
                        toast(context, 'Cart cleared',
                            icon: Icons.delete_outline_rounded,
                            actionLabel: 'Undo', onAction: () {
                          s.cart.value = saved;
                          s.coupon.value = code;
                        });
                      },
                      semanticLabel: 'Clear cart',
                      minSize: 48,
                      child: Text('Clear',
                          style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
                    ),
                ]),
              ),
              Expanded(
                child: lines.isEmpty
                    ? EmptyState(
                        icon: Icons.shopping_cart_outlined,
                        title: 'Your cart is empty',
                        body: 'Find your next laptop or phone and it will show up here.',
                        action: PrimaryButton(label: 'Start shopping', onTap: () => s.tab.value = 0),
                      )
                    : LayoutBuilder(builder: (context, c) {
                        final tiles = [
                          for (final l in lines)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _LineTile(line: l, state: s),
                            ),
                        ];
                        final summary = OrderSummary(subtotal: sub, discount: disc, shipping: 0);

                        // Wide: items on the left, sticky summary panel on the right.
                        if (c.maxWidth >= Breakpoints.twoPane) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Expanded(child: ListView(children: tiles)),
                              const SizedBox(width: 24),
                              SizedBox(
                                width: 360,
                                child: ListView(children: [
                                  _CouponBox(state: s),
                                  const SizedBox(height: 12),
                                  summary,
                                  const SizedBox(height: 16),
                                  PrimaryButton(
                                      label: 'Checkout',
                                      icon: Icons.lock_rounded,
                                      height: 54,
                                      onTap: checkout),
                                ]),
                              ),
                            ]),
                          );
                        }

                        return Column(children: [
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              children: [
                                ...tiles,
                                _CouponBox(state: s),
                                const SizedBox(height: 12),
                                summary,
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                            decoration: BoxDecoration(
                              color: p.surface,
                              border: Border(top: BorderSide(color: p.border)),
                            ),
                            child: Row(children: [
                              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Total', style: TextStyle(color: p.muted, fontSize: 12)),
                                Text(baht(sub - disc),
                                    style: const TextStyle(
                                        fontSize: 22, fontWeight: FontWeight.w800)),
                              ]),
                              const SizedBox(width: 20),
                              Expanded(
                                child: PrimaryButton(
                                  label: 'Checkout',
                                  icon: Icons.lock_rounded,
                                  onTap: checkout,
                                ),
                              ),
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
}

class _LineTile extends StatelessWidget {
  const _LineTile({required this.line, required this.state});
  final CartLine line;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final pr = line.product;
    return Dismissible(
      key: ValueKey(line.key),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        final index = state.remove(line);
        toast(
          context,
          'Removed from cart',
          icon: Icons.delete_outline_rounded,
          actionLabel: 'Undo',
          onAction: () => state.restore(line, index),
        );
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: p.danger,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(width: 96, height: 96, child: ProductArt(product: pr, decodeWidth: 300)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(pr.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, height: 1.25)),
              const SizedBox(height: 3),
              Text(pr.variants[line.variant].label,
                  style: TextStyle(color: p.muted, fontSize: 12.5)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(baht(line.total),
                          style: TextStyle(
                              color: p.accent, fontWeight: FontWeight.w800, fontSize: 17)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Stepper(
                  qty: line.qty,
                  removeMode: line.qty <= 1,
                  productName: pr.title,
                  onMinus: () {
                    if (line.qty <= 1) {
                      final index = state.remove(line);
                      toast(
                        context,
                        'Removed from cart',
                        icon: Icons.delete_outline_rounded,
                        actionLabel: 'Undo',
                        onAction: () => state.restore(line, index),
                      );
                    } else {
                      state.setQty(line, line.qty - 1);
                    }
                  },
                  onPlus: line.qty >= pr.stock ? null : () => state.setQty(line, line.qty + 1),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.qty,
    required this.onMinus,
    required this.onPlus,
    required this.removeMode,
    required this.productName,
  });
  final int qty;
  final VoidCallback onMinus;
  final VoidCallback? onPlus;
  final bool removeMode;
  final String productName;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    // 30px visual, 48px hit area (Pressable.minSize).
    Widget btn(IconData i, VoidCallback? t, String label, {Color? color}) => Pressable(
          onTap: t,
          semanticLabel: label,
          minSize: 48,
          focusRadius: 9,
          child: Opacity(
            opacity: t == null ? 0.35 : 1,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: p.surface2,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: p.border),
              ),
              child: Icon(i, size: 16, color: color),
            ),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      btn(
        removeMode ? Icons.delete_outline_rounded : Icons.remove_rounded,
        onMinus,
        removeMode ? 'Remove $productName from cart' : 'Decrease quantity of $productName',
        color: removeMode ? p.dangerText : null,
      ),
      Semantics(
        label: 'Quantity $qty',
        excludeSemantics: true,
        child: SizedBox(
          width: 24,
          child: Text('$qty', textAlign: TextAlign.center, style: AppText.bodyStrong),
        ),
      ),
      btn(Icons.add_rounded, onPlus, 'Increase quantity of $productName'),
    ]);
  }
}

class _CouponBox extends StatefulWidget {
  const _CouponBox({required this.state});
  final AppState state;

  @override
  State<_CouponBox> createState() => _CouponBoxState();
}

class _CouponBoxState extends State<_CouponBox> {
  final _ctl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _apply([String? code]) {
    final err = widget.state.applyCoupon(code ?? _ctl.text);
    setState(() => _error = err);
    if (err == null) {
      _ctl.clear();
      FocusScope.of(context).unfocus();
      toast(context, 'Promo code applied', icon: Icons.local_offer_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final applied = widget.state.appliedCoupon;
    final problem = widget.state.couponProblem;
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.local_offer_rounded, color: p.accent, size: 20),
          const SizedBox(width: 8),
          const Text('Promo code', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        if (applied != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (problem == null ? p.successText : p.warningText).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: (problem == null ? p.successText : p.warningText).withValues(alpha: 0.5)),
            ),
            child: Row(children: [
              Icon(problem == null ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                  color: problem == null ? p.successText : p.warningText, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(applied.code, style: AppText.bodyStrong.copyWith(fontWeight: kExtraBold)),
                    Text(problem ?? applied.description,
                        style: AppText.caption.copyWith(
                            color: problem == null ? p.muted : p.warningText)),
                  ]),
                ),
              ),
              Pressable(
                onTap: widget.state.removeCoupon,
                semanticLabel: 'Remove promo code ${applied.code}',
                minSize: 48,
                child: Icon(Icons.close_rounded, color: p.muted),
              ),
            ]),
          )
        else ...[
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: AppTextField(
                controller: _ctl,
                label: 'Enter code',
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _apply(),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(width: 84, child: PrimaryButton(label: 'Apply', height: 52, onTap: _apply)),
          ]),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(_error!, style: AppText.caption.copyWith(color: p.dangerText)),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in kCoupons)
              Pressable(
                onTap: () => _apply(c.code),
                semanticLabel: 'Apply ${c.code}: ${c.description}',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.accent2.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.accent2.withValues(alpha: 0.4)),
                  ),
                  child: Text('${c.code} · ${c.description}',
                      style: TextStyle(color: p.accent2, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
        ],
      ]),
    );
  }
}
