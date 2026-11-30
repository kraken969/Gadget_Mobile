import 'package:flutter/material.dart';

import '../theme.dart';
import '../typography.dart';
import 'common.dart';

/// Compact selectable pill. Shrink-wraps its label (never stretches to fill a row).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      toggled: selected,
      minSize: 48,
      focusRadius: 12,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected ? p.accent2.withValues(alpha: 0.18) : p.surface,
          border: Border.all(color: selected ? p.accent2 : p.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: selected ? p.accent2 : p.muted),
            const SizedBox(width: 5),
          ],
          Text(label,
              style: AppText.label.copyWith(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? p.accent : p.muted,
              )),
        ]),
      ),
    );
  }
}

/// Single-line chip selector (used by My orders). Shrink-wraps each chip; scrolls
/// horizontally on phones and wraps onto lines on wide screens.
class ChipRow extends StatelessWidget {
  const ChipRow({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
    this.leading,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  final IconData? leading;

  Widget _pill(int i) => FilterPill(
        label: labels[i],
        selected: i == selected,
        icon: i == 0 ? leading : null,
        onTap: () => onSelect(i),
      );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 700) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < labels.length; i++) _pill(i),
          ]),
        );
      }
      return SizedBox(
        height: 58,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          itemCount: labels.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => _pill(i),
        ),
      );
    });
  }
}
