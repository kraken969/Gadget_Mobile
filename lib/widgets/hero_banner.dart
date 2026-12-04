import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data.dart';
import '../models.dart';
import 'common.dart';
import 'product_art.dart';

/// Badge icons an admin can pick for a banner.
const Map<String, IconData> kBannerIcons = {
  'bolt': Icons.bolt_rounded,
  'tag': Icons.local_offer_rounded,
  'sparkle': Icons.auto_awesome_rounded,
  'star': Icons.star_rounded,
};

IconData bannerIcon(String key) => kBannerIcons[key] ?? Icons.bolt_rounded;

/// Built-in slides, used while no banner is live in Firestore. Prices and
/// savings are worked out from the catalogue, so they are always true.
List<HeroBanner> defaultBanners() {
  final cheapestLaptop = kProducts
      .where((p) => p.category == Category.laptop && p.stock > 0)
      .map((p) => p.price)
      .fold<int?>(null, (m, v) => m == null ? v : math.min(m, v));
  final bestPhoneSaving = kProducts
      .where((p) => p.category == Category.phone && p.oldPrice != null && p.stock > 0)
      .map((p) => p.oldPrice! - p.price)
      .fold<int>(0, math.max);
  return [
    if (cheapestLaptop != null)
      HeroBanner(
        id: 'default-laptops',
        badge: 'Best deal this month',
        icon: 'bolt',
        lead: 'Laptops from',
        highlight: baht(cheapestLaptop),
        subtitle: 'Built for work and play. Warranty included.',
        cta: 'Shop laptops',
      ),
    if (bestPhoneSaving > 0)
      HeroBanner(
        id: 'default-phones',
        badge: 'Flagship phones',
        icon: 'tag',
        lead: 'Save up to',
        highlight: '${baht(bestPhoneSaving)} off',
        subtitle: 'Price drops on select flagship phones.',
        cta: 'Shop phones',
        target: Category.phone,
        art: Category.phone,
      ),
    const HeroBanner(
      id: 'default-season',
      badge: 'New season',
      icon: 'sparkle',
      lead: 'Upgrade your',
      highlight: 'tech life',
      subtitle: 'The latest laptops and phones, delivered free.',
      cta: 'Shop now',
    ),
  ];
}

/// One banner slide: badge, two-tone headline, button, and devices (or the
/// admin's picture) over a purple backdrop. Used on Home and in the admin
/// portal's preview.
class HeroBannerCard extends StatelessWidget {
  const HeroBannerCard({super.key, required this.banner, this.onTap});
  final HeroBanner banner;

  /// Where the button goes; null makes the card a static preview.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final b = banner;
    return Pressable(
      scale: 0.995,
      onTap: onTap,
      semanticLabel: '${b.badge}. ${b.lead.trim()} ${b.highlight}. ${b.subtitle} ${b.cta}',
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final wide = w >= 820;
        final chips = w >= 1100;
        return Stack(fit: StackFit.expand, children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF161048), Color(0xFF2E1A8A), Color(0xFF6D28D9), Color(0xFFA855F7)],
                stops: [0, 0.4, 0.78, 1],
              ),
            ),
          ),
          const RepaintBoundary(
            child: CustomPaint(isComplex: true, willChange: false, painter: _BannerBackdrop()),
          ),
          Positioned(
            left: wide ? w * 0.44 : w * 0.56,
            right: chips ? 214 : (wide ? 24 : 6),
            top: wide ? 14 : 22,
            bottom: wide ? 8 : 16,
            child: b.imageUrl.startsWith('https://')
                ? _BannerImage(url: b.imageUrl, fallbackArt: b.art)
                : _BannerDevices(art: b.art),
          ),
          if (chips)
            const Positioned(
              right: 28,
              top: 0,
              bottom: 0,
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  _FeatureChip(Icons.verified_user_outlined, 'Official\nwarranty'),
                  SizedBox(height: 10),
                  _FeatureChip(Icons.local_shipping_outlined, 'Free\ndelivery'),
                  SizedBox(height: 10),
                  _FeatureChip(Icons.autorenew_rounded, '7-day\nreturns'),
                ]),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                wide ? 48 : 20, wide ? 28 : 16, wide ? w * 0.54 : w * 0.42, wide ? 46 : 30),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _BannerText(banner: b, wide: wide),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

