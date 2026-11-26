import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/models.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';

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
  String _bloodType = 'O+';
  String _sugarType = 'RANDOM'; // FASTING | POST_MEAL | RANDOM
  String _visitType = 'EXAM'; // EXAM كشف | RE_EXAM إعادة كشف | CONSULTATION استشارة طبية

  @override
  void initState() {
    super.initState();
    _feeCtrl.text = widget.controller.settings.defaultExamFee.toStringAsFixed(0);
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
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حجز الدور رقم #${entry.queueNumber} (${entry.visitTypeAr}) بنجاح ومزامنته مع الطبيب')),
      );
    }
  }

  void _openWaitingRoomTvMode() {
    final ctrl = widget.controller;
    final current = ctrl.currentActivePatientInQueue;
    showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: const Color(0xFF060A12),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${ctrl.settings.clinicNameAr} — شاشة صالة الانتظار',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                    ),
                  ],
                ),
                const Spacer(),
                const Text('الدور الحالي بغرفة الكشف', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 24)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 34),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF06B6D4)]),
                    borderRadius: BorderRadius.circular(36),
                  ),
                  child: Text(
                    current != null ? '#${current.queueNumber.toString().padLeft(2, "0")}' : '--',
                    style: const TextStyle(color: Colors.white, fontSize: 96, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  current != null ? '${current.patient.name} (${current.visitTypeAr})' : 'لا يوجد مرضى في الانتظار حالياً',
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  '${ctrl.settings.doctorNameAr} • ${ctrl.settings.specialtyAr}',
                  style: const TextStyle(color: Color(0xFF10B981), fontSize: 18, fontWeight: FontWeight.w700),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. شريط الاستقبال وصندوق الحسابات اليومي + شاشة الانتظار
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: palette.heroBannerGradient),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.primaryEmerald.withOpacity(0.4)),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('منظومة الاستقبال وحجز الأدوار الذكية', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                    Text(
                      'إجمالي أدوار اليوم: ${queue.length} • صندوق الحسابات اليومي: ${ctrl.todayCashboxTotal.toStringAsFixed(0)} ج.م',
                      style: TextStyle(color: palette.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => ctrl.syncQueueFromCloud(),
                      icon: const Icon(Icons.sync_rounded, size: 18),
                      label: const Text('مزامنة فورية'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _openWaitingRoomTvMode,
                      icon: const Icon(Icons.tv_rounded, size: 18),
                      label: const Text('شاشة انتظار المرضى TV'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. تنبيه مواعيد الاستشارة المستحقة اليوم (Smart Follow-Up Reminders)
          if (followUps.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('تذكير مواعيد الاستشارة اليوم (${followUps.length})', style: TextStyle(fontWeight: FontWeight.w900, color: palette.primaryEmerald)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: followUps.map((rx) {
                        return ActionChip(
                          avatar: const Icon(Icons.notifications_active_rounded, size: 16, color: AppColors.vipGold),
                          label: Text('${rx.patient.name} — إرسال تذكير واتساب'),
                          onPressed: () async {
                            final msg = 'مرحباً ${rx.patient.name}، نذكركم بموعد الاستشارة اليوم في ${ctrl.settings.clinicNameAr}.';
                            final uri = Uri.parse('https://wa.me/${rx.patient.phone.replaceAll(RegExp(r"[^0-9]"), "")}?text=${Uri.encodeComponent(msg)}');
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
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

  Widget _buildRegistrationForm(AppPalette palette, List<VitalsInsight> insights) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تسجيل مريض جديد وحجز دور (الاستقبال)', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
            const SizedBox(height: 12),

            // نوع الزيارة: كشف / إعادة كشف / استشارة طبية
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('كشف جديد'),
                  selected: _visitType == 'EXAM',
                  onSelected: (_) => _onVisitTypeChanged('EXAM'),
                ),
                ChoiceChip(
                  label: const Text('إعادة كشف'),
                  selected: _visitType == 'RE_EXAM',
                  onSelected: (_) => _onVisitTypeChanged('RE_EXAM'),
                ),
                ChoiceChip(
                  label: const Text('استشارة طبية'),
                  selected: _visitType == 'CONSULTATION',
                  onSelected: (_) => _onVisitTypeChanged('CONSULTATION'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _nameCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'اسم المريض ثلاثياً *', prefixIcon: Icon(Icons.person_rounded)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم هاتف الواتس (لإرسال الروشتة) *',
                      hintText: '010xxxxxxxx',
                      prefixIcon: Icon(Icons.chat_rounded, color: AppColors.primaryEmerald),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'السن'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: const InputDecoration(labelText: 'النوع'),
                    items: const [
                      DropdownMenuItem(value: 'MALE', child: Text('ذكر')),
                      DropdownMenuItem(value: 'FEMALE', child: Text('أنثى')),
                    ],
                    onChanged: (v) => setState(() => _gender = v ?? 'MALE'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _bloodType,
                    decoration: const InputDecoration(labelText: 'فصيلة الدم'),
                    items: BloodTypeCatalog.allTypes.map((bt) => DropdownMenuItem(value: bt, child: Text(bt))).toList(),
                    onChanged: (v) => setState(() => _bloodType = v ?? 'O+'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _heightCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'الطول (سم)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'الوزن (كجم)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _bpCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'قياس الضغط (120/80)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sugarCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'قياس السكر (mg/dL)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _sugarType,
                    decoration: const InputDecoration(labelText: 'نوع قياس السكر'),
                    items: const [
                      DropdownMenuItem(value: 'RANDOM', child: Text('عشوائي')),
                      DropdownMenuItem(value: 'FASTING', child: Text('صائم')),
                      DropdownMenuItem(value: 'POST_MEAL', child: Text('فاطر / بعد الأكل')),
                    ],
                    onChanged: (v) => setState(() => _sugarType = v ?? 'RANDOM'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _feeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'رسوم الزيارة (ج.م)'),
                  ),
                ),
              ],
            ),

            // لوحة التحليلات الحيوية الذكية الفورية (BMI + الوزن الزائد + الضغط + السكر)
            if (insights.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.bgElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.primaryEmerald.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('التحليل الحيوي الذكي التلقائي للقياسات:', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: palette.primaryEmerald)),
                    const SizedBox(height: 6),
                    ...insights.map((ins) {
                      final col = ins.severity == 'CRITICAL'
                          ? AppColors.dangerRose
                          : (ins.severity == 'WARNING' ? AppColors.vipGold : palette.primaryEmerald);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.analytics_rounded, size: 16, color: col),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text('${ins.labelAr} — ${ins.summaryAr}', style: TextStyle(fontSize: 11.5, color: palette.textPrimary, fontWeight: FontWeight.w600)),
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
                label: const Text('تسجيل المريض وحجز الدور وإرساله لقائمة الطبيب'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueList(AppController ctrl, AppPalette palette, List<ReceptionQueueEntry> queue) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('قائمة الانتظار وحجز الأدوار اليوم (${queue.length})', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: palette.textPrimary)),
            const SizedBox(height: 12),
            if (queue.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text('لا يوجد مرضى في قائمة الانتظار اليوم بعد.', style: TextStyle(color: palette.textSecondary)),
                ),
              )
            else
              ...queue.map((q) {
                final statusColor = q.status == 'IN_PROGRESS'
                    ? AppColors.accentCyan
                    : (q.status == 'DONE' ? palette.primaryEmerald : AppColors.vipGold);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.bgElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: statusColor.withOpacity(0.5)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: statusColor.withOpacity(0.2),
                        child: Text('#${q.queueNumber}', style: TextStyle(color: statusColor, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(q.patient.name, style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                            Text(
                              '${q.visitTypeAr} • ${q.statusAr} • ${q.feeEgp.toStringAsFixed(0)} ج.م',
                              style: TextStyle(fontSize: 11.5, color: statusColor, fontWeight: FontWeight.w700),
                            ),
                            if (q.patient.bloodPressure.isNotEmpty || q.patient.bloodSugarMgDl.isNotEmpty)
                              Text(
                                'ضغط: ${q.patient.bloodPressure} | سكر: ${q.patient.bloodSugarMgDl} | فصيلة: ${q.patient.bloodType}',
                                style: TextStyle(fontSize: 11, color: palette.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      if (q.status != 'DONE')
                        ElevatedButton.icon(
                          onPressed: () => ctrl.callPatientToDoctorRoom(q),
                          icon: const Icon(Icons.medical_services_rounded, size: 16),
                          label: const Text('استدعاء للروشتة'),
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
