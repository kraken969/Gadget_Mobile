import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';
import 'cart.dart';
import 'catalog.dart';
import 'home.dart';
import 'profile.dart';

const _items = [
  (Icons.home_outlined, Icons.home_rounded, 'Home'),
  (Icons.laptop_mac_outlined, Icons.laptop_mac_rounded, 'Laptops'),
  (Icons.smartphone_outlined, Icons.smartphone_rounded, 'Phones'),
  (Icons.shopping_cart_outlined, Icons.shopping_cart_rounded, 'Cart'),
  (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
];

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  // Tabs are built lazily on first visit, then kept alive.
  final _visited = <int>{0};

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = context.pal;
    final wide = isWide(context);

    return ValueListenableBuilder<int>(
      valueListenable: s.tab,
      builder: (context, index, _) {
        _visited.add(index);
        Widget tab(int i, double maxWidth, Widget Function() build) => _visited.contains(i)
            ? Constrain(maxWidth: maxWidth, child: build())
            : const SizedBox.shrink();

        final stack = IndexedStack(index: index, children: [
          tab(0, kMaxContentWidth, () => const HomeScreen()),
          tab(1, kMaxContentWidth,
              () => const CatalogScreen(category: Category.laptop, heroPrefix: 'tab-laptop')),
          tab(2, kMaxContentWidth,
              () => const CatalogScreen(category: Category.phone, heroPrefix: 'tab-phone')),
          tab(3, 1100, () => const CartScreen()),
          tab(4, 720, () => const ProfileScreen()),
        ]);

        // Android back / browser back: other tabs return to Home first,
        // Home lets the system handle it (leave the app).
        return PopScope(
          canPop: index == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) s.tab.value = 0;
          },
          child: Scaffold(
            backgroundColor: p.bg,
            body: wide
                ? Row(children: [
                    _Rail(index: index, onTap: (i) => s.tab.value = i),
                    VerticalDivider(width: 1, color: p.border),
                    Expanded(child: stack),
                  ])
                : stack,
            bottomNavigationBar:
                wide ? null : _NavBar(index: index, onTap: (i) => s.tab.value = i),
          ),
        );
      },
    );
  }
}

Widget _navIcon(AppState s, int i, bool on, Palette p) {
  final item = _items[i];
  final icon = Icon(on ? item.$2 : item.$1, size: 24, color: on ? p.text : p.muted);
  if (i != 3) return icon;
  return ValueListenableBuilder<List<CartLine>>(
    valueListenable: s.cart,
    builder: (_, __, ___) {
      final n = s.cartCount;
      return CountBump(
        count: n,
        child: Badge(
          isLabelVisible: n > 0,
          label: Text('$n'),
          backgroundColor: p.accent2,
          textColor: p.onAccent,
          child: icon,
        ),
      );
    },
  );
}

/// Rail widths: icons only, and the full panel with labels.
const double _railCompact = 80;
const double _railFull = 240;

