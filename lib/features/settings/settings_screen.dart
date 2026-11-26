import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/services/sync_and_backup_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../prescriptions/live_prescription_preview.dart';

class SettingsScreen extends StatefulWidget {
  final AppController controller;
  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _subTab = 0; // 0: الاشتراك وربط الأجهزة | 1: هوية الروشتة والقوالب | 2: الفروع والمستخدمين ووضع العيادة | 3: النسخ والأمان

  // حالة كارد الاشتراك المبسط
  bool _showAvailablePlans = false;
  SubscriptionPlanSpec? _selectedPlanForPayment;
  String _paymentMethod = 'VODAFONE_CASH'; // VODAFONE_CASH | INSTAPAY
  bool _submittingPayment = false;

  // حقول الدفع الأربعة المطلوبة بالضبط
  late TextEditingController _payDoctorCtrl;
  late TextEditingController _payClinicCtrl;
  final TextEditingController _paySenderPhoneCtrl = TextEditingController();
  final TextEditingController _payReceiptRefCtrl = TextEditingController();

  // حقول هوية العيادة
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
    _payDoctorCtrl = TextEditingController(text: s.doctorNameAr);
    _payClinicCtrl = TextEditingController(text: s.clinicNameAr);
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

  Future<void> _submitSubscriptionPayment() async {
    final plan = _selectedPlanForPayment;
    if (plan == null) return;
    if (_payDoctorCtrl.text.trim().isEmpty ||
        _payClinicCtrl.text.trim().isEmpty ||
        _paySenderPhoneCtrl.text.trim().isEmpty ||
        _payReceiptRefCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى استكمال جميع حقول الدفع الأربعة قبل الإرسال')),
      );
      return;
    }

