import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';

void openAddresses(BuildContext context) => Navigator.of(context)
    .push(constrainedRoute<void>(const AddressesScreen(), maxWidth: 760));

IconData _labelIcon(String label) => switch (label) {
      'Home' => Icons.home_rounded,
      'Work' => Icons.work_rounded,
      _ => Icons.place_rounded,
    };

/// Address book. With [selectMode] a tap returns the chosen [Address] (checkout).
class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key, this.selectMode = false, this.selectedId});
  final bool selectMode;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);

    void openForm([Address? a]) => Navigator.of(context)
        .push(constrainedRoute<void>(AddressFormScreen(existing: a), maxWidth: 640));

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              RoundIconButton(
                  icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
              const SizedBox(width: 12),
              Expanded(
                child: Text(selectMode ? 'Choose address' : 'Addresses',
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              ),
            ]),
          ),
          Expanded(
            child: ValueListenableBuilder<List<Address>>(
              valueListenable: s.addresses,
              builder: (context, list, _) {
                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.location_off_rounded,
                    title: 'No saved addresses',
                    body: 'Add an address to speed up checkout.',
                    action: PrimaryButton(label: 'Add address', onTap: openForm),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    for (var i = 0; i < list.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: FadeSlideIn(
                          key: ValueKey(list[i].id),
                          index: i,
                          child: _AddressCard(
                            address: list[i],
                            selected: selectMode && list[i].id == selectedId,
                            selectMode: selectMode,
                            onTap: selectMode ? () => Navigator.of(context).pop(list[i]) : null,
                            onEdit: () => openForm(list[i]),
                            onDelete: () => _confirmDelete(context, s, list[i]),
                            onDefault: () {
                              s.setDefaultAddress(list[i].id);
                              toast(context, 'Default address updated');
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    PrimaryButton(
                      label: 'Add new address',
                      icon: Icons.add_location_alt_rounded,
                      height: 52,
                      onTap: openForm,
                    ),
                  ],
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AppState s, Address a) async {
    final p = context.pal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Delete address?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('${a.label} · ${a.line}', style: TextStyle(color: p.muted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: p.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Color(0xFFEF4444)))),
        ],
      ),
    );
    if (ok == true) {
      s.deleteAddress(a.id);
      if (context.mounted) toast(context, 'Address deleted', icon: Icons.delete_outline_rounded);
    }
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.selected,
    required this.selectMode,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onDefault,
  });
  final Address address;
  final bool selected, selectMode;
  final VoidCallback? onTap;
  final VoidCallback onEdit, onDelete, onDefault;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final a = address;
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selected ? p.accent.withValues(alpha: 0.08) : p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? p.accent : p.border, width: selected ? 1.6 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(colors: [p.accent, p.accent2]),
            ),
            child: Icon(_labelIcon(a.label), color: p.onAccent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(children: [
              Text(a.label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              if (a.isDefault) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.accent2.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Default',
                      style: TextStyle(
                          color: p.accent2, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ],
            ]),
          ),
          if (selectMode)
            Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: selected ? p.accent : p.muted),
        ]),
        const SizedBox(height: 12),
        Text('${a.name} · ${a.phone}', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(a.oneLine, style: TextStyle(color: p.muted, height: 1.4)),
        const SizedBox(height: 10),
        Row(children: [
          _TextAction(icon: Icons.edit_rounded, label: 'Edit', onTap: onEdit),
          const SizedBox(width: 6),
          _TextAction(icon: Icons.delete_outline_rounded, label: 'Delete', onTap: onDelete),
          const Spacer(),
          if (!a.isDefault)
            _TextAction(icon: Icons.star_outline_rounded, label: 'Set default', onTap: onDefault),
        ]),
      ]),
    );
    return onTap == null ? card : Pressable(scale: 0.99, onTap: onTap, child: card);
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 17, color: p.accent),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      ),
    );
  }
}

// ───────────────────────── Form ─────────────────────────

