import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../cloud.dart';
import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../typography.dart';
import '../../widgets/common.dart';
import '../../widgets/pills.dart';
import '../../widgets/product_card.dart';
import 'admin_portal.dart' show adminError;

/// Colour pairs for products without photos (painted art) and the glow
/// behind photos: name, accent, accent2.
const _palettes = [
  ('Violet', Color(0xFFA78BFA), Color(0xFF6D28D9)),
  ('Blue', Color(0xFF60A5FA), Color(0xFF8B5CF6)),
  ('Teal', Color(0xFF2DD4BF), Color(0xFF0EA5E9)),
  ('Amber', Color(0xFFFBBF24), Color(0xFFF0ABFC)),
  ('Rose', Color(0xFFFB7185), Color(0xFFA855F7)),
  ('Graphite', Color(0xFF94A3B8), Color(0xFF475569)),
];

/// Add a product (no [product]) or edit one. Saves straight to Firestore.
class ProductEditor extends StatefulWidget {
  const ProductEditor({super.key, this.product, required this.takenIds});
  final Product? product;

  /// Ids already used, so a new product gets a unique one.
  final Set<String> takenIds;

  @override
  State<ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<ProductEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _brand = TextEditingController(text: widget.product?.brand ?? '');
  late final _price = TextEditingController(text: widget.product?.price.toString() ?? '');
  late final _oldPrice = TextEditingController(text: widget.product?.oldPrice?.toString() ?? '');
  late final _stock = TextEditingController(text: widget.product?.stock.toString() ?? '');
  late final _chips = TextEditingController(text: widget.product?.chips.join(', ') ?? '');
  late final _specs = TextEditingController(
      text: widget.product?.specs.entries.map((e) => '${e.key}: ${e.value}').join('\n') ?? '');
  late final _variants = TextEditingController(
      text: widget.product?.variants
              .map((v) => v.delta == 0 ? v.label : '${v.label}: +${v.delta}')
              .join('\n') ??
          '');
  late final _description = TextEditingController(text: widget.product?.description ?? '');
  late final _photos = TextEditingController(text: widget.product?.photos.join('\n') ?? '');

  late Category _category = widget.product?.category ?? Category.phone;
  late bool _secondHand = widget.product?.secondHand ?? false;
  late bool _featured = widget.product?.featured ?? false;
  late bool _active = widget.product?.active ?? true;
  late (Color, Color) _colors = widget.product == null
      ? (_palettes.first.$2, _palettes.first.$3)
      : (widget.product!.accent, widget.product!.accent2);
  bool _saving = false;

  bool get _editing => widget.product != null;

  List<TextEditingController> get _all =>
      [_name, _brand, _price, _oldPrice, _stock, _chips, _specs, _variants, _description, _photos];

