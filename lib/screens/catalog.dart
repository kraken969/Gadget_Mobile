import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data.dart';
import '../models.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';

enum _Sort { featured, priceLow, priceHigh, rating }

extension on _Sort {
  String get label => switch (this) {
        _Sort.featured => 'Featured',
        _Sort.priceLow => 'Price: low to high',
        _Sort.priceHigh => 'Price: high to low',
        _Sort.rating => 'Top rated',
      };
}

const _conditions = ['Any condition', 'Brand new', '2nd Hand'];

/// The Condition filter only appears when the catalogue has 2nd-hand items.
final bool _hasSecondHand = kProducts.any((p) => p.secondHand);

/// Price slider range, rounded outwards to ฿1,000 so every product is inside it.
final int _priceLo = (kProducts.map((e) => e.price).reduce(math.min) ~/ 1000) * 1000;
final int _priceHi = ((kProducts.map((e) => e.price).reduce(math.max) + 999) ~/ 1000) * 1000;

/// Quick budget presets: label, min, max (null = open ended).
const _pricePresets = <(String, int?, int?)>[
  ('Under ฿15k', null, 15000),
  ('฿15k – 30k', 15000, 30000),
  ('฿30k +', 30000, null),
];

String _k(int v) => v >= 1000 ? '฿${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k' : '฿$v';

/// Filter state shared by the page, the sidebar and the bottom sheet.
class _Filters extends ChangeNotifier {
  _Filters(this.category, this.brand);
  Category? category;
  String? brand;
  int cond = 0; // 0 any, 1 new, 2 second hand
  _Sort sort = _Sort.featured;
  int? priceMin, priceMax; // null = unbounded

  bool get hasPrice => priceMin != null || priceMax != null;

  void setPrice(int? min, int? max) {
    priceMin = (min == null || min <= _priceLo) ? null : min;
    priceMax = (max == null || max >= _priceHi) ? null : max;
    notifyListeners();
  }

  void setCategory(Category? c) {
    category = c;
    brand = null; // brand list depends on category
    notifyListeners();
  }

  void setBrand(String? b) {
    brand = b;
    notifyListeners();
  }

  void setCond(int c) {
    cond = c;
    notifyListeners();
  }

  void setSort(_Sort s) {
    sort = s;
    notifyListeners();
  }

  void reset(Category? category) {
    this.category = category;
    brand = null;
    cond = 0;
    priceMin = priceMax = null;
    notifyListeners();
  }
}