/// Badge, two-tone headline, subtitle and the white call-to-action button.
class _BannerText extends StatelessWidget {
  const _BannerText({required this.banner, required this.wide});
  final HeroBanner banner;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final b = banner;
    final titleSize = wide ? 46.0 : 23.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: wide ? 28 : 22,
              height: wide ? 28 : 22,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF6D28D9)]),
              ),
              child: Icon(bannerIcon(b.icon), size: wide ? 17 : 14, color: const Color(0xFFFDE047)),
            ),
            const SizedBox(width: 8),
            Text(b.badge,
                style: TextStyle(
                    color: Colors.white, fontSize: wide ? 15 : 12, fontWeight: FontWeight.w700)),
          ]),
        ),
        SizedBox(height: wide ? 18 : 10),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: b.lead.isEmpty || b.lead.endsWith('\n') ? b.lead : '${b.lead}\n'),
            TextSpan(
              text: b.highlight,
              style: TextStyle(
                foreground: Paint()
                  ..shader = const LinearGradient(
                    colors: [Color(0xFFF5D0FE), Color(0xFFC4B5FD)],
                  ).createShader(Rect.fromLTWH(0, 0, titleSize * 7, titleSize)),
              ),
            ),
          ]),
          style: TextStyle(
            color: Colors.white,
            fontSize: titleSize,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: wide ? -1.2 : -0.5,
          ),
        ),
        SizedBox(height: wide ? 12 : 6),
        Text(b.subtitle,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: wide ? 19 : 12.5)),
        SizedBox(height: wide ? 24 : 12),
        Container(
          padding: EdgeInsets.symmetric(horizontal: wide ? 26 : 16, vertical: wide ? 14 : 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(b.cta,
                style: TextStyle(
                    color: const Color(0xFF4C1D95),
                    fontWeight: FontWeight.w800,
                    fontSize: wide ? 16.5 : 13.5)),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, size: wide ? 20 : 16, color: const Color(0xFF4C1D95)),
          ]),
        ),
      ],
    );
  }
}

/// Floating devices with a soft glow beneath them.
class _BannerDevices extends StatelessWidget {
  const _BannerDevices({required this.art});
  final Category art;

  static const _laptop = DeviceArt(phone: false);
  static const _phones =
      DeviceArt(phone: true, accent: Color(0xFFA5B4FC), accent2: Color(0xFF7C3AED));

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight;
      final laptopFirst = art == Category.laptop;
      return Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, 0.3),
                radius: 0.75,
                colors: [Color(0x55C084FC), Color(0x00C084FC)],
              ),
            ),
          ),
        ),
        // Narrow banners show just the main device.
        if (w < 260)
          Positioned.fill(child: laptopFirst ? _laptop : _phones)
        else if (laptopFirst) ...[
          Positioned(left: 0, top: 0, bottom: 0, width: w * 0.76, child: _laptop),
          Positioned(right: 0, top: h * 0.04, bottom: h * 0.06, width: w * 0.36, child: _phones),
        ] else ...[
          Positioned(left: 0, top: h * 0.16, bottom: h * 0.02, width: w * 0.58, child: _laptop),
          Positioned(right: w * 0.04, top: 0, bottom: 0, width: w * 0.5, child: _phones),
        ],
      ]);
    });
  }
}

/// Glass chip with an icon: the store's promises, on wide banners.
class _FeatureChip extends StatelessWidget {
  const _FeatureChip(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 168,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFF120A3A).withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(children: [
        Icon(icon, size: 24, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text,
              maxLines: 2,
              style: const TextStyle(
                  color: Colors.white, fontSize: 13.5, height: 1.25, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

/// Soft light swooshes, a glow and a few fixed sparkles. Painted once and
/// cached (RepaintBoundary); no blur filters, which are slow on web.
class _BannerBackdrop extends CustomPainter {
  const _BannerBackdrop();

  static const _sparkles = [
    (0.50, 0.16), (0.62, 0.64), (0.86, 0.10), (0.40, 0.28),
    (0.94, 0.80), (0.70, 0.90), (0.57, 0.40), (0.78, 0.34),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final glow = Rect.fromCircle(center: Offset(w * 0.7, h * 0.12), radius: w * 0.42);
    canvas.drawOval(
      glow,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0x40E879F9), Color(0x00E879F9)])
            .createShader(glow),
    );
    for (var i = 0; i < 4; i++) {
      final t = i / 4;
      final path = Path()
        ..moveTo(w * (0.34 + t * 0.1), h * 1.08)
        ..cubicTo(w * (0.5 + t * 0.05), h * (0.25 - t * 0.12), w * (0.8 + t * 0.04),
            h * (0.08 + t * 0.2), w * 1.06, h * (0.22 + t * 0.16));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * (0.05 - t * 0.008)
          ..color = Colors.white.withValues(alpha: 0.03 + t * 0.012),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.10 + t * 0.04),
      );
    }
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.6);
    for (final p in _sparkles) {
      canvas.drawCircle(Offset(w * p.$1, h * p.$2), 1.6, dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// An admin's banner picture, fitted inside the device area. Falls back to
/// the painted devices if it can't load.
class _BannerImage extends StatelessWidget {
  const _BannerImage({required this.url, required this.fallbackArt});
  final String url;
  final Category fallbackArt;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: BoxFit.contain,
      cacheWidth: 1200,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => _BannerDevices(art: fallbackArt),
    );
  }
}