  @override
  void initState() {
    super.initState();
    // Keeps the preview card in step with what is typed.
    for (final c in _all) {
      c.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  // ───────────────────────── Parsing ─────────────────────────

  static int? _int(String s) => int.tryParse(s.replaceAll(RegExp(r'[,\s฿]'), ''));

  /// "Label: value" lines → ordered map; lines without ":" are skipped.
  static Map<String, String> _parseSpecs(String text) => {
        for (final line in text.split('\n'))
          if (line.contains(':') && line.split(':').first.trim().isNotEmpty)
            line.substring(0, line.indexOf(':')).trim(): line.substring(line.indexOf(':') + 1).trim(),
      };

  /// "256GB" or "512GB: +9000" lines → variants. Null when a line is wrong.
  static List<Variant>? _parseVariants(String text) {
    final out = <Variant>[];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final i = line.indexOf(':');
      if (i < 0) {
        out.add(Variant(line));
        continue;
      }
      final delta = _int(line.substring(i + 1).replaceAll('+', ''));
      final label = line.substring(0, i).trim();
      if (delta == null || delta < 0 || label.isEmpty) return null;
      out.add(Variant(label, delta));
    }
    return out;
  }

  static List<String> _lines(String text) =>
      [for (final l in text.split('\n')) if (l.trim().isNotEmpty) l.trim()];

  /// The product as typed, or null if a required field is missing or wrong.
  Product? _draft() {
    final name = _name.text.trim(), brand = _brand.text.trim();
    final price = _int(_price.text);
    final stock = _int(_stock.text);
    final variants = _parseVariants(_variants.text);
    if (name.isEmpty || brand.isEmpty || price == null || price <= 0 || stock == null) return null;
    if (variants == null) return null;
    final old = _int(_oldPrice.text);
    final p = widget.product;
    return Product(
      id: p?.id ?? slugFor(name, widget.takenIds),
      brand: brand,
      name: name,
      category: _category,
      price: price,
      oldPrice: (old != null && old > price) ? old : null,
      stock: stock,
      secondHand: _secondHand,
      featured: _featured,
      chips: [
        for (final c in _chips.text.split(',')) if (c.trim().isNotEmpty) c.trim(),
      ].take(4).toList(),
      specs: _parseSpecs(_specs.text),
      variants: variants.isEmpty ? const [Variant('Standard')] : variants,
      description: _description.text.trim(),
      rating: p?.rating ?? 0,
      reviews: p?.reviews ?? 0,
      accent: _colors.$1,
      accent2: _colors.$2,
      photos: _lines(_photos.text),
      active: _active,
    );
  }

  // ───────────────────────── Actions ─────────────────────────

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final product = _draft();
    if (product == null) return;
    setState(() => _saving = true);
    try {
      await AppScope.of(context).cloud.saveProduct(product);
      if (!mounted) return;
      Navigator.of(context).pop();
      toast(context, _editing ? 'Saved ${product.name}' : 'Added ${product.name}');
    } catch (e) {
      if (mounted) toast(context, adminError(e), icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final p = widget.product!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${p.name}?'),
        content: const Text(
            'It disappears from the shop and can’t be brought back. To take it down for a '
            'while, switch it to hidden instead.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AppScope.of(context).cloud.deleteProduct(p.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      toast(context, 'Deleted ${p.name}', icon: Icons.delete_outline_rounded);
    } catch (e) {
      if (mounted) toast(context, adminError(e), icon: Icons.error_outline_rounded);
    }
  }

  // ───────────────────────── Layout ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final draft = _draft();
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Form(
          key: _form,
          child: LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth >= 900;
            final fields = _fields(context);
            final preview = _Preview(product: draft);
            // Keeps every field built, so Save validates all of them.
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PageTitleBar(title: _editing ? 'Edit product' : 'Add product'),
              const SizedBox(height: 16),
              if (wide)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: fields),
                  const SizedBox(width: 24),
                  SizedBox(width: 280, child: preview),
                ])
              else ...[
                fields,
                const SizedBox(height: 20),
                preview,
              ],
            ]),
            );
          }),
        ),
      ),
    );
  }

  Widget _fields(BuildContext context) {
    final p = context.pal;
    String? needed(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
    final digits = [FilteringTextInputFormatter.digitsOnly];

    Widget twoUp(Widget a, Widget b) => LayoutBuilder(
          builder: (context, c) => c.maxWidth >= 520
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: a),
                  const SizedBox(width: 12),
                  Expanded(child: b),
                ])
              : Column(children: [a, const SizedBox(height: 12), b]),
        );

    Widget toggle(String label, String hint, bool value, ValueChanged<bool> onChanged) => SurfaceCard(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: AppText.bodyStrong.copyWith(color: p.text)),
                Text(hint, style: AppText.caption.copyWith(color: p.muted)),
              ]),
            ),
            Switch(value: value, activeTrackColor: p.accent, onChanged: onChanged),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _Section('Basics'),
      AppTextField(
        controller: _name,
        label: 'Product name, e.g. Samsung Galaxy S26',
        validator: (v) => needed(v) ?? ((v!.trim().length > 80) ? 'At most 80 characters' : null),
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: 12),
      twoUp(
        AppTextField(
          controller: _brand,
          label: 'Brand',
          validator: (v) => needed(v) ?? ((v!.trim().length > 40) ? 'At most 40 characters' : null),
          textInputAction: TextInputAction.next,
        ),
        ChipRow(
          labels: const ['Phone', 'Laptop'],
          selected: _category == Category.phone ? 0 : 1,
          onSelect: (i) => setState(() => _category = i == 0 ? Category.phone : Category.laptop),
        ),
      ),
      const _Section('Price and stock'),
      twoUp(
        AppTextField(
          controller: _price,
          label: 'Price (฿)',
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          validator: (v) {
            final n = _int(v ?? '');
            if (n == null || n <= 0) return 'Enter a price';
            if (n > 1000000) return 'At most ฿1,000,000';
            return null;
          },
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          controller: _oldPrice,
          label: 'Old price (฿), optional: shows a discount',
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return null;
            final n = _int(v), price = _int(_price.text);
            if (n == null) return 'Numbers only';
            if (price != null && n <= price) return 'Must be higher than the price';
            return null;
          },
          textInputAction: TextInputAction.next,
        ),
      ),
      const SizedBox(height: 12),
      AppTextField(
        controller: _stock,
        label: 'Units in stock',
        keyboardType: TextInputType.number,
        inputFormatters: digits,
        validator: (v) {
          final n = _int(v ?? '');
          if (n == null) return 'Enter a number (0 = sold out)';
          if (n > 100000) return 'At most 100,000';
          return null;
        },
        textInputAction: TextInputAction.next,
      ),
      const _Section('Details shoppers see'),
      AppTextField(
        controller: _chips,
        label: 'Key specs for the card, comma-separated (up to 4)',
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: 12),
      AppTextField(
        controller: _variants,
        label: 'Configurations, one per line: 256GB, or 512GB: +9000',
        maxLines: 4,
        validator: (v) => _parseVariants(v ?? '') == null
            ? 'Write each line as “Name” or “Name: +price difference”'
            : null,
      ),
      const SizedBox(height: 12),
      AppTextField(
        controller: _specs,
        label: 'Specifications, one per line: Display: 6.7" OLED',
        maxLines: 6,
      ),
      const SizedBox(height: 12),
      AppTextField(controller: _description, label: 'Description', maxLines: 4),
      const _Section('Look'),
      AppTextField(
        controller: _photos,
        label: 'Photo links, one per line (https://…), main photo first',
        maxLines: 3,
        keyboardType: TextInputType.url,
        validator: (v) {
          for (final l in _lines(v ?? '')) {
            if (!l.startsWith('https://') && !l.startsWith('assets/')) {
              return 'Each line must start with https://';
            }
          }
          return null;
        },
      ),
      const SizedBox(height: 12),
      Text('Colours (used when there is no photo)', style: AppText.caption.copyWith(color: p.muted)),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final x in _palettes)
          _Swatch(
            label: x.$1,
            a: x.$2,
            b: x.$3,
            selected: _colors.$1 == x.$2 && _colors.$2 == x.$3,
            onTap: () => setState(() => _colors = (x.$2, x.$3)),
          ),
      ]),
      const _Section('Visibility'),
      toggle('Live in the shop', 'Off = hidden from shoppers', _active, (v) => setState(() => _active = v)),
      const SizedBox(height: 10),
      toggle('Featured on Home', 'Shown in Featured products', _featured, (v) => setState(() => _featured = v)),
      const SizedBox(height: 10),
      toggle('2nd hand', 'Adds a 2nd Hand label', _secondHand, (v) => setState(() => _secondHand = v)),
      const SizedBox(height: 24),
      PrimaryButton(
        label: _editing ? 'Save changes' : 'Add product',
        icon: Icons.cloud_done_outlined,
        height: 52,
        loading: _saving,
        onTap: _saving ? null : _save,
      ),
      if (_editing) ...[
        const SizedBox(height: 10),
        PrimaryButton(
          label: 'Delete product',
          filled: false,
          icon: Icons.delete_outline_rounded,
          onTap: _saving ? null : _delete,
        ),
      ],
    ]);
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Semantics(
          header: true,
          child: Text(title, style: AppText.titleSmall.copyWith(color: context.pal.text)),
        ),
      );
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.a,
    required this.b,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final Color a, b;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      semanticLabel: '$label colours',
      toggled: selected,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? p.accent : p.border, width: selected ? 2 : 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [a, b]),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: AppText.caption.copyWith(color: p.text, fontWeight: kBold)),
        ]),
      ),
    );
  }
}

/// How the product card will look in the shop, updated as you type.
class _Preview extends StatelessWidget {
  const _Preview({required this.product});
  final Product? product;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const width = 260.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Preview', style: AppText.titleSmall.copyWith(color: p.text)),
      const SizedBox(height: 8),
      if (product == null)
        Text('Fill in the name, brand, price and stock to see the card.',
            style: AppText.caption.copyWith(color: p.muted))
      else
        ExcludeSemantics(
          child: IgnorePointer(
            child: SizedBox(
              width: width,
              height: cardHeightFor(width, MediaQuery.textScalerOf(context).scale(1)),
              child: ProductCard(product: product!, heroPrefix: 'admin-preview'),
            ),
          ),
        ),
    ]);
  }
}
