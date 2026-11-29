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
  int _subTab = 0; // 0: ظ‡ظˆظٹط© ط§ظ„ط±ظˆط´طھط© | 1: ط§ظ„ط¹ظٹط§ط¯ط© ظˆط§ظ„ظپط±ظˆط¹ | 2: ط¥ط¹ط¯ط§ط¯ط§طھ ط£ط®ط±ظ‰

  // ط­ظ‚ظˆظ„ ظ‡ظˆظٹط© ط§ظ„ط±ظˆط´طھط©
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

  // ط¥ط¶ط§ظپط© ظپط±ط¹ ط£ظˆ ظ…ط³طھط®ط¯ظ… ط¬ط¯ظٹط¯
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
            'ط§ظ„ط¥ط¹ط¯ط§ط¯ط§طھ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: isMobile ? 18 : 21, fontWeight: FontWeight.w900, color: palette.textPrimary),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _tabBtn(palette, 0, 'ظ‡ظˆظٹط© ط§ظ„ط±ظˆط´طھط©', Icons.palette_outlined),
                const SizedBox(width: 8),
                _tabBtn(palette, 1, 'ط§ظ„ط¹ظٹط§ط¯ط© ظˆط§ظ„ظپط±ظˆط¹', Icons.account_tree_outlined),
                const SizedBox(width: 8),
                _tabBtn(palette, 2, 'ط¥ط¹ط¯ط§ط¯ط§طھ ط£ط®ط±ظ‰', Icons.tune_rounded),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_subTab == 0) _buildIdentityAndTemplatesTab(palette),
          if (_subTab == 1) _buildClinicModeBranchesStaffTab(palette),
          if (_subTab == 2) OtherSettingsTab(controller: widget.controller),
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

  Widget _buildIdentityAndTemplatesTab(AppPalette palette) {
    final s = widget.controller.settings;
    final isMobile = MediaQuery.of(context).size.width < 640;

    final clinicArField = TextField(controller: _clinicArCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ط¹ظٹط§ط¯ط© (ط¹ط±ط¨ظٹ)'));
    final clinicEnField = TextField(controller: _clinicEnCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ط¹ظٹط§ط¯ط© (ط¥ظ†ط¬ظ„ظٹط²ظٹ)'));
    final docArField = TextField(controller: _docArCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ط·ط¨ظٹط¨'));
    final titleArField = TextField(controller: _titleArCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ط§ظ„ط¯ط±ط¬ط© ط§ظ„ط¹ظ„ظ…ظٹط© / ط§ظ„ظ„ظ‚ط¨'));
    final phoneField = TextField(controller: _phoneCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ظ‡ط§طھظپ ط§ظ„ط¹ظٹط§ط¯ط©'));
    final addrField = TextField(controller: _addrCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ط¹ظ†ظˆط§ظ† ط§ظ„ط¹ظٹط§ط¯ط©'));
    final hoursField = TextField(controller: _hoursCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'ظ…ظˆط§ط¹ظٹط¯ ط§ظ„ط¹ظ…ظ„'));
    final footerField = TextField(controller: _footerCtrl, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'طھط°ظٹظٹظ„ ط§ظ„ط±ظˆط´طھط©'));

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 14 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ظ‡ظˆظٹط© ط§ظ„ط¹ظٹط§ط¯ط© ظˆطھطµظ…ظٹظ… ط§ظ„ط±ظˆط´طھط©', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: palette.textPrimary)),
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
              decoration: const InputDecoration(labelText: 'ط§ظ„طھط®طµطµ ط§ظ„ط·ط¨ظٹ'),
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
            Text('ط£ظ„ظˆط§ظ† ط§ظ„ظ‡ظˆظٹط©:', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PrescriptionTemplateCatalog.colorPresets.map((c) {
                final hex = c['hex']!;
                final color = Color(int.parse('FF${hex.replaceAll("#", "")}', radix: 16));
                return ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: color, radius: 8),
                  label: Text(c['name']!),
                  selected: s.primaryColorHex == hex,
                  onSelected: (_) => widget.controller.updateSettings(s.copyWith(primaryColorHex: hex)),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text('ظ…ظ‚ط§ط³ ط§ظ„ظˆط±ظ‚:', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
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
            Text('ظ‚ظˆط§ظ„ط¨ ط§ظ„ط±ظˆط´طھط§طھ (10):', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: PrescriptionTemplateCatalog.templates.map((tpl) {
                  final accentHex = (tpl['accent'] ?? '#10B981').replaceAll('#', '');
                  final accentColor = Color(int.parse('FF$accentHex', radix: 16));
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: accentColor, radius: 7),
                      label: Text(tpl['nameAr']!),
                      selected: s.templateId == tpl['id'],
                      onSelected: (_) => widget.controller.updateSettings(s.copyWith(templateId: tpl['id'])),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Text('ظ…ط¹ط§ظٹظ†ط© ط§ظ„ظ‚ط§ظ„ط¨:', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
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
                        name: 'ط£ط­ظ…ط¯ ظ…ط­ظ…ط¯ ط¹ظ„ظٹ',
                        age: '34 ط³ظ†ط©',
                        gender: 'MALE',
                        phone: '01012345678',
                        weightKg: '78',
                        bloodPressure: '120/80',
                      ),
                      items: const [
                        PrescribedItem(
                          id: 'preview-1',
                          tradeName: 'Augmentin 1g Tab',
                          arabicName: 'ط£ظˆط¬ظ…ظ†طھظٹظ† 1 ط¬ظ…',
                          genericName: 'Amoxicillin + Clavulanic Acid',
                          form: 'ظ‚ط±طµ',
                          dosage: '1 ط¬ظ…',
                          frequency: 'ظ‚ط±طµ ظƒظ„ 12 ط³ط§ط¹ط©',
                          duration: '7 ط£ظٹط§ظ…',
                          timing: 'ط¨ط¹ط¯ ط§ظ„ط£ظƒظ„',
                          quantity: '1 ط¹ظ„ط¨ط©',
                          notes: '',
                        ),
                        PrescribedItem(
                          id: 'preview-2',
                          tradeName: 'Panadol Extra Tab',
                          arabicName: 'ط¨ظ†ط§ط¯ظˆظ„ ط¥ظƒط³طھط±ط§',
                          genericName: 'Paracetamol + Caffeine',
                          form: 'ظ‚ط±طµ',
                          dosage: '500 ظ…ط¬ظ…',
                          frequency: 'ط¹ظ†ط¯ ط§ظ„ظ„ط²ظˆظ… ظƒظ„ 8 ط³ط§ط¹ط§طھ',
                          duration: '5 ط£ظٹط§ظ…',
                          timing: 'ط¨ط¹ط¯ ط§ظ„ط£ظƒظ„',
                          quantity: '1 ط¹ظ„ط¨ط©',
                          notes: '',
                        ),
                      ],
                      generalNotes: 'ط§ظ„ط±ط§ط­ط© ط§ظ„طھط§ظ…ط© ظˆط§ظ„ط¥ظƒط«ط§ط± ظ…ظ† ط´ط±ط¨ ط§ظ„ط³ظˆط§ط¦ظ„ ط§ظ„ط¯ط§ظپط¦ط©.',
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
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('طھظ… ط­ظپط¸ ط§ظ„ظ‡ظˆظٹط© ظˆط§ظ„ظ‚ط§ظ„ط¨ ط¨ظ†ط¬ط§ط­')));
                  }
                },
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('ط­ظپط¸ ط¥ط¹ط¯ط§ط¯ط§طھ ط§ظ„ط±ظˆط´طھط©'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClinicModeBranchesStaffTab(AppPalette palette) {
    final ctrl = widget.controller;
    final s = ctrl.settings;
    final isMobile = MediaQuery.of(context).size.width < 640;
    return Column(
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 14 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ظˆط¶ط¹ ط§ظ„ط·ط¨ظٹط¨ ط§ظ„ظ…ظ†ظپط±ط¯', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('ط¥ط®ظپط§ط، ط´ط§ط´ط© ط§ظ„ط§ط³طھظ‚ط¨ط§ظ„ ظˆط§ظ„ط·ط§ط¨ظˆط±'),
                  value: s.soloClinicMode,
                  onChanged: (v) => ctrl.updateSettings(s.copyWith(soloClinicMode: v)),
                ),
                const Divider(),
                Text('ط§ظ„ط£ط³ط¹ط§ط± ط§ظ„ط§ظپطھط±ط§ط¶ظٹط© (ط¬.ظ…):', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                const SizedBox(height: 10),
                if (isMobile) ...[
                  Row(children: [
                    Expanded(child: TextField(controller: _examFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ط§ظ„ظƒط´ظپ'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _reExamFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ط§ظ„ط¥ط¹ط§ط¯ط©'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _consultFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ط§ظ„ط§ط³طھط´ط§ط±ط©'))),
                  ]),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        ctrl.updateSettings(s.copyWith(
                          defaultExamFee: double.tryParse(_examFeeCtrl.text) ?? 250,
                          defaultReExamFee: double.tryParse(_reExamFeeCtrl.text) ?? 100,
                          defaultConsultationFee: double.tryParse(_consultFeeCtrl.text) ?? 0,
                        ));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('طھظ… ط­ظپط¸ ط£ط³ط¹ط§ط± ط§ظ„ظƒط´ظˆظپط§طھ')));
                      },
                      child: const Text('ط­ظپط¸ ط§ظ„ط£ط³ط¹ط§ط±'),
                    ),
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _examFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ط±ط³ظˆظ… ط§ظ„ظƒط´ظپ'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _reExamFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ط¥ط¹ط§ط¯ط© ط§ظ„ظƒط´ظپ'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _consultFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ط§ظ„ط§ط³طھط´ط§ط±ط© ط§ظ„ط·ط¨ظٹط©'))),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          ctrl.updateSettings(s.copyWith(
                            defaultExamFee: double.tryParse(_examFeeCtrl.text) ?? 250,
                            defaultReExamFee: double.tryParse(_reExamFeeCtrl.text) ?? 100,
                            defaultConsultationFee: double.tryParse(_consultFeeCtrl.text) ?? 0,
                          ));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('طھظ… ط­ظپط¸ ط£ط³ط¹ط§ط± ط§ظ„ظƒط´ظˆظپط§طھ')));
                        },
                        child: const Text('ط­ظپط¸'),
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
                Text('ط§ظ„ظ…ط³طھط®ط¯ظ…ظˆظ† ظˆط§ظ„طµظ„ط§ط­ظٹط§طھ', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                const SizedBox(height: 10),
                ...ctrl.staffProfiles.map((st) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(st.role == 'RECEPTIONIST' ? Icons.support_agent_rounded : Icons.medical_information_rounded, color: palette.primaryEmerald),
                      title: Text(st.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${st.roleAr} â€¢ ${st.specialty}'),
                      trailing: ctrl.activeStaffId == st.id
                          ? Chip(label: const Text('ظ†ط´ط·'), backgroundColor: palette.primaryEmerald.withValues(alpha: 0.2))
                          : OutlinedButton(onPressed: () => ctrl.switchActiveStaff(st.id), child: const Text('طھط¨ط¯ظٹظ„')),
                    )),
                const Divider(),
                if (isMobile) ...[
                  TextField(controller: _staffNameCtrl, decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ظ…ط³طھط®ط¯ظ… / ط§ظ„ط·ط¨ظٹط¨ ط§ظ„ط¬ط¯ظٹط¯')),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _newStaffRole,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'ط§ظ„طµظ„ط§ط­ظٹط©'),
                        items: const [
                          DropdownMenuItem(value: 'DOCTOR', child: Text('ط·ط¨ظٹط¨')),
                          DropdownMenuItem(value: 'RECEPTIONIST', child: Text('ظ…ظˆط¸ظپ ط§ط³طھظ‚ط¨ط§ظ„')),
                          DropdownMenuItem(value: 'ASSISTANT', child: Text('ط·ط¨ظٹط¨ ظ…ط³ط§ط¹ط¯')),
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
                      child: const Text('ط¥ط¶ط§ظپط©'),
                    ),
                  ]),
                ] else
                  Row(
                    children: [
                      Expanded(flex: 2, child: TextField(controller: _staffNameCtrl, decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ظ…ط³طھط®ط¯ظ… / ط§ظ„ط·ط¨ظٹط¨ ط§ظ„ط¬ط¯ظٹط¯'))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _newStaffRole,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'ط§ظ„طµظ„ط§ط­ظٹط©'),
                          items: const [
                            DropdownMenuItem(value: 'DOCTOR', child: Text('ط·ط¨ظٹط¨')),
                            DropdownMenuItem(value: 'RECEPTIONIST', child: Text('ظ…ظˆط¸ظپ ط§ط³طھظ‚ط¨ط§ظ„')),
                            DropdownMenuItem(value: 'ASSISTANT', child: Text('ط·ط¨ظٹط¨ ظ…ط³ط§ط¹ط¯')),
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
                        child: const Text('ط¥ط¶ط§ظپط©'),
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
                Text('ظپط±ظˆط¹ ط§ظ„ط¹ظٹط§ط¯ط© (${ctrl.branches.length})', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                ...ctrl.branches.map((b) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(b.isDefault ? Icons.star_rounded : Icons.location_on_outlined, color: AppColors.vipGold),
                      title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(b.address),
                    )),
                if (isMobile) ...[
                  TextField(controller: _branchNameCtrl, decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ظپط±ط¹')),
                  const SizedBox(height: 8),
                  TextField(controller: _branchAddrCtrl, decoration: const InputDecoration(labelText: 'ط¹ظ†ظˆط§ظ† ط§ظ„ظپط±ط¹')),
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
                      child: const Text('ط¥ط¶ط§ظپط© ظپط±ط¹'),
                    ),
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _branchNameCtrl, decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ظپط±ط¹'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _branchAddrCtrl, decoration: const InputDecoration(labelText: 'ط¹ظ†ظˆط§ظ† ط§ظ„ظپط±ط¹'))),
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
                        child: const Text('ط¥ط¶ط§ظپط© ظپط±ط¹'),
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