/// Browse screen. `category == null` shows everything (used for search/brand).
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    required this.category,
    required this.heroPrefix,
    this.autofocus = false,
    this.showBack = false,
    this.initialBrand,
  });
  final Category? category;
  final String heroPrefix;
  final bool autofocus, showBack;
  final String? initialBrand;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  final _query = ValueNotifier<String>(''); // debounced copy of the search text
  Timer? _debounce;
  late final _Filters _f = _Filters(widget.category, widget.initialBrand);

  bool get _showCategory => widget.category == null;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
  }

  /// Re-filters ~200ms after the last keystroke instead of on every one;
  /// clearing the box applies immediately.
  void _onSearchChanged() {
    _debounce?.cancel();
    final text = _search.text.trim().toLowerCase();
    if (text.isEmpty) {
      _query.value = '';
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 200), () => _query.value = text);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _search.dispose();
    _f.dispose();
    super.dispose();
  }

  List<Product> _items() {
    final q = _query.value;
    final list = kProducts.where((e) {
      if (_f.category != null && e.category != _f.category) return false;
      if (_f.brand != null && e.brand != _f.brand) return false;
      if (_f.cond == 1 && e.secondHand) return false;
      if (_f.cond == 2 && !e.secondHand) return false;
      if (_f.priceMin != null && e.price < _f.priceMin!) return false;
      if (_f.priceMax != null && e.price > _f.priceMax!) return false;
      if (q.isNotEmpty &&
          !'${e.brand} ${e.name} ${e.chips.join(' ')}'.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
    switch (_f.sort) {
      case _Sort.featured:
        list.sort((a, b) => (b.featured ? 1 : 0).compareTo(a.featured ? 1 : 0));
      case _Sort.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case _Sort.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case _Sort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _FilterSheet(
        filters: _f,
        showCategory: _showCategory,
        count: () => _items().length,
        noun: () => _f.category?.plural.toLowerCase() ?? 'result',
        defaultCategory: widget.category,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([_f, _query]),
          builder: (context, _) {
            final items = _items();
            return LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= 900;
              final results = _results(context, items, wide);
              if (!wide) return results;
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 268,
                  child: _Sidebar(
                    filters: _f,
                    showCategory: _showCategory,
                    defaultCategory: widget.category,
                  ),
                ),
                Expanded(child: results),
              ]);
            });
          },
        ),
      ),
    );
  }

  Widget _results(BuildContext context, List<Product> items, bool wide) {
    final p = context.pal;
    final title = widget.category?.plural ?? 'Search';
    return CustomScrollView(
      cacheExtent: 600,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(children: [
              if (widget.showBack) ...[
                RoundIconButton(
                    icon: Icons.arrow_back_rounded,
                    semanticLabel: 'Back',
                    onTap: () => Navigator.of(context).pop()),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _query.value.isEmpty
                          ? '${items.length} product${items.length == 1 ? '' : 's'}'
                          : '${items.length} result${items.length == 1 ? '' : 's'} for “${_search.text.trim()}”',
                      style: AppText.caption.copyWith(color: p.muted, fontSize: 14),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _search,
              autofocus: widget.autofocus,
              style: TextStyle(color: p.text),
              cursorColor: p.accent,
              decoration: InputDecoration(
                hintText: 'Search ${widget.category?.plural.toLowerCase() ?? 'laptops, phones, brands'}…',
                hintStyle: TextStyle(color: p.muted),
                prefixIcon: Icon(Icons.search_rounded, color: p.muted),
                suffixIcon: ListenableBuilder(
                  listenable: _search,
                  builder: (_, __) => _search.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: Icon(Icons.close_rounded, color: p.muted),
                          onPressed: _search.clear,
                        ),
                ),
                filled: true,
                fillColor: p.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: p.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: p.accent, width: 1.4),
                ),
              ),
            ),
          ),
        ),
        if (!wide) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(children: [
                Expanded(
                  child: Pressable(
                    onTap: _openFilters,
                    child: _ToolBox(
                      icon: Icons.tune_rounded,
                      label: 'Filters',
                      badge: _activeCount,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PopupMenuButton<_Sort>(
                    initialValue: _f.sort,
                    onSelected: _f.setSort,
                    color: p.surface2,
                    offset: const Offset(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: p.border),
                    ),
                    itemBuilder: (_) => [
                      for (final s in _Sort.values)
                        PopupMenuItem<_Sort>(
                          value: s,
                          child: Text(s.label,
                              style: TextStyle(
                                  fontWeight: s == _f.sort ? FontWeight.w800 : FontWeight.w500,
                                  color: s == _f.sort ? p.accent : p.text)),
                        ),
                    ],
                    child: _ToolBox(icon: Icons.swap_vert_rounded, label: _f.sort.label),
                  ),
                ),
              ]),
            ),
          ),
          if (_activeCount > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (_showCategory && _f.category != null)
                    _ActiveChip(label: _f.category!.plural, onRemove: () => _f.setCategory(null)),
                  if (_f.cond != 0)
                    _ActiveChip(label: _conditions[_f.cond], onRemove: () => _f.setCond(0)),
                  if (_f.brand != null)
                    _ActiveChip(label: _f.brand!, onRemove: () => _f.setBrand(null)),
                  if (_f.hasPrice)
                    _ActiveChip(
                      label: '${_f.priceMin == null ? 'Up' : _k(_f.priceMin!)}'
                          '${_f.priceMin == null ? ' to ' : ' – '}'
                          '${_f.priceMax == null ? 'any' : _k(_f.priceMax!)}',
                      onRemove: () => _f.setPrice(null, null),
                    ),
                  Pressable(
                    onTap: () => _f.reset(widget.category),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Text('Clear all',
                          style: TextStyle(
                              color: p.accent, fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  ),
                ]),
              ),
            ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matches',
              body: 'Try a different keyword or clear a filter.',
              action: PrimaryButton(
                label: 'Reset filters',
                onTap: () {
                  _search.clear();
                  _query.value = '';
                  _f.reset(widget.category);
                },
              ),
            ),
          )
        else
          ProductGridSliver(
            products: items,
            heroPrefix: widget.heroPrefix,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          ),
      ],
    );
  }

  int get _activeCount =>
      (_showCategory && _f.category != null ? 1 : 0) + (_f.brand != null ? 1 : 0) + (_f.cond != 0 ? 1 : 0) + (_f.hasPrice ? 1 : 0);
}

// ───────────────────────── Filter UI ─────────────────────────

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

class _ToolBox extends StatelessWidget {
  const _ToolBox({required this.icon, required this.label, this.badge = 0});
  final IconData icon;
  final String label;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 19, color: p.text),
        const SizedBox(width: 8),
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
        ),
        if (badge > 0) ...[
          const SizedBox(width: 8),
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent),
            child: Text('$badge',
                style: TextStyle(color: p.onAccent, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ],
      ]),
    );
  }
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({required this.label, required this.onRemove});
  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onRemove,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
        decoration: BoxDecoration(
          color: p.accent2.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.accent2.withValues(alpha: 0.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label,
              style: TextStyle(color: p.accent2, fontWeight: FontWeight.w800, fontSize: 12.5)),
          const SizedBox(width: 4),
          Icon(Icons.close_rounded, size: 15, color: p.accent2),
        ]),
      ),
    );
  }
}

