import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../typography.dart';
import '../../widgets/common.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/pills.dart';
import 'admin_portal.dart' show adminError;

const _iconNames = {'bolt': 'Lightning', 'tag': 'Price tag', 'sparkle': 'Sparkle', 'star': 'Star'};

/// Add a home banner (no [banner]) or edit one, with a live preview.
class BannerEditor extends StatefulWidget {
  const BannerEditor({super.key, this.banner, required this.nextOrder});
  final HeroBanner? banner;

  /// Order number for a new banner (after the existing ones).
  final int nextOrder;

  @override
  State<BannerEditor> createState() => _BannerEditorState();
}

class _BannerEditorState extends State<BannerEditor> {
  final _form = GlobalKey<FormState>();
  late final _badge = TextEditingController(text: widget.banner?.badge ?? 'Best deal this month');
  late final _lead = TextEditingController(text: widget.banner?.lead.trim() ?? '');
  late final _highlight = TextEditingController(text: widget.banner?.highlight ?? '');
  late final _subtitle = TextEditingController(text: widget.banner?.subtitle ?? '');
  late final _cta = TextEditingController(text: widget.banner?.cta ?? 'Shop now');
  late final _image = TextEditingController(text: widget.banner?.imageUrl ?? '');
  late final _order =
      TextEditingController(text: (widget.banner?.order ?? widget.nextOrder).toString());

  late String _icon = widget.banner?.icon ?? 'bolt';
  late Category _target = widget.banner?.target ?? Category.laptop;
  late Category _art = widget.banner?.art ?? Category.laptop;
  late bool _active = widget.banner?.active ?? true;
  bool _saving = false;

  bool get _editing => widget.banner != null;

  List<TextEditingController> get _all => [_badge, _lead, _highlight, _subtitle, _cta, _image, _order];

  @override
  void initState() {
    super.initState();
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

  HeroBanner _draft() => HeroBanner(
        id: widget.banner?.id ?? '',
        badge: _badge.text.trim().isEmpty ? 'Gadget Mobile' : _badge.text.trim(),
        lead: _lead.text.trim(),
        highlight: _highlight.text.trim(),
        subtitle: _subtitle.text.trim(),
        cta: _cta.text.trim().isEmpty ? 'Shop now' : _cta.text.trim(),
        icon: _icon,
        target: _target,
        art: _art,
        imageUrl: _image.text.trim(),
        active: _active,
        order: int.tryParse(_order.text.trim()) ?? widget.nextOrder,
      );

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await AppScope.of(context).cloud.saveBanner(_draft());
      if (!mounted) return;
      Navigator.of(context).pop();
      toast(context, _editing ? 'Banner saved' : 'Banner added');
    } catch (e) {
      if (mounted) toast(context, adminError(e), icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this banner?'),
        content: const Text('To take it off Home for a while, switch it to hidden instead.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AppScope.of(context).cloud.deleteBanner(widget.banner!.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      toast(context, 'Banner deleted', icon: Icons.delete_outline_rounded);
    } catch (e) {
      if (mounted) toast(context, adminError(e), icon: Icons.error_outline_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    String? within(String? v, int max) => (v ?? '').trim().length > max ? 'At most $max characters' : null;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Form(
          key: _form,
          // A scroll view that keeps every field built, so Save validates all
          // of them (a ListView drops fields scrolled out of sight).
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PageTitleBar(title: _editing ? 'Edit banner' : 'Add banner'),
            const SizedBox(height: 16),
            Text('Preview', style: AppText.titleSmall.copyWith(color: p.text)),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LayoutBuilder(
                  builder: (context, c) => SizedBox(
                    height: c.maxWidth >= 1100 ? 340 : (c.maxWidth >= 820 ? 300 : 232),
                    child: HeroBannerCard(banner: _draft()),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            AppTextField(
              controller: _badge,
              label: 'Badge, e.g. Best deal this month',
              validator: (v) => within(v, 40),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in _iconNames.entries)
                FilterPill(
                  label: e.value,
                  icon: bannerIcon(e.key),
                  selected: _icon == e.key,
                  onTap: () => setState(() => _icon = e.key),
                ),
            ]),
            const SizedBox(height: 14),
            AppTextField(
              controller: _lead,
              label: 'Headline, first line, e.g. Laptops from',
              validator: (v) => within(v, 40),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _highlight,
              label: 'Headline, highlighted line, e.g. ฿13,900',
              validator: (v) {
                if ((v ?? '').trim().isEmpty && _lead.text.trim().isEmpty) {
                  return 'Write at least one headline line';
                }
                return within(v, 30);
              },
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _subtitle,
              label: 'Subtitle',
              validator: (v) => within(v, 80),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _cta,
              label: 'Button text',
              validator: (v) => within(v, 24),
            ),
            const SizedBox(height: 14),
            Text('Button opens', style: AppText.caption.copyWith(color: p.muted)),
            const SizedBox(height: 6),
            ChipRow(
              labels: const ['Laptops', 'Phones'],
              selected: _target == Category.laptop ? 0 : 1,
              onSelect: (i) => setState(() => _target = i == 0 ? Category.laptop : Category.phone),
            ),
            const SizedBox(height: 14),
            Text('Picture', style: AppText.caption.copyWith(color: p.muted)),
            const SizedBox(height: 6),
            ChipRow(
              labels: const ['Laptop and phones', 'Phones and laptop'],
              selected: _art == Category.laptop ? 0 : 1,
              onSelect: (i) => setState(() => _art = i == 0 ? Category.laptop : Category.phone),
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _image,
              label: 'Or a picture link (https://…), shown instead',
              keyboardType: TextInputType.url,
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty || t.startsWith('https://')) return null;
                return 'Must start with https://';
              },
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _order,
              label: 'Order (lower shows first)',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            const SizedBox(height: 12),
            SurfaceCard(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Live on Home', style: AppText.bodyStrong.copyWith(color: p.text)),
                    Text('Off = saved but not shown',
                        style: AppText.caption.copyWith(color: p.muted)),
                  ]),
                ),
                Switch(
                  value: _active,
                  activeTrackColor: p.accent,
                  onChanged: (v) => setState(() => _active = v),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: _editing ? 'Save banner' : 'Add banner',
              icon: Icons.cloud_done_outlined,
              height: 52,
              loading: _saving,
              onTap: _saving ? null : _save,
            ),
            if (_editing) ...[
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Delete banner',
                filled: false,
                icon: Icons.delete_outline_rounded,
                onTap: _saving ? null : _delete,
              ),
            ],
          ]),
          ),
        ),
      ),
    );
  }
}
