import 'package:flutter/material.dart';

import '../auth.dart';
import '../data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';
import 'addresses.dart';
import 'admin/admin_portal.dart';
import 'auth.dart';
import 'orders.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            const Text('Profile',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
            const SizedBox(height: 16),
            const _AccountCard(),
            const SizedBox(height: 14),
            ListenableBuilder(
              listenable: Listenable.merge([s.orders, s.favorites, s.addresses]),
              builder: (context, _) => Row(children: [
                Expanded(
                  child: _Stat(
                    icon: Icons.receipt_long_rounded,
                    value: '${s.orders.value.length}',
                    label: 'Orders',
                    onTap: () => openOrders(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stat(
                    icon: Icons.favorite_rounded,
                    value: '${s.favorites.value.length}',
                    label: 'Wishlist',
                    onTap: () => Navigator.of(context)
                        .push(constrainedRoute<void>(const FavoritesScreen())),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stat(
                    icon: Icons.location_on_rounded,
                    value: '${s.addresses.value.length}',
                    label: 'Addresses',
                    onTap: () => openAddresses(context),
                  ),
                ),
              ]),
            ),
            // Only accounts listed in Firebase's admins collection see this.
            ValueListenableBuilder<bool>(
              valueListenable: s.cloud.isAdmin,
              builder: (context, admin, _) => !admin
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: _Group(children: [
                        _Tile(
                          icon: Icons.admin_panel_settings_rounded,
                          label: 'Admin portal',
                          onTap: () => openAdminPortal(context),
                        ),
                      ]),
                    ),
            ),
            const SizedBox(height: 22),
            _Group(children: [
              ValueListenableBuilder<List<Order>>(
                valueListenable: s.orders,
                builder: (context, list, _) {
                  final active = list.where((o) => o.isActive).length;
                  return _Tile(
                    icon: Icons.receipt_long_rounded,
                    label: 'My orders',
                    trailing: active > 0 ? '$active active' : '${list.length}',
                    onTap: () => openOrders(context),
                  );
                },
              ),
              ValueListenableBuilder<List<Address>>(
                valueListenable: s.addresses,
                builder: (context, list, _) => _Tile(
                  icon: Icons.location_on_rounded,
                  label: 'Addresses',
                  trailing: '${list.length}',
                  onTap: () => openAddresses(context),
                ),
              ),
              ValueListenableBuilder<Set<String>>(
                valueListenable: s.favorites,
                builder: (_, f, __) => _Tile(
                  icon: Icons.favorite_rounded,
                  label: 'Wishlist',
                  trailing: '${f.length}',
                  onTap: () => Navigator.of(context)
                      .push(constrainedRoute<void>(const FavoritesScreen())),
                ),
              ),
              _Tile(icon: Icons.payments_rounded, label: 'Payment methods', onTap: () => _soon(context)),
            ]),
            const SizedBox(height: 16),
            _Group(children: [
              ValueListenableBuilder<ThemeMode>(
                valueListenable: s.themeMode,
                builder: (_, mode, __) => _Tile(
                  icon: Icons.dark_mode_rounded,
                  label: 'Dark mode',
                  onTap: s.toggleTheme,
                  switchValue: mode == ThemeMode.dark,
                ),
              ),
              _Tile(icon: Icons.support_agent_rounded, label: 'Help & contact', onTap: () => _soon(context)),
              _Tile(icon: Icons.policy_rounded, label: 'Warranty policy', onTap: () => _soon(context)),
            ]),
          ],
        ),
      ),
    );
  }

  void _soon(BuildContext c) =>
      toast(c, 'Coming soon', icon: Icons.hourglass_bottom_rounded);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label, required this.onTap});
  final IconData icon;
  final String value, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(children: [
          Icon(icon, color: p.accent, size: 22),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text(label, style: TextStyle(color: p.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(height: 1, color: p.border, indent: 56),
          children[i],
        ],
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.switchValue,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? trailing;
  final bool? switchValue;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      scale: 0.99,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(icon, color: p.accent, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          if (trailing != null)
            Text(trailing!, style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
          if (switchValue != null)
            Switch(value: switchValue!, onChanged: (_) => onTap(), activeColor: p.accent)
          else
            Icon(Icons.chevron_right_rounded, color: p.muted),
        ]),
      ),
    );
  }
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    CatalogScope.watch(context);
    final p = context.pal;
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ValueListenableBuilder<Set<String>>(
          valueListenable: s.favorites,
          builder: (_, favs, __) {
            final items = kProducts.where((e) => favs.contains(e.id)).toList();
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: const PageTitleBar(title: 'Wishlist'),
                ),
              ),
              if (items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'No favourites yet',
                    body: 'Tap the heart on any product to save it here.',
                  ),
                )
              else
                ProductGridSliver(products: items, heroPrefix: 'fav', animate: false),
            ]);
          },
        ),
      ),
    );
  }
}

/// Profile header: guest prompt when signed out, account details + sign out when signed in.
class _AccountCard extends StatelessWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    return ValueListenableBuilder<AppUser?>(
      valueListenable: s.auth.user,
      builder: (context, user, _) {
        final signedIn = user != null;
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [p.accent2.withValues(alpha: 0.35), p.accent.withValues(alpha: 0.18)],
            ),
            border: Border.all(color: p.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [p.accent, p.accent2]),
                ),
                child: signedIn
                    ? Text(user!.initial,
                        style: TextStyle(
                            color: p.onAccent, fontSize: 26, fontWeight: FontWeight.w800))
                    : Icon(Icons.person_rounded, color: p.onAccent, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(signedIn ? user!.displayName : 'Welcome, Guest',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    signedIn
                        ? (user!.email ?? 'Signed in')
                        : 'Sign in to keep orders and addresses under your own account',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.text.withValues(alpha: 0.8), fontSize: 12.5, height: 1.3),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            if (signedIn)
              PrimaryButton(
                label: 'Sign out',
                icon: Icons.logout_rounded,
                filled: false,
                height: 46,
                onTap: () async {
                  // AppState switches to guest data as soon as auth reports
                  // the sign-out, so this account's data is no longer shown.
                  await s.auth.signOut();
                  if (context.mounted) {
                    toast(context, 'Signed out', icon: Icons.logout_rounded);
                  }
                },
              )
            else
              PrimaryButton(
                label: 'Sign in / Create account',
                height: 48,
                onTap: () => openAuth(context),
              ),
          ]),
        );
      },
    );
  }
}