class AddressFormScreen extends StatefulWidget {
  const AddressFormScreen({super.key, this.existing});
  final Address? existing;

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  static const _labels = ['Home', 'Work', 'Other'];
  static const _provinces = [
    'Bangkok',
    'Nonthaburi',
    'Pathum Thani',
    'Samut Prakan',
    'Chiang Mai',
    'Phuket',
    'Khon Kaen',
    'Chonburi',
  ];

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _line = TextEditingController(text: widget.existing?.line);
  late final _district = TextEditingController(text: widget.existing?.district);
  late final _province = TextEditingController(text: widget.existing?.province);
  late final _postcode = TextEditingController(text: widget.existing?.postcode);
  late String _label = widget.existing?.label ?? 'Home';
  late bool _default = widget.existing?.isDefault ?? false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _line, _district, _province, _postcode]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v, [String what = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$what is required' : null;

  void _save() {
    if (!_form.currentState!.validate()) return;
    final s = AppScope.of(context);
    final base = widget.existing;
    s.saveAddress(Address(
      id: base?.id ?? s.newAddressId(),
      label: _label,
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      line: _line.text.trim(),
      district: _district.text.trim(),
      province: _province.text.trim(),
      postcode: _postcode.text.trim(),
      isDefault: _default,
    ));
    Navigator.of(context).pop();
    toast(context, base == null ? 'Address added' : 'Address updated');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final editing = widget.existing != null;
    const gap = SizedBox(height: 14);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              RoundIconButton(
                  icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
              const SizedBox(width: 12),
              Text(editing ? 'Edit address' : 'New address',
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            ]),
          ),
          Expanded(
            child: Form(
              key: _form,
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Text('Label', style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Row(children: [
                    for (final l in _labels)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Pressable(
                          onTap: () => setState(() => _label = l),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: _label == l ? p.accent.withValues(alpha: 0.14) : p.surface,
                              border: Border.all(
                                  color: _label == l ? p.accent : p.border,
                                  width: _label == l ? 1.6 : 1),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(_labelIcon(l),
                                  size: 18, color: _label == l ? p.accent : p.muted),
                              const SizedBox(width: 6),
                              Text(l,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: _label == l ? p.accent : p.text)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                  gap,
                  AppTextField(
                    controller: _name,
                    label: 'Full name',
                    icon: Icons.person_outline_rounded,
                    textInputAction: TextInputAction.next,
                    validator: (v) => _required(v, 'Name'),
                  ),
                  gap,
                  AppTextField(
                    controller: _phone,
                    label: 'Phone number',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.length < 9) return 'Enter a valid phone number';
                      return null;
                    },
                  ),
                  gap,
                  AppTextField(
                    controller: _line,
                    label: 'House no., street, building',
                    icon: Icons.home_outlined,
                    maxLines: 2,
                    textInputAction: TextInputAction.next,
                    validator: (v) => _required(v, 'Address'),
                  ),
                  gap,
                  AppTextField(
                    controller: _district,
                    label: 'District / sub-district',
                    icon: Icons.map_outlined,
                    textInputAction: TextInputAction.next,
                    validator: (v) => _required(v, 'District'),
                  ),
                  gap,
                  AppTextField(
                    controller: _province,
                    label: 'Province',
                    icon: Icons.location_city_rounded,
                    textInputAction: TextInputAction.next,
                    validator: (v) => _required(v, 'Province'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final pr in _provinces)
                      Pressable(
                        onTap: () => setState(() => _province.text = pr),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: p.surface2,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.border),
                          ),
                          child: Text(pr, style: TextStyle(color: p.muted, fontSize: 12)),
                        ),
                      ),
                  ]),
                  gap,
                  AppTextField(
                    controller: _postcode,
                    label: 'Postcode',
                    icon: Icons.markunread_mailbox_outlined,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                    validator: (v) => (v ?? '').trim().length == 5 ? null : 'Postcode must be 5 digits',
                  ),
                  const SizedBox(height: 10),
                  SurfaceCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(children: [
                      const Expanded(
                        child: Text('Set as default address',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Switch(
                        value: _default,
                        activeColor: p.accent,
                        onChanged: (v) => setState(() => _default = v),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: editing ? 'Save changes' : 'Save address',
                    height: 54,
                    onTap: _save,
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
