import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/models.dart';
import '../../core/state/app_controller.dart';
import '../../core/services/whatsapp_share_service.dart';
import '../../core/theme/app_theme.dart';
import '../prescriptions/live_prescription_preview.dart';

class ReceptionScreen extends StatefulWidget {
  final AppController controller;
  const ReceptionScreen({super.key, required this.controller});

  @override
  State<ReceptionScreen> createState() => _ReceptionScreenState();
}

class _ReceptionScreenState extends State<ReceptionScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _bpCtrl = TextEditingController();
  final _sugarCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();

  String _gender = 'MALE';
  String _bloodType = 'غير محدد';
  String _sugarType = 'RANDOM'; // FASTING | POST_MEAL | RANDOM
  String _visitType =
      'EXAM'; // EXAM كشف | RE_EXAM إعادة كشف | CONSULTATION استشارة
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _feeCtrl.text =
        widget.controller.settings.defaultExamFee.toStringAsFixed(0);
    widget.controller.syncQueueFromCloud();
    _syncTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) widget.controller.syncQueueFromCloud();
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _bpCtrl.dispose();
    _sugarCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  PatientVitals get _liveDraftVitals => PatientVitals(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        age: _ageCtrl.text.trim(),
        gender: _gender,
        heightCm: _heightCtrl.text.trim(),
        weightKg: _weightCtrl.text.trim(),
        bloodType: _bloodType,
        bloodPressure: _bpCtrl.text.trim(),
        bloodSugarMgDl: _sugarCtrl.text.trim(),
        bloodSugarType: _sugarType,
      );

  void _onVisitTypeChanged(String nextType) {
    final s = widget.controller.settings;
    setState(() {
      _visitType = nextType;
      if (nextType == 'EXAM') {
        _feeCtrl.text = s.defaultExamFee.toStringAsFixed(0);
      } else if (nextType == 'RE_EXAM') {
        _feeCtrl.text = s.defaultReExamFee.toStringAsFixed(0);
      } else {
        _feeCtrl.text = s.defaultConsultationFee.toStringAsFixed(0);
      }
    });
  }

  Future<void> _registerAndBookQueue() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال اسم المريض أولاً')),
      );
      return;
    }
    final fee = double.tryParse(_feeCtrl.text.trim()) ?? 0;
    final entry = await widget.controller.registerPatientInQueue(
      patient: _liveDraftVitals,
      visitType: _visitType,
      feeEgp: fee,
    );
    _nameCtrl.clear();
    _phoneCtrl.clear();
    _ageCtrl.clear();
    _heightCtrl.clear();
    _weightCtrl.clear();
    _bpCtrl.clear();
    _sugarCtrl.clear();
    setState(() {
      _bloodType = 'غير محدد';
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'تم حجز الدور رقم #${entry.queueNumber} (${entry.visitTypeAr}) بنجاح ومزامنته مع الطبيب')),
      );
    }
  }

  void _openWaitingRoomTvMode() {
    final ctrl = widget.controller;
    final current = ctrl.currentActivePatientInQueue;
    final isMobile = MediaQuery.of(context).size.width < 600;
    showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: AppPalette.of(ctx).bgDeep,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${ctrl.settings.clinicNameAr} — صالة الانتظار',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AppPalette.of(ctx).textPrimary,
                            fontSize: isMobile ? 17 : 22,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: Icon(Icons.close_rounded,
                          color: AppPalette.of(ctx).textPrimary, size: 28),
                    ),
                  ],
                ),
                const Spacer(),
                Text('الدور الحالي بغرفة الكشف',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: const Color(0xFF94A3B8),
                        fontSize: isMobile ? 18 : 24)),
                const SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 40 : 60,
                      vertical: isMobile ? 24 : 34),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: AppPalette.of(ctx).isDark
                            ? const [Color(0xFF10B981), Color(0xFF06B6D4)]
                            : const [AppColors.royalNavy, AppColors.royalGold]),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: Text(
                    current != null
                        ? '#${current.queueNumber.toString().padLeft(2, "0")}'
                        : '--',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: isMobile ? 64 : 96,
                        fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  current != null
                      ? '${current.patient.name} (${current.visitTypeAr})'
                      : 'لا يوجد مرضى في الانتظار حالياً',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppPalette.of(ctx).textPrimary,
                      fontSize: isMobile ? 20 : 28,
                      fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  '${ctrl.settings.doctorNameAr} • ${ctrl.settings.specialtyAr}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: const Color(0xFF10B981),
                      fontSize: isMobile ? 15 : 18,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final palette = AppPalette.of(context);
    final queue = ctrl.todayQueue;
    final insights = _liveDraftVitals.smartClinicalInsights;
    final followUps = ctrl.followUpsDueToday;

    final isMobile = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. شريط الاستقبال وصندوق الحسابات اليومي + شاشة الانتظار
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 16,
              vertical: isMobile ? 10 : 12,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: palette.heroBannerGradient),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: palette.primaryEmerald.withValues(alpha: 0.4)),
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
                          Text(
                            'منظومة الاستقبال وحجز الأدوار',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isMobile ? 14.5 : 16.5,
                              fontWeight: FontWeight.w900,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'الأدوار: ${queue.length} • الصندوق: ${ctrl.todayCashboxTotal.toStringAsFixed(0)} ج.م',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: isMobile ? 11.5 : 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isMobile) ...[
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => ctrl.syncQueueFromCloud(),
                        icon: const Icon(Icons.sync_rounded, size: 15),
                        label: const Text('مزامنة', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _openWaitingRoomTvMode,
                        icon: const Icon(Icons.tv_rounded, size: 15),
                        label: const Text('شاشة الانتظار', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ],
                ),
                if (isMobile) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            minimumSize: const Size(0, 34),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => ctrl.syncQueueFromCloud(),
                          icon: const Icon(Icons.sync_rounded, size: 14),
                          label: const Text(
                            'مزامنة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            minimumSize: const Size(0, 34),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: _openWaitingRoomTvMode,
                          icon: const Icon(Icons.tv_rounded, size: 14),
                          label: const Text(
                            'شاشة الانتظار',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. تنبيه مواعيد الاستشارة المستحقة اليوم (Smart Follow-Up Reminders)
          if (followUps.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('تذكير مواعيد الاستشارة اليوم (${followUps.length})',
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: palette.primaryEmerald)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: followUps.map((rx) {
                        return ActionChip(
                          avatar: const Icon(Icons.notifications_active_rounded,
                              size: 16, color: AppColors.vipGold),
                          label:
                              Text('${rx.patient.name} — إرسال تذكير واتساب'),
                          onPressed: () async {
                            final msg =
                                'مرحباً ${rx.patient.name}، نذكركم بموعد الاستشارة اليوم في ${ctrl.settings.clinicNameAr}.';
                            final uri = Uri.parse(
                                'https://wa.me/${rx.patient.phone.replaceAll(RegExp(r"[^0-9]"), "")}?text=${Uri.encodeComponent(msg)}');
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 3. نموذج تسجيل المريض وحجز الدور + قائمة الطابور
          LayoutBuilder(
            builder: (ctx, constraints) {
              final isWide = constraints.maxWidth > 940;
              final formWidget = _buildRegistrationForm(palette, insights);
              final queueWidget = _buildQueueList(ctrl, palette, queue);

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: formWidget),
                    const SizedBox(width: 18),
                    Expanded(flex: 5, child: queueWidget),
                  ],
                );
              }
              return Column(
                children: [
                  formWidget,
                  const SizedBox(height: 16),
                  queueWidget,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRegistrationForm(
      AppPalette palette, List<VitalsInsight> insights) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final nameField = TextField(
      controller: _nameCtrl,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(
          labelText: 'اسم المريض ثلاثياً *',
          prefixIcon: Icon(Icons.person_rounded)),
    );
    final phoneField = TextField(
      controller: _phoneCtrl,
      keyboardType: TextInputType.phone,
      decoration: const InputDecoration(
        labelText: 'رقم الواتساب *',
        hintText: '010xxxxxxxx',
        prefixIcon: Icon(Icons.chat_rounded, color: AppColors.primaryEmerald),
      ),
    );
    final ageField = TextField(
      controller: _ageCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'السن'),
    );
    final genderField = DropdownButtonFormField<String>(
      initialValue: _gender,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'النوع'),
      items: const [
        DropdownMenuItem(value: 'MALE', child: Text('ذكر')),
        DropdownMenuItem(value: 'FEMALE', child: Text('أنثى')),
      ],
      onChanged: (v) => setState(() => _gender = v ?? 'MALE'),
    );
    final bloodField = DropdownButtonFormField<String>(
      initialValue: _bloodType,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'الفصيلة'),
      items: BloodTypeCatalog.allTypes
          .map((bt) => DropdownMenuItem(value: bt, child: Text(bt, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) => setState(() => _bloodType = v ?? 'غير محدد'),
    );
    final heightField = TextField(
      controller: _heightCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'الطول (سم)'),
    );
    final weightField = TextField(
      controller: _weightCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'الوزن (كجم)'),
    );
    final bpField = TextField(
      controller: _bpCtrl,
      keyboardType: TextInputType.number,
      inputFormatters: [BloodPressureSlashFormatter()],
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(
        labelText: 'الضغط (120/80)',
        hintText: '120/80',
      ),
    );
    final sugarField = TextField(
      controller: _sugarCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'السكر (mg/dL)'),
    );
    final sugarTypeField = DropdownButtonFormField<String>(
      initialValue: _sugarType,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'نوع السكر'),
      items: const [
        DropdownMenuItem(value: 'RANDOM', child: Text('عشوائي')),
        DropdownMenuItem(value: 'FASTING', child: Text('صائم')),
        DropdownMenuItem(value: 'POST_MEAL', child: Text('فاطر')),
      ],
      onChanged: (v) => setState(() => _sugarType = v ?? 'RANDOM'),
    );
    final feeField = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.royalGold.withValues(alpha: palette.isDark ? 0.10 : 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: palette.royalGold.withValues(alpha: 0.55),
          width: 1.3,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.royalGold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.payments_outlined, color: palette.royalGold, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _feeCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: palette.textPrimary,
              ),
              decoration: InputDecoration(
                labelText: 'الرسوم المستحقة',
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: palette.isDark ? palette.royalGold : AppColors.royalNavy,
                ),
                suffixText: 'ج.م',
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );

    Widget buildVisitBtn(String type, String label) {
      final selected = _visitType == type;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _onVisitTypeChanged(type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            decoration: BoxDecoration(
              color: selected
                  ? palette.primaryEmerald.withValues(alpha: 0.18)
                  : palette.bgElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? palette.primaryEmerald : palette.borderSubtle,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isMobile ? 11.5 : 12.5,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected ? palette.primaryEmerald : palette.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 14 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تسجيل مريض وحجز دور',
                style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: palette.textPrimary)),
            const SizedBox(height: 12),

            Row(
              children: [
                buildVisitBtn('EXAM', 'كشف جديد'),
                const SizedBox(width: 6),
                buildVisitBtn('RE_EXAM', 'إعادة كشف'),
                const SizedBox(width: 6),
                buildVisitBtn('CONSULTATION', 'استشارة'),
              ],
            ),
            const SizedBox(height: 12),

            if (isMobile) ...[
              nameField,
              const SizedBox(height: 10),
              phoneField,
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: ageField),
                const SizedBox(width: 8),
                Expanded(child: genderField),
                const SizedBox(width: 8),
                Expanded(child: bloodField),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: heightField),
                const SizedBox(width: 8),
                Expanded(child: weightField),
                const SizedBox(width: 8),
                Expanded(child: bpField),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: sugarField),
                const SizedBox(width: 8),
                Expanded(child: sugarTypeField),
              ]),
              const SizedBox(height: 10),
              feeField,
            ] else ...[
              Row(children: [
                Expanded(flex: 3, child: nameField),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: phoneField),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: ageField),
                const SizedBox(width: 10),
                Expanded(child: genderField),
                const SizedBox(width: 10),
                Expanded(child: bloodField),
              ]),
              const SizedBox(width: 10),
              Row(children: [
                Expanded(child: heightField),
                const SizedBox(width: 10),
                Expanded(child: weightField),
                const SizedBox(width: 10),
                Expanded(child: bpField),
              ]),
              const SizedBox(width: 10),
              Row(children: [
                Expanded(child: sugarField),
                const SizedBox(width: 10),
                Expanded(child: sugarTypeField),
              ]),
              const SizedBox(height: 12),
              feeField,
            ],

            // لوحة التحليلات الحيوية الذكية الفورية (BMI + الوزن الزائد + الضغط + السكر)
            if (insights.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.bgElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: palette.primaryEmerald.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('التحليل الحيوي الذكي التلقائي للقياسات:',
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                            color: palette.primaryEmerald)),
                    const SizedBox(height: 6),
                    ...insights.map((ins) {
                      final col = ins.severity == 'CRITICAL'
                          ? AppColors.dangerRose
                          : (ins.severity == 'WARNING'
                              ? AppColors.vipGold
                              : palette.primaryEmerald);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.analytics_rounded, size: 16, color: col),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text('${ins.labelAr} — ${ins.summaryAr}',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _registerAndBookQueue,
                icon: const Icon(Icons.confirmation_number_rounded),
                label:
                    const Text('تسجيل المريض وحجز الدور وإرساله لقائمة الطبيب'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueList(
      AppController ctrl, AppPalette palette, List<ReceptionQueueEntry> queue) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('قائمة الانتظار وحجز الأدوار اليوم (${queue.length})',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: palette.textPrimary)),
            const SizedBox(height: 12),
            if (queue.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text('لا يوجد مرضى في قائمة الانتظار اليوم بعد.',
                      style: TextStyle(color: palette.textSecondary)),
                ),
              )
            else
              ...queue.map((q) {
                final statusColor = q.status == 'IN_PROGRESS'
                    ? AppColors.accentCyan
                    : (q.status == 'DONE'
                        ? palette.primaryEmerald
                        : AppColors.vipGold);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.bgElevated,
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: statusColor.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: statusColor.withValues(alpha: 0.2),
                        child: Text('#${q.queueNumber}',
                            style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(q.patient.name,
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: palette.textPrimary)),
                            Text(
                              '${q.visitTypeAr} • ${q.statusAr} • ${q.feeEgp.toStringAsFixed(0)} ج.م',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  color: statusColor,
                                  fontWeight: FontWeight.w700),
                            ),
                            if (q.patient.bloodPressure.isNotEmpty ||
                                q.patient.bloodSugarMgDl.isNotEmpty)
                              Text(
                                'ضغط: ${q.patient.bloodPressure} | سكر: ${q.patient.bloodSugarMgDl} | فصيلة: ${q.patient.bloodType}',
                                style: TextStyle(
                                    fontSize: 11, color: palette.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      Builder(
                        builder: (ctx) {
                          final issuedRx =
                              ctrl.findPrescriptionForQueueEntry(q);
                          final actions = <Widget>[];

                          if (q.status != 'DONE' && !ctrl.isReceptionDevice) {
                            actions.add(
                              ElevatedButton.icon(
                                onPressed: () =>
                                    ctrl.callPatientToDoctorRoom(q),
                                icon: const Icon(Icons.medical_services_rounded,
                                    size: 16),
                                label: const Text('استدعاء'),
                              ),
                            );
                          }

                          if (issuedRx != null) {
                            actions.addAll([
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () async {
                                  await LivePrescriptionPreviewCard
                                      .printPrescription(
                                    settings: ctrl.settings,
                                    patient: issuedRx.patient,
                                    items: issuedRx.items,
                                    generalNotes: issuedRx.generalNotes,
                                    context: ctx,
                                  );
                                },
                                icon: const Icon(Icons.print_rounded, size: 16),
                                label: const Text('طباعة',
                                    style: TextStyle(fontSize: 12)),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () async {
                                  await WhatsAppShareService
                                      .promptAndSharePrescription(
                                    context: ctx,
                                    rx: issuedRx,
                                    clinic: ctrl.settings,
                                  );
                                },
                                icon: const Icon(Icons.share_rounded, size: 16),
                                label: const Text('واتساب',
                                    style: TextStyle(fontSize: 12)),
                              ),
                            ]);
                          }

                          if (actions.isEmpty) return const SizedBox.shrink();
                          return Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.end,
                            children: actions,
                          );
                        },
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
