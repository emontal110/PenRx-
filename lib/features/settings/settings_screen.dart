import 'package:flutter/material.dart';
import '../../core/models/models.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../prescriptions/live_prescription_preview.dart';
import 'other_settings_tab.dart';

class SettingsScreen extends StatefulWidget {
  final AppController controller;
  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _subTab = 0; // 0: هوية الروشتة | 1: العيادة والفروع | 2: إعدادات أخرى

  // حقول هوية الروشتة
  late TextEditingController _clinicArCtrl;
  late TextEditingController _clinicEnCtrl;
  late TextEditingController _docArCtrl;
  late TextEditingController _titleArCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _addrCtrl;
  late TextEditingController _hoursCtrl;
  late TextEditingController _footerCtrl;
  late TextEditingController _examFeeCtrl;
  late TextEditingController _reExamFeeCtrl;
  late TextEditingController _consultFeeCtrl;

  // إضافة فرع أو مستخدم جديد
  final TextEditingController _branchNameCtrl = TextEditingController();
  final TextEditingController _branchAddrCtrl = TextEditingController();
  final TextEditingController _staffNameCtrl = TextEditingController();
  String _newStaffRole = 'RECEPTIONIST';

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _clinicArCtrl = TextEditingController(text: s.clinicNameAr);
    _clinicEnCtrl = TextEditingController(text: s.clinicNameEn);
    _docArCtrl = TextEditingController(text: s.doctorNameAr);
    _titleArCtrl = TextEditingController(text: s.doctorTitleAr);
    _phoneCtrl = TextEditingController(text: s.phone);
    _addrCtrl = TextEditingController(text: s.address);
    _hoursCtrl = TextEditingController(text: s.workingHours);
    _footerCtrl = TextEditingController(text: s.footerNotes);
    _examFeeCtrl = TextEditingController(text: s.defaultExamFee.toStringAsFixed(0));
    _reExamFeeCtrl = TextEditingController(text: s.defaultReExamFee.toStringAsFixed(0));
    _consultFeeCtrl = TextEditingController(text: s.defaultConsultationFee.toStringAsFixed(0));
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isMobile = MediaQuery.of(context).size.width < 600;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'الإعدادات',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: isMobile ? 18 : 21, fontWeight: FontWeight.w900, color: palette.textPrimary),
          ),
          const SizedBox(height: 12),
          if (widget.controller.isReceptionDevice) ...[
            OtherSettingsTab(controller: widget.controller),
          ] else ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _tabBtn(palette, 0, 'هوية الروشتة', Icons.palette_outlined),
                  if (widget.controller.isOwnerDoctor) ...[
                    const SizedBox(width: 8),
                    _tabBtn(palette, 1, 'العيادة والفروع', Icons.account_tree_outlined),
                  ],
                  const SizedBox(width: 8),
                  _tabBtn(palette, 2, 'إعدادات أخرى', Icons.tune_rounded),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_subTab == 0) _buildIdentityAndTemplatesTab(palette),
            if (_subTab == 1 && widget.controller.isOwnerDoctor) _buildClinicModeBranchesStaffTab(palette),
            if (_subTab == 2 || (_subTab == 1 && !widget.controller.isOwnerDoctor))
              OtherSettingsTab(controller: widget.controller),
          ],
        ],
      ),
    );
  }

  Widget _tabBtn(AppPalette palette, int idx, String label, IconData icon) {
    final active = _subTab == idx;
    return ChoiceChip(
      avatar: Icon(icon, size: 17, color: active ? Colors.white : palette.textSecondary),
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
          color: active ? Colors.white : palette.textSecondary,
        ),
      ),
      selected: active,
      selectedColor: palette.primaryEmerald,
      backgroundColor: palette.bgElevated,
      side: BorderSide(color: active ? palette.primaryEmerald : palette.borderSubtle),
      showCheckmark: false,
      onSelected: (_) => setState(() => _subTab = idx),
    );
  }

  Future<void> _openCustomColorPickerDialog(ClinicIdentitySettings s) async {
    Color current;
    try {
      final hex = s.primaryColorHex.replaceAll('#', '');
      current = Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      current = const Color(0xFF1E3A5F);
    }
    var hsv = HSVColor.fromColor(current);
    final hexCtrl = TextEditingController(text: s.primaryColorHex.toUpperCase());

    const quickSwatches = [
      Color(0xFF1E3A5F),
      Color(0xFF0F766E),
      Color(0xFF10B981),
      Color(0xFF0284C7),
      Color(0xFF1D4ED8),
      Color(0xFF4F46E5),
      Color(0xFF7C3AED),
      Color(0xFFBE185D),
      Color(0xFFDC2626),
      Color(0xFFB45309),
      Color(0xFFD4AF37),
      Color(0xFF334155),
    ];

    String toHex(Color c) {
      final rgb = c.toARGB32() & 0x00FFFFFF;
      return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
    }

    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final previewColor = hsv.toColor();
            return AlertDialog(
              title: const Text('تخصيص لون الروشتة', style: TextStyle(fontWeight: FontWeight.w900)),
              content: SizedBox(
                width: 340,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: previewColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          toHex(previewColor),
                          style: TextStyle(
                            color: previewColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: quickSwatches.map((sw) {
                          final selected = toHex(sw) == toHex(previewColor);
                          return InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () {
                              setDialogState(() {
                                hsv = HSVColor.fromColor(sw);
                                hexCtrl.text = toHex(sw);
                              });
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: sw,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected ? Colors.white : Colors.black26,
                                  width: selected ? 2.5 : 1,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      const Text('درجة اللون (Hue)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Slider(
                        value: hsv.hue,
                        min: 0,
                        max: 360,
                        activeColor: previewColor,
                        onChanged: (v) {
                          setDialogState(() {
                            hsv = hsv.withHue(v);
                            hexCtrl.text = toHex(hsv.toColor());
                          });
                        },
                      ),
                      const Text('التشبع (Saturation)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Slider(
                        value: hsv.saturation,
                        min: 0,
                        max: 1,
                        activeColor: previewColor,
                        onChanged: (v) {
                          setDialogState(() {
                            hsv = hsv.withSaturation(v);
                            hexCtrl.text = toHex(hsv.toColor());
                          });
                        },
                      ),
                      const Text('السطوع (Brightness)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Slider(
                        value: hsv.value,
                        min: 0.15,
                        max: 1,
                        activeColor: previewColor,
                        onChanged: (v) {
                          setDialogState(() {
                            hsv = hsv.withValue(v);
                            hexCtrl.text = toHex(hsv.toColor());
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: hexCtrl,
                        decoration: const InputDecoration(
                          labelText: 'كود اللون (Hex)',
                          hintText: '#1E3A5F',
                          isDense: true,
                        ),
                        onChanged: (val) {
                          final cleaned = val.trim().replaceAll('#', '');
                          if (RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(cleaned)) {
                            setDialogState(() {
                              hsv = HSVColor.fromColor(Color(int.parse('FF$cleaned', radix: 16)));
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(toHex(previewColor)),
                  child: const Text('تطبيق اللون'),
                ),
              ],
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      widget.controller.updateSettings(s.copyWith(primaryColorHex: picked));
    }
  }

  Widget _buildIdentityAndTemplatesTab(AppPalette palette) {
    final s = widget.controller.settings;
    final isMobile = MediaQuery.of(context).size.width < 640;

    final clinicArField = TextField(controller: _clinicArCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'اسم العيادة (عربي)'));
    final clinicEnField = TextField(controller: _clinicEnCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'اسم العيادة (إنجليزي)'));
    final docArField = TextField(controller: _docArCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'اسم الطبيب'));
    final titleArField = TextField(controller: _titleArCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'الدرجة العلمية / اللقب'));
    final phoneField = TextField(controller: _phoneCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'هاتف العيادة'));
    final addrField = TextField(controller: _addrCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'عنوان العيادة'));
    final hoursField = TextField(controller: _hoursCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'مواعيد العمل'));
    final footerField = TextField(controller: _footerCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'تذييل الروشتة'));

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 14 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('هوية العيادة وتصميم الروشتة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: palette.textPrimary)),
            const SizedBox(height: 12),
            if (isMobile) ...[
              clinicArField,
              const SizedBox(height: 10),
              clinicEnField,
              const SizedBox(height: 10),
              docArField,
              const SizedBox(height: 10),
              titleArField,
            ] else ...[
              Row(children: [Expanded(child: clinicArField), const SizedBox(width: 10), Expanded(child: clinicEnField)]),
              const SizedBox(height: 10),
              Row(children: [Expanded(child: docArField), const SizedBox(width: 10), Expanded(child: titleArField)]),
            ],
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: MedicalSpecialties.all.contains(s.specialtyAr) ? s.specialtyAr : MedicalSpecialties.all.first,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'التخصص الطبي'),
              items: MedicalSpecialties.all.map((sp) => DropdownMenuItem(value: sp, child: Text(sp, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) {
                if (v != null) widget.controller.updateSettings(s.copyWith(specialtyAr: v));
              },
            ),
            const SizedBox(height: 10),
            if (isMobile) ...[
              phoneField,
              const SizedBox(height: 10),
              addrField,
              const SizedBox(height: 10),
              hoursField,
              const SizedBox(height: 10),
              footerField,
            ] else ...[
              Row(children: [Expanded(child: phoneField), const SizedBox(width: 10), Expanded(child: addrField)]),
              const SizedBox(height: 10),
              Row(children: [Expanded(child: hoursField), const SizedBox(width: 10), Expanded(child: footerField)]),
            ],
            const SizedBox(height: 14),
            Text('ألوان الهوية:', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...PrescriptionTemplateCatalog.colorPresets.map((c) {
                  final hex = c['hex']!;
                  final color = Color(int.parse('FF${hex.replaceAll("#", "")}', radix: 16));
                  return ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: color, radius: 8),
                    label: Text(c['name']!),
                    selected: s.primaryColorHex.toUpperCase() == hex.toUpperCase(),
                    onSelected: (_) => widget.controller.updateSettings(s.copyWith(primaryColorHex: hex)),
                  );
                }),
                Builder(
                  builder: (_) {
                    final isPreset = PrescriptionTemplateCatalog.colorPresets.any(
                      (c) => c['hex']!.toUpperCase() == s.primaryColorHex.toUpperCase(),
                    );
                    Color customColor;
                    try {
                      customColor = Color(int.parse('FF${s.primaryColorHex.replaceAll("#", "")}', radix: 16));
                    } catch (_) {
                      customColor = palette.primaryEmerald;
                    }
                    return ChoiceChip(
                      avatar: isPreset
                          ? Icon(Icons.color_lens_outlined, size: 16, color: palette.primaryEmerald)
                          : CircleAvatar(backgroundColor: customColor, radius: 8),
                      label: Text(isPreset ? 'تخصيص لون...' : 'مخصص (${s.primaryColorHex.toUpperCase()})'),
                      selected: !isPreset,
                      onSelected: (_) => _openCustomColorPickerDialog(s),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('مقاس الورق:', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['A5', 'A6', 'A4', 'B5'].map((sz) => ChoiceChip(
                    label: Text(sz),
                    selected: s.paperSize == sz,
                    onSelected: (_) => widget.controller.updateSettings(s.copyWith(paperSize: sz)),
                  )).toList(),
            ),
            const SizedBox(height: 14),
            Text('قوالب الروشتات (11):', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PrescriptionTemplateCatalog.templates.map((tpl) {
                final accentHex = (tpl['accent'] ?? '#1E3A5F').replaceAll('#', '');
                final accentColor = Color(int.parse('FF$accentHex', radix: 16));
                return ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: accentColor, radius: 7),
                  label: Text(tpl['nameAr']!),
                  selected: s.templateId == tpl['id'],
                  onSelected: (_) => widget.controller.updateSettings(
                    s.copyWith(
                      templateId: tpl['id'],
                      primaryColorHex: tpl['accent'] ?? s.primaryColorHex,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text('معاينة القالب (${s.paperSize}):', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(isMobile ? 6 : 12),
              decoration: BoxDecoration(
                color: palette.bgElevated,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.borderSubtle),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: InteractiveViewer(
                    minScale: 0.85,
                    maxScale: 2.2,
                    child: LivePrescriptionPreviewCard(
                      settings: s.copyWith(
                        clinicNameAr: _clinicArCtrl.text.trim().isEmpty ? s.clinicNameAr : _clinicArCtrl.text.trim(),
                        clinicNameEn: _clinicEnCtrl.text.trim().isEmpty ? s.clinicNameEn : _clinicEnCtrl.text.trim(),
                        doctorNameAr: _docArCtrl.text.trim().isEmpty ? s.doctorNameAr : _docArCtrl.text.trim(),
                        doctorTitleAr: _titleArCtrl.text.trim().isEmpty ? s.doctorTitleAr : _titleArCtrl.text.trim(),
                        phone: _phoneCtrl.text.trim().isEmpty ? s.phone : _phoneCtrl.text.trim(),
                        address: _addrCtrl.text.trim().isEmpty ? s.address : _addrCtrl.text.trim(),
                        workingHours: _hoursCtrl.text.trim().isEmpty ? s.workingHours : _hoursCtrl.text.trim(),
                        footerNotes: _footerCtrl.text.trim().isEmpty ? s.footerNotes : _footerCtrl.text.trim(),
                      ),
                      patient: const PatientVitals(
                        name: 'أحمد محمد علي',
                        age: '34 سنة',
                        gender: 'MALE',
                        phone: '01012345678',
                        weightKg: '78',
                        bloodPressure: '120/80',
                      ),
                      items: const [
                        PrescribedItem(
                          id: 'preview-1',
                          tradeName: 'Augmentin 1g Tab',
                          arabicName: 'أوجمنتين 1 جم',
                          genericName: 'Amoxicillin + Clavulanic Acid',
                          form: 'قرص',
                          dosage: '1 جم',
                          frequency: 'قرص كل 12 ساعة',
                          duration: '7 أيام',
                          timing: 'بعد الأكل',
                          quantity: '1 علبة',
                          notes: '',
                        ),
                        PrescribedItem(
                          id: 'preview-2',
                          tradeName: 'Panadol Extra Tab',
                          arabicName: 'بنادول إكسترا',
                          genericName: 'Paracetamol + Caffeine',
                          form: 'قرص',
                          dosage: '500 مجم',
                          frequency: 'عند اللزوم كل 8 ساعات',
                          duration: '5 أيام',
                          timing: 'بعد الأكل',
                          quantity: '1 علبة',
                          notes: '',
                        ),
                      ],
                      generalNotes: 'الراحة التامة والإكثار من شرب السوائل الدافئة.',
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: isMobile ? double.infinity : null,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await widget.controller.updateSettings(s.copyWith(
                    clinicNameAr: _clinicArCtrl.text.trim(),
                    clinicNameEn: _clinicEnCtrl.text.trim(),
                    doctorNameAr: _docArCtrl.text.trim(),
                    doctorTitleAr: _titleArCtrl.text.trim(),
                    phone: _phoneCtrl.text.trim(),
                    address: _addrCtrl.text.trim(),
                    workingHours: _hoursCtrl.text.trim(),
                    footerNotes: _footerCtrl.text.trim(),
                  ));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ الهوية والقالب بنجاح')));
                  }
                },
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('حفظ إعدادات الروشتة'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveExamFees() {
    final ctrl = widget.controller;
    ctrl.updateSettings(ctrl.settings.copyWith(
      defaultExamFee: double.tryParse(_examFeeCtrl.text) ?? 250,
      defaultReExamFee: double.tryParse(_reExamFeeCtrl.text) ?? 100,
      defaultConsultationFee: double.tryParse(_consultFeeCtrl.text) ?? 0,
    ));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ أسعار الكشوفات')),
    );
  }

  Widget _buildFeeInputBox(
    AppPalette palette, {
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.bgElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: palette.textPrimary,
            ),
            decoration: const InputDecoration(
              isDense: true,
              suffixText: 'ج.م',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClinicModeBranchesStaffTab(AppPalette palette) {
    final ctrl = widget.controller;
    final s = ctrl.settings;
    final isMobile = MediaQuery.of(context).size.width < 640;
    return Column(
      children: [
        // 1. كارد وضع الطبيب المنفرد
        Card(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 14 : 18),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.primaryEmerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.person_outline_rounded, color: palette.primaryEmerald),
              ),
              title: Text(
                'وضع الطبيب المنفرد',
                style: TextStyle(fontWeight: FontWeight.w900, color: palette.textPrimary),
              ),
              subtitle: const Text('إخفاء شاشة الاستقبال والطابور والاكتفاء بواجهة الطبيب'),
              value: s.soloClinicMode,
              onChanged: (v) => ctrl.updateSettings(s.copyWith(soloClinicMode: v)),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2. كارد الأسعار الافتراضية بتنسيق مميز
        Card(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 14 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: palette.royalGold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(Icons.payments_outlined, color: palette.royalGold, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الأسعار الافتراضية للكشوفات',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary),
                          ),
                          Text(
                            'تُطبق تلقائياً عند تسجيل المرضى في الاستقبال',
                            style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: palette.royalGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: palette.royalGold.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        'ج.م',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: palette.royalGold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (isMobile) ...[
                  _buildFeeInputBox(
                    palette,
                    controller: _examFeeCtrl,
                    label: 'رسوم الكشف',
                    icon: Icons.medical_services_outlined,
                    accentColor: palette.primaryEmerald,
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: _buildFeeInputBox(
                        palette,
                        controller: _reExamFeeCtrl,
                        label: 'إعادة الكشف',
                        icon: Icons.replay_rounded,
                        accentColor: palette.accentCyan,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildFeeInputBox(
                        palette,
                        controller: _consultFeeCtrl,
                        label: 'استشارة',
                        icon: Icons.chat_bubble_outline_rounded,
                        accentColor: palette.royalGold,
                      ),
                    ),
                  ]),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: _buildFeeInputBox(
                          palette,
                          controller: _examFeeCtrl,
                          label: 'رسوم الكشف',
                          icon: Icons.medical_services_outlined,
                          accentColor: palette.primaryEmerald,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildFeeInputBox(
                          palette,
                          controller: _reExamFeeCtrl,
                          label: 'إعادة الكشف',
                          icon: Icons.replay_rounded,
                          accentColor: palette.accentCyan,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildFeeInputBox(
                          palette,
                          controller: _consultFeeCtrl,
                          label: 'استشارة',
                          icon: Icons.chat_bubble_outline_rounded,
                          accentColor: palette.royalGold,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: SizedBox(
                    width: isMobile ? double.infinity : null,
                    child: ElevatedButton.icon(
                      onPressed: _saveExamFees,
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text('حفظ أسعار الكشوفات'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 14 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المستخدمون والصلاحيات', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                const SizedBox(height: 10),
                ...ctrl.staffProfiles.map((st) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(st.role == 'RECEPTIONIST' ? Icons.support_agent_rounded : Icons.medical_information_rounded, color: palette.primaryEmerald),
                      title: Text(st.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${st.roleAr} • ${st.specialty}'),
                      trailing: ctrl.activeStaffId == st.id
                          ? Chip(label: const Text('نشط'), backgroundColor: palette.primaryEmerald.withValues(alpha: 0.2))
                          : OutlinedButton(onPressed: () => ctrl.switchActiveStaff(st.id), child: const Text('تبديل')),
                    )),
                const Divider(),
                if (isMobile) ...[
                  TextField(controller: _staffNameCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم / الطبيب الجديد')),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _newStaffRole,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'الصلاحية'),
                        items: const [
                          DropdownMenuItem(value: 'DOCTOR', child: Text('طبيب')),
                          DropdownMenuItem(value: 'RECEPTIONIST', child: Text('موظف استقبال')),
                          DropdownMenuItem(value: 'ASSISTANT', child: Text('طبيب مساعد')),
                        ],
                        onChanged: (v) => setState(() => _newStaffRole = v ?? 'RECEPTIONIST'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        if (_staffNameCtrl.text.trim().isEmpty) return;
                        ctrl.addStaffProfile(ClinicStaffProfile(
                          id: 'USR-${DateTime.now().millisecondsSinceEpoch}',
                          fullName: _staffNameCtrl.text.trim(),
                          role: _newStaffRole,
                          specialty: s.specialtyAr,
                          branchId: ctrl.activeBranchId,
                        ));
                        _staffNameCtrl.clear();
                      },
                      child: const Text('إضافة'),
                    ),
                  ]),
                ] else
                  Row(
                    children: [
                      Expanded(flex: 2, child: TextField(controller: _staffNameCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم / الطبيب الجديد'))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _newStaffRole,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'الصلاحية'),
                          items: const [
                            DropdownMenuItem(value: 'DOCTOR', child: Text('طبيب')),
                            DropdownMenuItem(value: 'RECEPTIONIST', child: Text('موظف استقبال')),
                            DropdownMenuItem(value: 'ASSISTANT', child: Text('طبيب مساعد')),
                          ],
                          onChanged: (v) => setState(() => _newStaffRole = v ?? 'RECEPTIONIST'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (_staffNameCtrl.text.trim().isEmpty) return;
                          ctrl.addStaffProfile(ClinicStaffProfile(
                            id: 'USR-${DateTime.now().millisecondsSinceEpoch}',
                            fullName: _staffNameCtrl.text.trim(),
                            role: _newStaffRole,
                            specialty: s.specialtyAr,
                            branchId: ctrl.activeBranchId,
                          ));
                          _staffNameCtrl.clear();
                        },
                        child: const Text('إضافة'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 14 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('فروع العيادة (${ctrl.branches.length})', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                ...ctrl.branches.map((b) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(b.isDefault ? Icons.star_rounded : Icons.location_on_outlined, color: AppColors.vipGold),
                      title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(b.address),
                    )),
                if (isMobile) ...[
                  TextField(controller: _branchNameCtrl, decoration: const InputDecoration(labelText: 'اسم الفرع')),
                  const SizedBox(height: 8),
                  TextField(controller: _branchAddrCtrl, decoration: const InputDecoration(labelText: 'عنوان الفرع')),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_branchNameCtrl.text.trim().isEmpty) return;
                        ctrl.updateBranches([
                          ...ctrl.branches,
                          ClinicBranch(
                            id: 'BR-${DateTime.now().millisecondsSinceEpoch}',
                            name: _branchNameCtrl.text.trim(),
                            address: _branchAddrCtrl.text.trim(),
                            phone: s.phone,
                          ),
                        ]);
                        _branchNameCtrl.clear();
                        _branchAddrCtrl.clear();
                      },
                      child: const Text('إضافة فرع'),
                    ),
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _branchNameCtrl, decoration: const InputDecoration(labelText: 'اسم الفرع'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _branchAddrCtrl, decoration: const InputDecoration(labelText: 'عنوان الفرع'))),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (_branchNameCtrl.text.trim().isEmpty) return;
                          ctrl.updateBranches([
                            ...ctrl.branches,
                            ClinicBranch(
                              id: 'BR-${DateTime.now().millisecondsSinceEpoch}',
                              name: _branchNameCtrl.text.trim(),
                              address: _branchAddrCtrl.text.trim(),
                              phone: s.phone,
                            ),
                          ]);
                          _branchNameCtrl.clear();
                          _branchAddrCtrl.clear();
                        },
                        child: const Text('إضافة فرع'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
