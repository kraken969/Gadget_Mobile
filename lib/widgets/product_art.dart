import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data.dart';
import '../models.dart';

/// Product visual: the shop's own photo when one is available (see
/// `kProductImages` in data.dart), otherwise a procedurally painted device.
/// Wrapped in a [RepaintBoundary] so scrolling never re-rasterises it.
class ProductArt extends StatelessWidget {
  const ProductArt({
    super.key,
    required this.product,
    this.imageIndex = 0,
    this.fit = BoxFit.cover,
    this.contained = false,
    this.padding = 18,
    this.decodeWidth,
  });
  final Product product;
  final int imageIndex;
  final BoxFit fit;

  /// Card-thumbnail mode: the artwork is centred inside [padding], never
  /// cropped (BoxFit.contain) and normalised so laptops and phones carry the
  /// same visual weight. Used by product cards.
  final bool contained;
  final double padding;

  /// Max decoded width in pixels (memory!). Defaults: 480 for card thumbnails,
  /// 900 for full-size images. Pass a small value for tiny thumbnails.
  final int? decodeWidth;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (contained) {
      return _ContainedArt(product, imageIndex, padding, dark, decodeWidth ?? 480);
    }
    final painted = RepaintBoundary(
      child: CustomPaint(
        isComplex: true, // hint: cache the rasterised picture while scrolling
        willChange: false,
        painter: _ArtPainter(
          product.accent,
          product.accent2,
          product.category == Category.phone,
          dark,
        ),
        child: const SizedBox.expand(),
      ),
    );
    final photos = product.images;
    if (photos.isEmpty) return painted;
    return _Photo(
      src: photos[imageIndex.clamp(0, photos.length - 1)],
      fit: fit,
      dark: dark,
      fallback: painted,
      decodeWidth: decodeWidth ?? 900,
    );
  }
}

class _ContainedArt extends StatelessWidget {
  const _ContainedArt(this.product, this.imageIndex, this.padding, this.dark, this.decodeWidth);
  final Product product;
  final int imageIndex;
  final double padding;
  final bool dark;
  final int decodeWidth;

  @override
  Widget build(BuildContext context) {
    final isPhone = product.category == Category.phone;
    CustomPaint paint(_Layer layer, {double inset = 0}) => CustomPaint(
          isComplex: true, // hint: cache the rasterised picture while scrolling
          willChange: false,
          painter: _ArtPainter(product.accent, product.accent2, isPhone, dark,
              layer: layer, compact: true, inset: inset),
          child: const SizedBox.expand(),
        );
    final photos = product.images;
    // No photo: ONE painter (backdrop + device) in ONE repaint boundary.
    if (photos.isEmpty) {
      return RepaintBoundary(child: paint(_Layer.all, inset: padding));
    }
    // Photo: shared backdrop + centred, uncropped image. The painted device is
    // only the fallback if the photo fails to load.
    return RepaintBoundary(
      child: Stack(fit: StackFit.expand, children: [
        paint(_Layer.backdrop),
        Padding(
          padding: EdgeInsets.all(padding),
          child: Center(
            child: _Photo(
              src: photos[imageIndex.clamp(0, photos.length - 1)],
              fit: BoxFit.contain,
              dark: dark,
              fallback: paint(_Layer.device),
              bare: true,
              decodeWidth: decodeWidth,
            ),
          ),
        ),
      ]),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({
    required this.src,
    required this.fit,
    required this.dark,
    required this.fallback,
    this.bare = false,
    this.decodeWidth = 900,
  });
  final String src;
  final BoxFit fit;
  final bool dark;
  final Widget fallback;

  /// No backdrop of its own (the caller draws one) - just the centred image.
  final bool bare;
  final int decodeWidth;

  @override
  Widget build(BuildContext context) {
    Widget broken(BuildContext _, Object __, StackTrace? ___) => fallback;
    // Decode at the size actually shown so big originals don't cost memory or
    // scroll speed (cacheWidth resizes during decode; aspect ratio is kept).
    // The backdrop behind the image is the placeholder; the image fades in once
    // its first frame is ready. Sizes are fixed by the parent, so nothing shifts.
    Widget fadeIn(BuildContext _, Widget child, int? frame, bool sync) {
      if (sync) return child;
      return AnimatedOpacity(
        opacity: frame == null ? 0 : 1,
        duration: const Duration(milliseconds: 220),
        child: child,
      );
    }

    final image = src.startsWith('http')
        ? Image.network(
            src,
            fit: fit,
            cacheWidth: decodeWidth,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            frameBuilder: fadeIn,
            errorBuilder: broken,
          )
        : Image.asset(
            src,
            fit: fit,
            cacheWidth: decodeWidth,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            frameBuilder: fadeIn,
            errorBuilder: broken,
          );
    if (bare) {
      return RepaintBoundary(child: SizedBox.expand(child: image));
    }
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [Color(0xFF0B1226), Color(0xFF05070F)]
                : const [Color(0xFFE9EEFA), Color(0xFFD3DBEF)],
          ),
        ),
        child: SizedBox.expand(child: image),
      ),
    );
  }
}