    setState(() => _submittingPayment = true);
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.cloudBaseUrl}/api/subscriptions'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'machineId': widget.controller.deviceId,
          'doctorName': _payDoctorCtrl.text.trim(),
          'clinicName': _payClinicCtrl.text.trim(),
          'senderPhone': _paySenderPhoneCtrl.text.trim(),
          'transactionRef': _payReceiptRefCtrl.text.trim(),
          'paymentMethod': _paymentMethod == 'INSTAPAY' ? 'instapay' : 'vodafone',
          'planId': plan.id,
          'planName': plan.nameAr,
          'amountEgp': plan.priceEgp,
          'durationDays': plan.durationDays,
        }),
      ).timeout(const Duration(seconds: 10));

      if (mounted) {
        final ok = res.statusCode >= 200 && res.statusCode < 300;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'تم إرسال طلب الاشتراك وتوثيقه في قاعدة البيانات بنجاح! سيتم التفعيل فوراً.'
                  : 'تم استلام الطلب وسيتم التحقق منه وتفعيله تلقائياً.',
            ),
          ),
        );
        setState(() {
          _selectedPlanForPayment = null;
          _showAvailablePlans = false;
          _paySenderPhoneCtrl.clear();
          _payReceiptRefCtrl.clear();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر الاتصال بالخادم حالياً — تأكد من الإنترنت وأعد المحاولة.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submittingPayment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = widget.controller.themeMode == ThemeMode.dark;
    final isMobile = MediaQuery.of(context).size.width < 600;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'الإعدادات والاشتراك',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: isMobile ? 18 : 21, fontWeight: FontWeight.w900, color: palette.textPrimary),
                ),
              ),
              ActionChip(
                avatar: Icon(
                  isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                  size: 16,
                  color: isDark ? AppColors.vipGold : palette.primaryEmerald,
                ),
                label: Text(
                  isDark ? 'النهاري' : 'الليلي',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                onPressed: widget.controller.toggleThemeMode,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _tabBtn(palette, 0, 'الاشتراك والأجهزة', Icons.workspace_premium_rounded),
                const SizedBox(width: 8),
                _tabBtn(palette, 1, 'هوية الروشتة والقوالب', Icons.palette_outlined),
                const SizedBox(width: 8),
                _tabBtn(palette, 2, 'العيادة والفروع', Icons.account_tree_outlined),
                const SizedBox(width: 8),
                _tabBtn(palette, 3, 'النسخ والأمان', Icons.security_rounded),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_subTab == 0) _buildUltraSimpleSubscriptionTab(palette),
          if (_subTab == 1) _buildIdentityAndTemplatesTab(palette),
          if (_subTab == 2) _buildClinicModeBranchesStaffTab(palette),
          if (_subTab == 3) _buildBackupAndSecurityTab(palette),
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

  /// نظام الاشتراكات المبسط للغاية داخل الإعدادات:
  /// 1) كارد واحد فقط عليه: معرف الجهاز، نوع الباقة، تاريخ الصلاحية، والمدة المتبقية بشكل مميز
  /// 2) عند الضغط على الكارد: تنسدل كروت بسيطة أسفل بعض (نوع الاشتراك + السعر + عدد الأيام فقط بدون مميزات)
  /// 3) عند اختيار باقة: شاشة الدفع (فودافون كاش / إنستاباي — 01094085228 — 4 حقول فقط)
  Widget _buildUltraSimpleSubscriptionTab(AppPalette palette) {
    final ctrl = widget.controller;
    final expiryFormatted = ctrl.subscriptionExpiresAt.toIso8601String().substring(0, 10);

    // المرحلة 3: شاشة الدفع المباشر بعد اختيار باقة محددة
    if (_selectedPlanForPayment != null) {
      final plan = _selectedPlanForPayment!;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'تفعيل: ${plan.nameAr} (${plan.priceEgp} ج.م / ${plan.durationDays} يوم)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.primaryEmerald),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _selectedPlanForPayment = null),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text('تغيير'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // خيارا الدفع فقط: فودافون كاش / إنستاباي
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('فودافون كاش', style: TextStyle(fontWeight: FontWeight.w800))),
                      selected: _paymentMethod == 'VODAFONE_CASH',
                      onSelected: (_) => setState(() => _paymentMethod = 'VODAFONE_CASH'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('إنستا باي (InstaPay)', style: TextStyle(fontWeight: FontWeight.w800))),
                      selected: _paymentMethod == 'INSTAPAY',
                      onSelected: (_) => setState(() => _paymentMethod = 'INSTAPAY'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // رقم التحويل المعتمد 01094085228
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.vipGold.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.vipGold.withOpacity(0.6)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('رقم التحويل (${_paymentMethod == "VODAFONE_CASH" ? "فودافون كاش" : "إنستا باي"}):', style: TextStyle(fontSize: 12, color: palette.textSecondary)),
                          const Text(AppConfig.officialTransferNumber, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.vipGold, letterSpacing: 1)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(const ClipboardData(text: AppConfig.officialTransferNumber));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ رقم التحويل 01094085228')));
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('نسخ'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // حقول الدفع الأربعة بالضبط
              TextField(controller: _payDoctorCtrl, decoration: const InputDecoration(labelText: 'اسم الطبيب *')),
              const SizedBox(height: 10),
              TextField(controller: _payClinicCtrl, decoration: const InputDecoration(labelText: 'اسم العيادة *')),
              const SizedBox(height: 10),
              TextField(controller: _paySenderPhoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف المحول منه *')),
              const SizedBox(height: 10),
              TextField(controller: _payReceiptRefCtrl, decoration: const InputDecoration(labelText: 'رقم العملية / المرجعي *')),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submittingPayment ? null : _submitSubscriptionPayment,
                  icon: const Icon(Icons.verified_rounded),
                  label: Text(_submittingPayment ? 'جاري التوثيق في قاعدة البيانات...' : 'تأكيد وإرسال بيانات التحويل'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // المرحلة 1 + 2: كارد الاشتراك الواحد + الكروت البسيطة المنسدلة أسفله عند الضغط
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => setState(() => _showAvailablePlans = !_showAvailablePlans),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: palette.heroBannerGradient),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.primaryEmerald, width: 1.6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('معرف الجهاز', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                          SelectableText(ctrl.deviceId, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: palette.textPrimary, letterSpacing: 0.8)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF06B6D4)]),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          const Text('المتبقي', style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                          Text('${ctrl.daysRemaining} يوم', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(color: palette.borderSubtle),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('الباقة الحالية', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                          Text(ctrl.subscriptionPlanName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: palette.textPrimary)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('تاريخ الانتهاء', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                        Text(expiryFormatted, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: palette.primaryEmerald)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_showAvailablePlans ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 18, color: palette.primaryEmerald),
                    const SizedBox(width: 4),
                    Text(
                      _showAvailablePlans ? 'إخفاء الباقات' : 'عرض باقات التجديد',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.primaryEmerald),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // كروت بسيطة أسفل بعض بدون ذكر أي مميزات (نوع الاشتراك + السعر + عدد الأيام فقط)
        if (_showAvailablePlans) ...[
          const SizedBox(height: 14),
          ...AppConfig.plans.values.where((p) => !p.isTrial).map((plan) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _selectedPlanForPayment = plan),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  decoration: BoxDecoration(
                    color: palette.bgSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(plan.nameAr, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                          Text('${plan.durationDays} يوم', style: TextStyle(fontSize: 12.5, color: palette.textSecondary, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      Row(
                        children: [
                          Text('${plan.priceEgp} ج.م', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: palette.primaryEmerald)),
                          const SizedBox(width: 10),
                          Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: palette.textSecondary),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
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
              value: MedicalSpecialties.all.contains(s.specialtyAr) ? s.specialtyAr : MedicalSpecialties.all.first,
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
            Text('قوالب الروشتات (10):', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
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
            Text('معاينة القالب:', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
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
                  title: const Text('وضع الطبيب المنفرد', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('إخفاء شاشة الاستقبال والطابور'),
                  value: s.soloClinicMode,
                  onChanged: (v) => ctrl.updateSettings(s.copyWith(soloClinicMode: v)),
                ),
                const Divider(),
                Text('الأسعار الافتراضية (ج.م):', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                const SizedBox(height: 10),
                if (isMobile) ...[
                  Row(children: [
                    Expanded(child: TextField(controller: _examFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكشف'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _reExamFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الإعادة'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _consultFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الاستشارة'))),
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
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ أسعار الكشوفات')));
                      },
                      child: const Text('حفظ الأسعار'),
                    ),
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _examFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'رسوم الكشف'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _reExamFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'إعادة الكشف'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _consultFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الاستشارة الطبية'))),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          ctrl.updateSettings(s.copyWith(
                            defaultExamFee: double.tryParse(_examFeeCtrl.text) ?? 250,
                            defaultReExamFee: double.tryParse(_reExamFeeCtrl.text) ?? 100,
                            defaultConsultationFee: double.tryParse(_consultFeeCtrl.text) ?? 0,
                          ));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ أسعار الكشوفات')));
                        },
                        child: const Text('حفظ'),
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
                Text('المستخدمون والصلاحيات', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                const SizedBox(height: 10),
                ...ctrl.staffProfiles.map((st) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(st.role == 'RECEPTIONIST' ? Icons.support_agent_rounded : Icons.medical_information_rounded, color: palette.primaryEmerald),
                      title: Text(st.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${st.roleAr} • ${st.specialty}'),
                      trailing: ctrl.activeStaffId == st.id
                          ? Chip(label: const Text('نشط'), backgroundColor: palette.primaryEmerald.withOpacity(0.2))
                          : OutlinedButton(onPressed: () => ctrl.switchActiveStaff(st.id), child: const Text('تبديل')),
                    )),
                const Divider(),
                if (isMobile) ...[
                  TextField(controller: _staffNameCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم / الطبيب الجديد')),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _newStaffRole,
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
                          value: _newStaffRole,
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

  Widget _buildBackupAndSecurityTab(AppPalette palette) {
    final ctrl = widget.controller;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('تفعيل قفل البصمة الحيوية (Fingerprint / Windows Hello / FaceID)'),
              value: ctrl.settings.biometricLockEnabled,
              onChanged: (v) => ctrl.updateSettings(ctrl.settings.copyWith(biometricLockEnabled: v)),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    final res = await SyncAndBackupService.instance.cleanSmartCache();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تنظيف الكاش (${res["freedKb"]} KB)')));
                    }
                  },
                  icon: const Icon(Icons.cleaning_services_rounded),
                  label: const Text('تنظيف الكاش الذكي'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await SyncAndBackupService.instance.syncCloudBackup(
                      settings: ctrl.settings,
                      branches: ctrl.branches,
                      prescriptions: ctrl.prescriptions,
                      customDrugs: ctrl.customDrugs,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(ok ? 'تمت المزامنة السحابية مع Supabase بنجاح' : 'تم الحفظ محلياً بنجاح')),
                      );
                    }
                  },
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('نسخ احتياطي سحابي فوري'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