/// Tablet / desktop sidebar. Icons only by default; tapping the GM logo opens
/// the full panel with labels, theme switch and account, and closes it again.
/// The choice is remembered on the device.
class _Rail extends StatelessWidget {
  const _Rail({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder<bool>(
      valueListenable: s.railExpanded,
      builder: (context, expanded, _) => AnimatedContainer(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: expanded ? _railFull : _railCompact,
        decoration: BoxDecoration(
          color: p.surface,
          gradient: p.isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0D0A26), Color(0xFF130C38), Color(0xFF1B0F4A)],
                )
              : null,
        ),
        child: SafeArea(
          // While the width animates, the full layout appears only once it fits.
          child: LayoutBuilder(
            builder: (context, c) => CustomScrollView(slivers: [
              // Fills the height when it can, scrolls on very short windows.
              SliverFillRemaining(
                hasScrollBody: false,
                child: c.maxWidth >= _railFull - 24
                    ? _fullRail(context, s)
                    : _compactRail(context, s),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _go(int i) {
    HapticFeedback.selectionClick();
    onTap(i);
  }

  void _openWishlist(BuildContext context) =>
      Navigator.of(context).push(constrainedRoute(const FavoritesScreen()));

  Widget _compactRail(BuildContext context, AppState s) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(children: [
        _LogoButton(expanded: false, onTap: s.toggleRail),
        const SizedBox(height: 24),
        for (var i = 0; i < _items.length; i++) ...[
          if (i == 4)
            _RailIcon(
              icon: Icons.favorite_border_rounded,
              label: 'Wishlist',
              selected: false,
              onTap: () => _openWishlist(context),
            ),
          _RailIcon(
            icon: index == i ? _items[i].$2 : _items[i].$1,
            label: _items[i].$3,
            selected: index == i,
            cart: i == 3 ? s.cart : null,
            onTap: () => _go(i),
          ),
        ],
        const Spacer(),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: s.themeMode,
          builder: (_, mode, __) => _RailIcon(
            icon: mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            label: mode == ThemeMode.dark ? 'Switch to light mode' : 'Switch to dark mode',
            selected: false,
            onTap: s.toggleTheme,
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<AppUser?>(
          valueListenable: s.auth.user,
          builder: (_, user, __) => Tooltip(
            message: user?.displayName ?? 'Guest · Profile',
            excludeFromSemantics: true,
            child: Pressable(
              onTap: () => _go(4),
              semanticLabel: 'Account: ${user?.displayName ?? 'Guest'}',
              minSize: 48,
              focusRadius: 24,
              child: UserAvatar(user: user, size: 40),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _fullRail(BuildContext context, AppState s) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
      child: Column(children: [
        Row(children: [
          _LogoButton(expanded: true, onTap: s.toggleRail),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Gadget Mobile',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.titleSmall.copyWith(color: p.text)),
          ),
        ]),
        const SizedBox(height: 24),
        for (var i = 0; i < _items.length; i++) ...[
          if (i == 4)
            _SideItem(
              selected: false,
              icon: Icons.favorite_border_rounded,
              label: 'Wishlist',
              onTap: () => _openWishlist(context),
            ),
          _SideItem(
            selected: index == i,
            icon: index == i ? _items[i].$2 : _items[i].$1,
            label: _items[i].$3,
            badge: i == 3 ? s.cart : null,
            onTap: () => _go(i),
          ),
        ],
        const Spacer(),
        const _ThemeSwitch(),
        const SizedBox(height: 12),
        const _SideAccount(),
      ]),
    );
  }
}

/// The GM logo as the rail's open/close control.
class _LogoButton extends StatelessWidget {
  const _LogoButton({required this.expanded, required this.onTap});
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = expanded ? 'Collapse menu' : 'Expand menu';
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: label,
        toggled: expanded,
        minSize: 48,
        focusRadius: 14,
        child: const AppLogo(size: 42),
      ),
    );
  }
}

/// Icon-only rail entry: a tooltip gives its name, the selected one is filled.
class _RailIcon extends StatelessWidget {
  const _RailIcon({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.cart,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ValueNotifier<List<CartLine>>? cart;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget glyph = Icon(icon, size: 23, color: selected ? Colors.white : p.muted);
    final cart = this.cart;
    if (cart != null) {
      glyph = ValueListenableBuilder<List<CartLine>>(
        valueListenable: cart,
        builder: (_, lines, child) {
          final n = lines.fold<int>(0, (a, l) => a + l.qty);
          return CountBump(
            count: n,
            child: Badge(
              isLabelVisible: n > 0,
              label: Text('$n'),
              backgroundColor: selected ? Colors.white : p.accent2,
              textColor: selected ? p.accent2 : p.onAccent,
              child: child,
            ),
          );
        },
        child: glyph,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        preferBelow: false,
        child: Pressable(
          onTap: onTap,
          scale: 0.95,
          toggled: selected ? true : null,
          semanticLabel: label,
          focusRadius: 14,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 52,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: selected ? kBrandGradient : null,
              borderRadius: BorderRadius.circular(14),
            ),
            child: glyph,
          ),
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });
  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final ValueNotifier<List<CartLine>>? badge;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fg = selected ? Colors.white : p.muted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        semanticLabel: label,
        toggled: selected ? true : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            gradient: selected ? kBrandGradient : null,
            borderRadius: BorderRadius.circular(14),
            border: selected ? Border.all(color: Colors.white.withValues(alpha: 0.14)) : null,
          ),
          child: Row(children: [
            Icon(icon, size: 23, color: fg),
            const SizedBox(width: 16),
            Expanded(
              child: Text(label,
                  style: (selected ? AppText.sidebarSelected : AppText.sidebar).copyWith(
                      color: selected ? Colors.white : p.text.withValues(alpha: 0.85))),
            ),
            if (badge != null)
              ValueListenableBuilder<List<CartLine>>(
                valueListenable: badge!,
                builder: (_, lines, __) {
                  final n = lines.fold<int>(0, (a, l) => a + l.qty);
                  if (n == 0) return const SizedBox.shrink();
                  return Container(
                    constraints: const BoxConstraints(minWidth: 24),
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? Colors.white.withValues(alpha: 0.22) : const Color(0xFF6D28D9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('$n',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  );
                },
              ),
          ]),
        ),
      ),
    );
  }
}

class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    final dark = p.isDark;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: p.surface2.withValues(alpha: dark ? 0.55 : 1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.wb_sunny_outlined, size: 20, color: dark ? p.muted : p.warning),
              const SizedBox(width: 8),
              Icon(Icons.nightlight_round, size: 19, color: dark ? p.accent : p.muted),
            ]),
            const SizedBox(height: 8),
            Text(dark ? 'Dark Mode' : 'Light Mode',
                style: AppText.caption.copyWith(color: p.text.withValues(alpha: 0.85))),
          ]),
        ),
        Switch(
          value: dark,
          onChanged: (_) => s.toggleTheme(),
          thumbColor: const WidgetStatePropertyAll(Colors.white),
          trackColor: WidgetStateProperty.resolveWith((st) =>
              st.contains(WidgetState.selected) ? const Color(0xFF7C3AED) : p.border),
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ]),
    );
  }
}

class _SideAccount extends StatelessWidget {
  const _SideAccount();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    return ValueListenableBuilder<AppUser?>(
      valueListenable: s.auth.user,
      builder: (_, user, __) => Pressable(
        scale: 0.98,
        onTap: () => s.tab.value = 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(children: [
            UserAvatar(user: user, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Text(user?.displayName ?? 'Guest',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: p.text, fontWeight: FontWeight.w600, fontSize: 14)),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ]),
        ),
      ),
    );
  }
}

/// Phone navigation.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    // Dense chrome: nav labels stop scaling at 1.3x (the rest of the app doesn't).
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
      child: ValueListenableBuilder<List<CartLine>>(
      valueListenable: s.cart,
      builder: (context, _, __) => Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Pressable(
                    scale: 1,
                    toggled: index == i,
                    semanticLabel: i == 3 && s.cartCount > 0
                        ? '${_items[i].$3}, ${s.cartCount} items'
                        : _items[i].$3,
                    focusRadius: 16,
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: index == i ? p.accent.withValues(alpha: 0.18) : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: index == i ? p.accent.withValues(alpha: 0.55) : Colors.transparent,
                        ),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        _navIcon(s, i, index == i, p),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _items[i].$3,
                            style: (index == i ? AppText.navSelected : AppText.nav)
                                .copyWith(color: index == i ? p.text : p.muted),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    )));
  }
}
