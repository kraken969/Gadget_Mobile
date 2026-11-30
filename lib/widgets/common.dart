import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../theme.dart';
import '../typography.dart';

export '../format.dart';

/// Tap target with a springy press-scale and haptic tick.
///
/// Exposes a button role + [semanticLabel] to screen readers, is reachable by
/// Tab on web/desktop (Enter/Space activate it) and draws a 2px focus ring.
/// [minSize] grows the hit area (visuals stay as drawn) to meet 48dp targets.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
    this.semanticLabel,
    this.toggled,
    this.minSize,
    this.focusRadius = 14,
    this.excludeSemantics = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;
  final bool? toggled;
  final double? minSize;
  final double focusRadius;
  final bool excludeSemantics;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _focused = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  void _activate() {
    final cb = widget.onTap;
    if (cb == null) return;
    HapticFeedback.selectionClick();
    cb();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onTap != null;
    Widget body = AnimatedScale(
      scale: _down && !reduce ? widget.scale : 1,
      duration: reduce ? Duration.zero : const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: widget.child,
    );
    if (_focused) {
      body = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.focusRadius),
          border: Border.all(color: context.pal.accent, width: 2),
        ),
        child: body,
      );
    }
    if (widget.minSize != null) {
      body = ConstrainedBox(
        constraints: BoxConstraints(minWidth: widget.minSize!, minHeight: widget.minSize!),
        child: Center(widthFactor: 1, heightFactor: 1, child: body),
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      toggled: widget.toggled,
      label: widget.semanticLabel,
      excludeSemantics: widget.excludeSemantics || widget.semanticLabel != null,
      onTap: enabled ? _activate : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _activate();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: () => _set(false),
          onTap: enabled ? _activate : null,
          child: body,
        ),
      ),
    );
  }
}

/// Staggered fade + rise entrance. Cheap: one tween, no controller.
/// Skipped entirely when the OS asks for reduced motion.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final ms = 380 + (index.clamp(0, 8)) * 50;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: child),
      ),
    );
  }
}

/// Briefly scales [child] up when [count] changes, so a cart badge update is
/// noticed. No-op under reduced motion.
class CountBump extends StatefulWidget {
  const CountBump({super.key, required this.count, required this.child});
  final int count;
  final Widget child;

  @override
  State<CountBump> createState() => _CountBumpState();
}

class _CountBumpState extends State<CountBump> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.28).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.28, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 60),
  ]).animate(_c);

  @override
  void didUpdateWidget(CountBump old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count && !MediaQuery.disableAnimationsOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _scale, child: widget.child);
}

class SpecChip extends StatelessWidget {
  const SpecChip(this.text, {super.key, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: icon == null ? 9 : 11, vertical: icon == null ? 4 : 7),
      decoration: BoxDecoration(
        color: p.accent2.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(icon == null ? 8 : 12),
        border: Border.all(color: p.accent2.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: p.accent),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.label.copyWith(color: icon == null ? p.accent2 : p.accent),
          ),
        ),
      ]),
    );
  }
}

class ConditionBadge extends StatelessWidget {
  const ConditionBadge({super.key, required this.secondHand, this.discount, this.bestSeller = false});
  final bool secondHand, bestSeller;
  final int? discount;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final String label;
    final Color color;
    IconData? icon;
    // Fills are dark enough for white text at >= 4.5:1 (WCAG AA).
    if (discount != null && discount! > 0) {
      label = '-$discount%';
      color = p.danger;
    } else if (secondHand) {
      label = '2nd Hand';
      color = p.warning;
    } else if (bestSeller) {
      label = 'Best Seller';
      color = const Color(0xFF6D28D9);
      icon = Icons.star_rounded;
    } else {
      label = 'New';
      color = p.success;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: p.onBadge),
          const SizedBox(width: 3),
        ],
        Text(label,
            style: AppText.label.copyWith(
                color: p.onBadge, fontWeight: FontWeight.w800, fontSize: 12)),
      ]),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color,
    this.size = 40,
    this.semanticLabel,
  });
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tooltip(
      message: semanticLabel ?? '',
      excludeFromSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        minSize: 48,
        focusRadius: size,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: 0.85),
            shape: BoxShape.circle,
            border: Border.all(color: p.border),
          ),
          child: Icon(icon, size: size * 0.5, color: color ?? p.text),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = true,
    this.icon,
    this.height = 48,
    this.loading = false,
    this.leading,
  });
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final IconData? icon;
  final double height;
  final bool loading;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final disabled = onTap == null;
    final fg = filled ? p.onAccent : p.text;
    return Pressable(
      onTap: onTap,
      child: Opacity(
        opacity: disabled ? 0.4 : 1,
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: filled ? kBrandGradient : null,
            color: filled ? null : p.surface2,
            borderRadius: BorderRadius.circular(14),
            border: filled ? null : Border.all(color: p.border),
            boxShadow: filled && !disabled
                ? [BoxShadow(color: p.accent.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 6))]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading) ...[
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
                ),
                const SizedBox(width: 10),
              ] else if (leading != null) ...[
                leading!,
                const SizedBox(width: 8),
              ] else if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: AppText.button.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back button + page title (+ an optional widget at the right), the top row
