import 'package:flutter/material.dart';

import '../auth.dart';
import '../models.dart';
import '../screens/catalog.dart';
import '../screens/orders.dart';
import '../screens/profile.dart' show FavoritesScreen;
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import 'brand.dart';
import 'common.dart';
import 'layout.dart';

void openSearch(BuildContext context) {
  Navigator.of(context).push(constrainedRoute(
    CatalogScreen(category: null, autofocus: true, showBack: true, heroPrefix: 'search'),
  ));
}

class BarIcon extends StatelessWidget {
  const BarIcon({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.count = 0,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: count > 0 ? '$semanticLabel, $count' : semanticLabel,
        minSize: 48,
        focusRadius: 24,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: CountBump(
              count: count,
              child: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                backgroundColor: p.danger,
                textColor: p.onBadge,
                child: Icon(icon, size: 26, color: p.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HeaderSearch extends StatelessWidget {
  const HeaderSearch({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      scale: 0.99,
      semanticLabel: 'Search laptops, phones and brands',
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Row(children: [
          Icon(Icons.search_rounded, color: p.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Search laptops, phones, brands…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(color: p.muted, fontSize: 15)),
          ),
        ]),
      ),
    );
  }
}

/// Bell + cart (+ avatar on wide screens, wishlist on phones, where the
/// side rail with its Wishlist entry isn't shown).
class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key, this.avatar = false, this.wishlist = false});
  final bool avatar, wishlist;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ValueListenableBuilder<List<Order>>(
        valueListenable: s.orders,
        builder: (context, orders, _) {
          final n = orders.where((o) => o.isActive).length;
          return BarIcon(
            icon: Icons.notifications_none_rounded,
            semanticLabel: n == 0 ? 'Order updates' : 'Order updates, $n active',
            count: n,
            onTap: () {
              if (n == 0) {
                toast(context, 'You are all caught up');
              } else {
                final o = orders.firstWhere((o) => o.isActive);
                openOrder(context, o.id);
              }
            },
          );
        },
      ),
      const SizedBox(width: 6),
      ValueListenableBuilder<List<CartLine>>(
        valueListenable: s.cart,
        builder: (_, __, ___) => BarIcon(
          icon: Icons.shopping_cart_outlined,
          semanticLabel: 'Cart',
          count: s.cartCount,
          onTap: () {
            // From a pushed page (e.g. product detail) go back to the shell first.
            Navigator.of(context).popUntil((r) => r.isFirst);
            s.tab.value = 3;
          },
        ),
      ),
      if (avatar) ...[
        const SizedBox(width: 10),
        ValueListenableBuilder<AppUser?>(
          valueListenable: s.auth.user,
          builder: (_, user, __) => Pressable(
            semanticLabel: 'Account',
            minSize: 48,
            focusRadius: 24,
            onTap: () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              s.tab.value = 4;
            },
            child: UserAvatar(user: user, size: 44),
          ),
        ),
      ],
      if (wishlist) ...[
        const SizedBox(width: 6),
        ValueListenableBuilder<Set<String>>(
          valueListenable: s.favorites,
          builder: (_, favs, __) => BarIcon(
            icon: Icons.favorite_border_rounded,
            semanticLabel: 'Wishlist',
            count: favs.length,
            onTap: () => Navigator.of(context).push(constrainedRoute(const FavoritesScreen())),
          ),
        ),
      ],
    ]);
  }
}

/// Top bar for pushed desktop pages: logo, search, bell, cart, avatar.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.border))),
      child: Row(children: [
        const AppLogo(size: 44),
        const SizedBox(width: 12),
        Text('Gadget Mobile',
            style: AppText.titleSmall.copyWith(color: p.text)),
        const SizedBox(width: 32),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: HeaderSearch(onTap: () => openSearch(context)),
            ),
          ),
        ),
        const SizedBox(width: 16),
        const HeaderActions(avatar: true),
      ]),
    );
  }
}