enum _Layer { all, backdrop, device }

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.accent, this.accent2, this.phone, this.dark,
      {this.layer = _Layer.all, this.compact = false, this.inset = 0});
  final Color accent, accent2;
  final bool phone, dark, compact;
  final _Layer layer;

  /// Device is drawn inside this padding (backdrop still fills the canvas).
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    if (layer == _Layer.device) {
      _device(canvas, size);
      return;
    }
    final rect = Offset.zero & size;
    final w = size.width, h = size.height;

    // Backdrop
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF0B1226), Color(0xFF05070F)]
              : const [Color(0xFFE9EEFA), Color(0xFFD3DBEF)],
        ).createShader(rect),
    );
    // Colour glow
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.1),
          radius: 0.8,
          colors: [
            accent.withValues(alpha: dark ? 0.40 : 0.30),
            accent2.withValues(alpha: 0.10),
            Colors.transparent,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
    // Faint tech grid
    final grid = Paint()
      ..color = (dark ? Colors.white : Colors.black).withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (double x = 0; x < w; x += 22) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), grid);
    }
    for (double y = 0; y < h; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }

    if (layer == _Layer.all) _device(canvas, size);
  }

  void _device(Canvas canvas, Size size) {
    if (inset <= 0) {
      phone ? _phones(canvas, size) : _laptop(canvas, size);
      return;
    }
    canvas.save();
    canvas.translate(inset, inset);
    final inner = Size(size.width - inset * 2, size.height - inset * 2);
    phone ? _phones(canvas, inner) : _laptop(canvas, inner);
    canvas.restore();
  }

  void _laptop(Canvas c, Size s) {
    final cx = s.width / 2;
    final lw = compact
        ? math.min(s.width * 0.8, s.height * 1.25)
        : math.min(s.width * 0.68, s.height * 1.05);
    final lh = lw * 0.62;
    final top = compact ? (s.height - (lh + lw * 0.07)) / 2 : s.height * 0.5 - lh * 0.6;
    final r = Radius.circular(lw * 0.035);

    // Ground shadow (radial gradient: no expensive blur filter)
    final shadowRect = Rect.fromCenter(
        center: Offset(cx, top + lh + lw * 0.06), width: lw * 1.2, height: lw * 0.12);
    c.drawOval(
      shadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.black.withValues(alpha: 0.5), Colors.transparent],
        ).createShader(shadowRect),
    );

    // Lid
    final lid = RRect.fromRectAndRadius(Rect.fromLTWH(cx - lw / 2, top, lw, lh), r);
    c.drawRRect(lid, Paint()..color = const Color(0xFF1A2032));
    c.drawRRect(
      lid,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.2),
    );

    // Screen
    final scr = lid.deflate(lw * 0.02);
    final sr = scr.outerRect;
    c.drawRRect(
      scr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent2, accent, accent2.withValues(alpha: 0.7)],
        ).createShader(sr),
    );
    c.save();
    c.clipRRect(scr);
    final wave = Path()
      ..moveTo(sr.left, sr.bottom - sr.height * 0.25)
      ..cubicTo(sr.left + sr.width * 0.3, sr.top + sr.height * 0.25,
          sr.left + sr.width * 0.6, sr.bottom, sr.right, sr.top + sr.height * 0.4)
      ..lineTo(sr.right, sr.bottom)
      ..lineTo(sr.left, sr.bottom)
      ..close();
    c.drawPath(wave, Paint()..color = Colors.white.withValues(alpha: 0.14));
    final wave2 = Path()
      ..moveTo(sr.left, sr.bottom - sr.height * 0.05)
      ..cubicTo(sr.left + sr.width * 0.35, sr.top + sr.height * 0.6,
          sr.left + sr.width * 0.7, sr.bottom + sr.height * 0.1, sr.right, sr.top + sr.height * 0.7)
      ..lineTo(sr.right, sr.bottom)
      ..lineTo(sr.left, sr.bottom)
      ..close();
    c.drawPath(wave2, Paint()..color = Colors.black.withValues(alpha: 0.12));
    // UI windows
    final win = Paint()..color = Colors.white.withValues(alpha: 0.16);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(sr.left + sr.width * 0.08, sr.top + sr.height * 0.12,
                sr.width * 0.34, sr.height * 0.28),
            Radius.circular(sr.width * 0.015)),
        win);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(sr.left + sr.width * 0.46, sr.top + sr.height * 0.18,
                sr.width * 0.22, sr.height * 0.18),
            Radius.circular(sr.width * 0.015)),
        win);
    c.restore();

    // Base
    final y0 = top + lh;
    final base = Path()
      ..moveTo(cx - lw / 2 - lw * 0.04, y0)
      ..lineTo(cx + lw / 2 + lw * 0.04, y0)
      ..lineTo(cx + lw / 2 + lw * 0.075, y0 + lw * 0.05)
      ..quadraticBezierTo(cx, y0 + lw * 0.062, cx - lw / 2 - lw * 0.075, y0 + lw * 0.05)
      ..close();
    c.drawPath(
      base,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD4DAE9), Color(0xFF8590AB)],
        ).createShader(Rect.fromLTWH(cx - lw / 2, y0, lw, lw * 0.06)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, y0 + lw * 0.006), width: lw * 0.15, height: lw * 0.014),
          Radius.circular(lw * 0.01)),
      Paint()..color = const Color(0xFF6B7690),
    );
  }

  void _phones(Canvas c, Size s) {
    final ph = s.height * (compact ? 0.84 : 0.78);
    final pw = ph * 0.49;
    final cx = s.width / 2, cy = s.height / 2;

    c.save();
    c.translate(cx + pw * 0.42, cy + ph * 0.02);
    c.rotate(0.16);
    _phone(c, pw, ph, back: true);
    c.restore();

    c.save();
    c.translate(cx - pw * 0.3, cy);
    c.rotate(-0.07);
    _phone(c, pw, ph, back: false);
    c.restore();
  }

  void _phone(Canvas c, double w, double h, {required bool back}) {
    final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h), Radius.circular(w * 0.17));
    // Soft shadow from two stacked translucent shapes (no blur filter)
    c.drawRRect(body.inflate(w * 0.05).shift(Offset(0, h * 0.025)),
        Paint()..color = Colors.black.withValues(alpha: 0.10));
    c.drawRRect(body.inflate(w * 0.025).shift(Offset(0, h * 0.015)),
        Paint()..color = Colors.black.withValues(alpha: 0.16));
    c.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF454E68), Color(0xFF11162A)],
        ).createShader(body.outerRect),
    );

    if (back) {
      final inner = body.deflate(w * 0.02);
      c.drawRRect(
        inner,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent.withValues(alpha: 0.9), accent2.withValues(alpha: 0.75)],
          ).createShader(inner.outerRect),
      );
      final plate = RRect.fromRectAndRadius(
          Rect.fromLTWH(-w / 2 + w * 0.08, -h / 2 + h * 0.04, w * 0.46, w * 0.46),
          Radius.circular(w * 0.1));
      c.drawRRect(plate, Paint()..color = Colors.black.withValues(alpha: 0.35));
      final lens = Paint()..color = const Color(0xFF0A0E1C);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014
        ..color = Colors.white.withValues(alpha: 0.35);
      for (final o in [
        Offset(plate.left + w * 0.12, plate.top + w * 0.12),
        Offset(plate.left + w * 0.34, plate.top + w * 0.12),
        Offset(plate.left + w * 0.23, plate.top + w * 0.33),
      ]) {
        c.drawCircle(o, w * 0.075, lens);
        c.drawCircle(o, w * 0.075, ring);
      }
    } else {
      final scr = body.deflate(w * 0.035);
      final sr = scr.outerRect;
      c.drawRRect(
        scr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent2, accent, accent2.withValues(alpha: 0.6)],
          ).createShader(sr),
      );
      c.save();
      c.clipRRect(scr);
      final wave = Path()
        ..moveTo(sr.left, sr.bottom - sr.height * 0.3)
        ..cubicTo(sr.left + sr.width * 0.2, sr.top + sr.height * 0.3,
            sr.left + sr.width * 0.8, sr.top + sr.height * 0.9, sr.right, sr.top + sr.height * 0.35)
        ..lineTo(sr.right, sr.bottom)
        ..lineTo(sr.left, sr.bottom)
        ..close();
      c.drawPath(wave, Paint()..color = Colors.white.withValues(alpha: 0.16));
      // Clock + widgets
      final tile = Paint()..color = Colors.white.withValues(alpha: 0.2);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(sr.left + sr.width * 0.12, sr.top + sr.height * 0.17, sr.width * 0.5,
                  sr.height * 0.06),
              Radius.circular(8)),
          tile);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(sr.left + sr.width * 0.12, sr.top + sr.height * 0.27, sr.width * 0.76,
                  sr.height * 0.12),
              Radius.circular(10)),
          tile);
      c.restore();
      // Dynamic island
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(0, -h / 2 + h * 0.045), width: w * 0.28, height: h * 0.022),
            Radius.circular(h)),
        Paint()..color = Colors.black,
      );
      // Home indicator
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, h / 2 - h * 0.035), width: w * 0.32, height: h * 0.008),
            Radius.circular(h)),
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(_ArtPainter o) =>
      o.accent != accent ||
      o.accent2 != accent2 ||
      o.phone != phone ||
      o.dark != dark ||
      o.layer != layer ||
      o.compact != compact ||
      o.inset != inset;
}