/// The filter groups themselves; used by both the sidebar and the bottom sheet.
class _FilterGroups extends StatelessWidget {
  const _FilterGroups({required this.filters, required this.showCategory, required this.includeSort});
  final _Filters filters;
  final bool showCategory, includeSort;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = filters;
    final scope = kProducts.where((e) => f.category == null || e.category == f.category);
    final brands = scope.map((e) => e.brand).toSet().toList()..sort();

    Widget group(String title, List<Widget> pills) => Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title.toUpperCase(),
                style: TextStyle(
                    color: p.muted, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: pills),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (showCategory)
        group('Category', [
          FilterPill(label: 'All', selected: f.category == null, onTap: () => f.setCategory(null)),
          for (final c in Category.values)
            FilterPill(
              label: c.plural,
              icon: c.icon,
              selected: f.category == c,
              onTap: () => f.setCategory(c),
            ),
        ]),
      if (_hasSecondHand)
        group('Condition', [
          for (var i = 0; i < _conditions.length; i++)
            FilterPill(label: _conditions[i], selected: f.cond == i, onTap: () => f.setCond(i)),
        ]),
      _PriceGroup(filters: f),
      group('Brand', [
        FilterPill(label: 'All brands', selected: f.brand == null, onTap: () => f.setBrand(null)),
        for (final b in brands)
          FilterPill(label: b, selected: f.brand == b, onTap: () => f.setBrand(b)),
      ]),
      if (includeSort)
        group('Sort by', [
          for (final s in _Sort.values)
            FilterPill(label: s.label, selected: f.sort == s, onTap: () => f.setSort(s)),
        ]),
    ]);
  }
}

/// Budget filter: quick presets plus a range slider.
class _PriceGroup extends StatelessWidget {
  const _PriceGroup({required this.filters});
  final _Filters filters;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = filters;
    final lo = (f.priceMin ?? _priceLo).clamp(_priceLo, _priceHi);
    final hi = (f.priceMax ?? _priceHi).clamp(_priceLo, _priceHi);
    bool isPreset((String, int?, int?) x) => f.priceMin == x.$2 && f.priceMax == x.$3;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text('PRICE',
                style: AppText.label.copyWith(
                    color: p.muted, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          ),
          Text(
            f.hasPrice ? '${baht(lo)} – ${baht(hi)}' : 'Any price',
            style: AppText.caption.copyWith(color: p.text, fontWeight: FontWeight.w700),
          ),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final x in _pricePresets)
            FilterPill(
              label: x.$1,
              selected: isPreset(x),
              onTap: () => isPreset(x) ? f.setPrice(null, null) : f.setPrice(x.$2, x.$3),
            ),
        ]),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: p.accent,
            inactiveTrackColor: p.border,
            thumbColor: p.accent,
            overlayColor: p.accent.withValues(alpha: 0.15),
            rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 11),
          ),
          child: RangeSlider(
            min: _priceLo.toDouble(),
            max: _priceHi.toDouble(),
            divisions: math.max(1, (_priceHi - _priceLo) ~/ 1000),
            values: RangeValues(lo.toDouble(), hi.toDouble()),
            labels: RangeLabels(baht(lo), baht(hi)),
            semanticFormatterCallback: (v) => baht(v.round()),
            onChanged: (v) => f.setPrice(v.start.round(), v.end.round()),
          ),
        ),
      ]),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.filters, required this.showCategory, required this.defaultCategory});
  final _Filters filters;
  final bool showCategory;
  final Category? defaultCategory;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: ListenableBuilder(
        listenable: filters,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(
                child: Text('Filters',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              Pressable(
                onTap: () => filters.reset(defaultCategory),
                child: Text('Reset',
                    style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontSize: 13.5)),
              ),
            ]),
            const SizedBox(height: 20),
            _FilterGroups(filters: filters, showCategory: showCategory, includeSort: true),
          ]),
        ),
      ),
    );
  }
}

/// 'Show 12 laptops' / 'Show 1 phone' / 'Show 5 results'.
String _applyLabel(int n, String noun) {
  if (noun == 'result') return 'Show $n result${n == 1 ? '' : 's'}';
  final word = n == 1 && noun.endsWith('s') ? noun.substring(0, noun.length - 1) : noun;
  return 'Show $n $word';
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({
    required this.filters,
    required this.showCategory,
    required this.count,
    required this.noun,
    required this.defaultCategory,
  });
  final _Filters filters;
  final bool showCategory;
  final int Function() count;
  final String Function() noun;
  final Category? defaultCategory;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      child: Container(
        decoration: BoxDecoration(
          color: p.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: p.border),
        ),
        child: ListenableBuilder(
          listenable: filters,
          builder: (context, _) => Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
              child: Row(children: [
                const Expanded(
                  child: Text('Filters',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ),
                TextButton(
                  onPressed: () => filters.reset(defaultCategory),
                  child: Text('Reset',
                      style: TextStyle(color: p.accent, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: _FilterGroups(
                    filters: filters, showCategory: showCategory, includeSort: false),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                  20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: p.border))),
              child: PrimaryButton(
                label: _applyLabel(count(), noun()),
                height: 52,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ]),
        ),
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