/// of every pushed page.
class PageTitleBar extends StatelessWidget {
  const PageTitleBar({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      RoundIconButton(
        icon: Icons.arrow_back_rounded,
        semanticLabel: 'Back',
        onTap: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.headline.copyWith(fontSize: 26)),
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ]);
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.subtitle, this.action, this.onAction});
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: AppText.title),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: AppText.body.copyWith(color: p.muted)),
              ],
            ],
          ),
        ),
        if (action != null)
          Pressable(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Row(children: [
                Text(action!,
                    style: AppText.bodyStrong.copyWith(color: p.accent)),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, color: p.accent, size: 18),
              ]),
            ),
          ),
      ],
    );
  }
}

void toast(
  BuildContext context,
  String msg, {
  IconData icon = Icons.check_circle_rounded,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) {
  final p = context.pal;
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    // Actionable toasts stay longer so people have time to use them.
    duration: duration ??
        (actionLabel != null ? const Duration(seconds: 5) : const Duration(milliseconds: 2200)),
    backgroundColor: p.surface2,
    elevation: 6,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: p.border),
    ),
    action: actionLabel == null
        ? null
        : SnackBarAction(
            label: actionLabel,
            textColor: p.accent,
            onPressed: onAction ?? () {},
          ),
    content: Row(children: [
      Icon(icon, color: p.accent, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(msg, style: AppText.bodyStrong.copyWith(color: p.text))),
    ]),
  ));
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.body, this.action});
  final IconData icon;
  final String title, body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.surface2,
              border: Border.all(color: p.border),
            ),
            child: Icon(icon, size: 38, color: p.muted),
          ),
          const SizedBox(height: 18),
          Text(title, style: AppText.titleSmall.copyWith(fontSize: 20)),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: AppText.body.copyWith(color: p.muted)),
          if (action != null) ...[const SizedBox(height: 20), SizedBox(width: 240, child: action!)],
        ]),
      ),
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 20});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.border),
      ),
      child: child,
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.inputFormatters,
    this.textInputAction,
    this.icon,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.suffix,
    this.autofillHints,
  });
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final IconData? icon;
  final ValueChanged<String>? onChanged, onSubmitted;
  final bool obscureText;
  final Widget? suffix;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    final red = p.danger;
    return TextFormField(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      obscureText: obscureText,
      autofillHints: autofillHints,
      style: TextStyle(color: p.text),
      cursorColor: p.accent,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: p.muted),
        floatingLabelStyle: TextStyle(color: p.accent),
        prefixIcon: icon == null ? null : Icon(icon, color: p.muted, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: b(p.border),
        enabledBorder: b(p.border),
        focusedBorder: b(p.accent, 1.5),
        errorBorder: b(red),
        focusedErrorBorder: b(red, 1.5),
      ),
    );
  }
}

/// Subtotal / discount / delivery / total card used by cart, checkout and orders.
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.subtotal, required this.discount, required this.shipping});
  final int subtotal, discount, shipping;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget row(String a, String b, {bool bold = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Text(a,
                style: TextStyle(
                    color: bold ? p.text : p.muted,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
            const Spacer(),
            Text(b,
                style: TextStyle(
                    color: color ?? p.text,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                    fontSize: bold ? 18 : 14)),
          ]),
        );
    return SurfaceCard(
      child: Column(children: [
        row('Subtotal', baht(subtotal)),
        if (discount > 0) row('Discount', '-${baht(discount)}', color: p.successText),
        row('Delivery', shipping == 0 ? 'Free' : baht(shipping), color: shipping == 0 ? p.successText : null),
        row('VAT', 'Included'),
        Divider(color: p.border, height: 22),
        row('Total', baht(subtotal - discount + shipping), bold: true),
      ]),
    );
  }
}
