import 'package:flutter/material.dart';
import '../../core/services/whatsapp_share_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';
import 'live_prescription_preview.dart';
import 'top_spotlight_drug_search.dart';

class PrescriptionWriterScreen extends StatefulWidget {
  final AppController controller;
  const PrescriptionWriterScreen({super.key, required this.controller});

  @override
  State<PrescriptionWriterScreen> createState() => _PrescriptionWriterScreenState();
}

class _PrescriptionWriterScreenState extends State<PrescriptionWriterScreen>
    with SingleTickerProviderStateMixin {
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _bpCtrl;
  late TextEditingController _sugarCtrl;
  late TextEditingController _allergiesCtrl;
  late TextEditingController _historyCtrl;
  late TextEditingController _diagnosisCtrl;
  late TextEditingController _generalNotesCtrl;
  late TextEditingController _followUpDaysCtrl;
  late final AnimationController _searchPulseCtrl;

  bool _expandExtraVitals = false;
  bool _expandClinicalExam = false;

  @override
  void initState() {
    super.initState();
    _searchPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _initControllersFromDraft();
  }

  @override
  void dispose() {
    _searchPulseCtrl.dispose();
    _followUpDaysCtrl.dispose();
    super.dispose();
  }

  void _initControllersFromDraft() {
    final p = widget.controller.draftPatient;
    _nameCtrl = TextEditingController(text: p.name);
    _phoneCtrl = TextEditingController(text: p.phone);
    _weightCtrl = TextEditingController(text: p.weightKg);
    _heightCtrl = TextEditingController(text: p.heightCm);
    _bpCtrl = TextEditingController(text: p.bloodPressure);
    _sugarCtrl = TextEditingController(text: p.bloodSugarMgDl);
    _allergiesCtrl = TextEditingController(text: p.drugAllergies);
    _historyCtrl = TextEditingController(text: p.medicalHistory);
    _diagnosisCtrl = TextEditingController(text: p.diagnosis);
    _generalNotesCtrl = TextEditingController(text: widget.controller.draftGeneralNotes);
    var initialDays = '';
    if (p.consultationDate.isNotEmpty) {
      final parsed = DateTime.tryParse(p.consultationDate);
      if (parsed != null) {
        final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
        final diff = parsed.difference(today).inDays;
        if (diff > 0) initialDays = '$diff';
      }
    }
    _followUpDaysCtrl = TextEditingController(text: initialDays);
  }

  @override
  void didUpdateWidget(covariant PrescriptionWriterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final p = widget.controller.draftPatient;
    if (_nameCtrl.text.trim() != p.name.trim() && p.name.isNotEmpty) {
      _nameCtrl.text = p.name;
      _phoneCtrl.text = p.phone;
      _weightCtrl.text = p.weightKg;
      _heightCtrl.text = p.heightCm;
      _bpCtrl.text = p.bloodPressure;
      _sugarCtrl.text = p.bloodSugarMgDl;
    }
  }

  void _syncPatientToController() {
    final days = int.tryParse(_followUpDaysCtrl.text.trim());
    final nextConsultationDate = (days != null && days > 0)
        ? DateTime.now().add(Duration(days: days)).toIso8601String().substring(0, 10)
        : '';
    widget.controller.updateDraftPatient(
      widget.controller.draftPatient.copyWith(
        name: _nameCtrl.text,
        phone: _phoneCtrl.text,
        weightKg: _weightCtrl.text,
        heightCm: _heightCtrl.text,
        bloodPressure: _bpCtrl.text,
        bloodSugarMgDl: _sugarCtrl.text,
        drugAllergies: _allergiesCtrl.text,
        medicalHistory: _historyCtrl.text,
        diagnosis: _diagnosisCtrl.text,
        consultationDate: nextConsultationDate,
      ),
    );
  }

  void _openTopDrugSearch() {
    TopSpotlightDrugSearchModal.openTopDocked(
      context,
      onDrugConfirmed: (item) => widget.controller.addDraftItem(item),
    );
  }

  Future<void> _showCreateProtocolDialog() async {
    final ctrl = widget.controller;
    if (ctrl.draftItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أضف أدوية للروشتة أولاً لحفظها كبروتوكول')),
      );
      return;
    }
    final titleCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حفظ كبروتوكول جديد', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        content: TextField(
          controller: titleCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'اسم البروتوكول'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) Navigator.pop(ctx, true);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await ctrl.saveDraftAsProtocol(titleCtrl.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم حفظ "${titleCtrl.text.trim()}"')),
        );
      }
    }
  }

  Future<void> _showManageProtocolsSheet() async {
    final ctrl = widget.controller;
    final palette = AppPalette.of(context);
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final list = ctrl.clinicalProtocols;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('إدارة البروتوكولات', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                      ),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('لا توجد بروتوكولات محفوظة', style: TextStyle(color: palette.textSecondary))),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.5),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final p = list[i];
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: palette.bgElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: palette.borderSubtle),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.titleAr, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                      Text('${p.items.length} أدوية', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.edit_outlined, size: 20, color: palette.primaryEmerald),
                                  onPressed: () async {
                                    final renameCtrl = TextEditingController(text: p.titleAr);
                                    final ok = await showDialog<bool>(
                                      context: ctx,
                                      builder: (dCtx) => AlertDialog(
                                        title: const Text('تعديل اسم البروتوكول', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                                        content: TextField(controller: renameCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'الاسم الجديد')),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('إلغاء')),
                                          ElevatedButton(onPressed: () => Navigator.pop(dCtx, true), child: const Text('حفظ')),
                                        ],
                                      ),
                                    );
                                    if (ok == true && renameCtrl.text.trim().isNotEmpty) {
                                      await ctrl.renameClinicalProtocol(p.id, renameCtrl.text.trim());
                                      setSheetState(() {});
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.dangerRose),
                                  onPressed: () async {
                                    await ctrl.deleteClinicalProtocol(p.id);
                                    setSheetState(() {});
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final palette = AppPalette.of(context);
    final nextInQueue = ctrl.currentActivePatientInQueue;
    final insights = ctrl.draftPatient.smartClinicalInsights;
    final alerts = ctrl.liveInteractionAlerts;

    final isMobile = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. شريط الدور القادم من الاستقبال
          if (!ctrl.settings.soloClinicMode && nextInQueue != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: palette.accentCyan.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.accentCyan.withValues(alpha: 0.45)),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.sync_alt_rounded, color: AppColors.accentCyan, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'الدور التالي: #${nextInQueue.queueNumber} — ${nextInQueue.patient.name} (${nextInQueue.visitTypeAr})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      ctrl.callPatientToDoctorRoom(nextInQueue);
                      setState(() => _initControllersFromDraft());
                    },
                    icon: const Icon(Icons.login_rounded, size: 16),
                    label: const Text('استدعاء'),
                  ),
                ],
              ),
            ),
          ],

          // 2. شريط محرك البحث الدوائي بإطار نابض أنيق بدون ظلال
          AnimatedBuilder(
            animation: _searchPulseCtrl,
            builder: (ctx, child) {
              final pulse = _searchPulseCtrl.value;
              final baseBorder = palette.primaryEmerald.withValues(alpha: 0.45);
              final peakBorder =
                  palette.isDark ? palette.accentCyan : AppColors.royalGold;
              final borderColor = Color.lerp(baseBorder, peakBorder, pulse)!;
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _openTopDrugSearch,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: palette.bgSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: borderColor,
                      width: 1.5 + (pulse * 0.9),
                    ),
                  ),
                  child: child,
                ),
              );
            },
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: palette.primaryEmerald, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'ابحث عن دواء، مادة فعالة، أو *gm*n*600...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: palette.primaryEmerald.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.medication_rounded, size: 14, color: palette.primaryEmerald),
                      const SizedBox(width: 4),
                      Text(
                        'بحث',
                        style: TextStyle(
                          color: palette.primaryEmerald,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          // شريط البروتوكولات السريعة (إنشاء، تطبيق، وإدارة كاملة)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  avatar: Icon(Icons.add_circle_outline_rounded, size: 16, color: palette.primaryEmerald),
                  label: Text('بروتوكول جديد', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: palette.primaryEmerald)),
                  onPressed: _showCreateProtocolDialog,
                ),
                if (ctrl.clinicalProtocols.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: Icon(Icons.tune_rounded, size: 16, color: palette.textSecondary),
                    label: const Text('إدارة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    onPressed: _showManageProtocolsSheet,
                  ),
                ],
                ...ctrl.clinicalProtocols.map((proto) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(Icons.bolt_rounded, size: 16, color: palette.primaryEmerald),
                        label: Text(proto.titleAr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        onPressed: () {
                          ctrl.applyClinicalProtocol(proto);
                          if (_diagnosisCtrl.text.isEmpty && proto.diagnosisHint.isNotEmpty) {
                            _diagnosisCtrl.text = proto.diagnosisHint;
                          }
                        },
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. شريط التحليلات الحيوية الذكية للمريض الحالي
          if (insights.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: insights.map((ins) {
                final isCrit = ins.severity == 'CRITICAL';
                final isWarn = ins.severity == 'WARNING';
                final Color textCol;
                final Color bgCol;
                final Color borderCol;
                if (isCrit) {
                  textCol = palette.isDark ? AppColors.dangerRose : const Color(0xFF9F1239);
                  bgCol = palette.isDark ? AppColors.dangerRose.withValues(alpha: 0.14) : const Color(0xFFFFE4E6);
                  borderCol = palette.isDark ? AppColors.dangerRose.withValues(alpha: 0.55) : const Color(0xFFFB7185);
                } else if (isWarn) {
                  textCol = palette.isDark ? AppColors.vipGold : const Color(0xFF92400E);
                  bgCol = palette.isDark ? AppColors.vipGold.withValues(alpha: 0.14) : const Color(0xFFFEF3C7);
                  borderCol = palette.isDark ? AppColors.vipGold.withValues(alpha: 0.55) : const Color(0xFFD97706);
                } else {
                  textCol = palette.primaryEmerald;
                  bgCol = palette.primaryEmerald.withValues(alpha: palette.isDark ? 0.14 : 0.10);
                  borderCol = palette.primaryEmerald.withValues(alpha: 0.55);
                }
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: bgCol,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderCol),
                  ),
                  child: Text(
                    '${ins.labelAr}: ${ins.summaryAr}',
                    style: TextStyle(color: textCol, fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],

          // 4. تنبيهات تعارض الأدوية بالذكاء الاصطناعي (AI Drug-Drug Interaction API)
          if (ctrl.isCheckingAiInteractions)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.accentCyan),
              ),
              child: const Row(
                children: [
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('جاري فحص تعارض الأدوية بالذكاء الاصطناعي (AI Clinical API)...', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                ],
              ),
            ),
          if (alerts.isNotEmpty) ...[
            ...alerts.map((a) {
              final isHigh = a.severity == 'HIGH' || a.severity == 'ALLERGY';
              final col = isHigh ? AppColors.dangerRose : AppColors.vipGold;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: col.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: col),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: col, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${a.fromAi ? "🤖 [ذكاء اصطناعي] " : ""}${a.titleAr}',
                            style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(a.detailsAr, style: TextStyle(fontSize: 12, color: palette.textPrimary)),
                    if (a.alternativeAr != null && a.alternativeAr!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('البديل الآمن المقترح: ${a.alternativeAr}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: palette.primaryEmerald)),
                      ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
          ],

          // 5. تقسيم الشاشة: محرر الروشتة + معاينة القالب الفعلي
          LayoutBuilder(
            builder: (ctx, constraints) {
              final isWide = constraints.maxWidth > 940;
              final editorPane = _buildEditorColumn(ctrl, palette);
              final previewPane = _buildPreviewAndActions(ctrl);
              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: editorPane),
                    const SizedBox(width: 18),
                    Expanded(flex: 5, child: previewPane),
                  ],
                );
              }
              return Column(children: [editorPane, const SizedBox(height: 18), previewPane]);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEditorColumn(AppController ctrl, AppPalette palette) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 540;
        final nameField = TextField(
          controller: _nameCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'اسم المريض', prefixIcon: Icon(Icons.person_outline_rounded)),
        );
        final phoneField = TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(
            labelText: 'رقم الهاتف *',
            hintText: '010xxxxxxxx',
            prefixIcon: Icon(Icons.phone_rounded, color: AppColors.primaryEmerald),
          ),
        );

        final weightField = TextField(controller: _weightCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'الوزن (كجم)'));
        final heightField = TextField(controller: _heightCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'الطول (سم)'));
        final bpField = TextField(
          controller: _bpCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [BloodPressureSlashFormatter()],
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'الضغط', hintText: '120/80'),
        );
        final sugarField = TextField(controller: _sugarCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'السكر'));

        final diagnosisField = TextField(
          controller: _diagnosisCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'التشخيص الطبي'),
        );
        final historyField = TextField(
          controller: _historyCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'الأمراض المزمنة'),
        );
        final allergiesField = TextField(
          controller: _allergiesCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'حساسية الأدوية'),
        );

        return Card(
          child: Padding(
            padding: EdgeInsets.all(isNarrow ? 14 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'بيانات المريض',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _expandExtraVitals = !_expandExtraVitals),
                      icon: Icon(_expandExtraVitals ? Icons.expand_less : Icons.expand_more, size: 18),
                      label: Text(_expandExtraVitals ? 'إخفاء القياسات' : 'القياسات الحيوية'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (isNarrow) ...[
                  nameField,
                  const SizedBox(height: 10),
                  phoneField,
                ] else
                  Row(children: [
                    Expanded(flex: 3, child: nameField),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: phoneField),
                  ]),
                const SizedBox(height: 10),
                Builder(
                  builder: (_) {
                    final parsedDays = int.tryParse(_followUpDaysCtrl.text.trim());
                    final followDateStr = (parsedDays != null && parsedDays > 0)
                        ? DateTime.now().add(Duration(days: parsedDays)).toIso8601String().substring(0, 10)
                        : null;
                    return TextField(
                      controller: _followUpDaysCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _syncPatientToController(),
                      decoration: InputDecoration(
                        labelText: 'إعادة الكشف (بعد كام يوم)',
                        hintText: 'مثلاً: 7 أيام',
                        prefixIcon: const Icon(Icons.event_repeat_rounded),
                        suffixText: followDateStr != null ? 'الموعد: $followDateStr' : null,
                      ),
                    );
                  },
                ),

                if (_expandExtraVitals) ...[
                  const SizedBox(height: 10),
                  if (isNarrow) ...[
                    Row(children: [
                      Expanded(child: weightField),
                      const SizedBox(width: 8),
                      Expanded(child: heightField),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: bpField),
                      const SizedBox(width: 8),
                      Expanded(child: sugarField),
                    ]),
                  ] else
                    Row(children: [
                      Expanded(child: weightField),
                      const SizedBox(width: 8),
                      Expanded(child: heightField),
                      const SizedBox(width: 8),
                      Expanded(child: bpField),
                      const SizedBox(width: 8),
                      Expanded(child: sugarField),
                    ]),
                ],

                if (ctrl.isDoctorRole) ...[
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: palette.bgElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() => _expandClinicalExam = !_expandClinicalExam),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                Icon(Icons.medical_information_outlined, size: 18, color: palette.primaryEmerald),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'بيانات كشف المريض',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: palette.primaryEmerald),
                                  ),
                                ),
                                Icon(
                                  _expandClinicalExam ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                  color: palette.primaryEmerald,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_expandClinicalExam)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                            child: Column(
                              children: [
                                diagnosisField,
                                const SizedBox(height: 8),
                                if (isNarrow) ...[
                                  historyField,
                                  const SizedBox(height: 8),
                                  allergiesField,
                                ] else
                                  Row(children: [
                                    Expanded(child: historyField),
                                    const SizedBox(width: 10),
                                    Expanded(child: allergiesField),
                                  ]),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                Text(
                  'الأدوية الموصوفة (${ctrl.draftItems.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary),
                ),
                const SizedBox(height: 10),
                if (ctrl.draftItems.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
                    decoration: BoxDecoration(color: palette.bgElevated, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.medication_outlined, size: 20, color: palette.textMuted),
                        const SizedBox(width: 8),
                        Text('لا توجد أدوية مضافة', style: TextStyle(color: palette.textSecondary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )
                else
                  ...ctrl.draftItems.map((it) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: palette.bgElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.medication_rounded, color: palette.primaryEmerald),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Builder(
                                    builder: (_) {
                                      final unit = LivePrescriptionPreviewCard.singularDrugForm(it.form);
                                      final label = unit.isNotEmpty ? '${it.tradeName} ($unit)' : it.tradeName;
                                      return Text(
                                        '$label — ${it.quantity}',
                                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: palette.textPrimary),
                                      );
                                    },
                                  ),
                                  Text('${it.dosage} • ${it.frequency} • ${it.timing} • ${it.duration}', style: TextStyle(color: palette.textSecondary, fontSize: 11)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.dangerRose),
                              onPressed: () => ctrl.removeDraftItem(it.id),
                            ),
                          ],
                        ),
                      )),
                const SizedBox(height: 10),
                TextField(
                  controller: _generalNotesCtrl,
                  maxLines: 2,
                  onChanged: (v) {
                    ctrl.draftGeneralNotes = v;
                    setState(() {});
                  },
                  decoration: const InputDecoration(labelText: 'ملاحظات وتوصيات الروشتة'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreviewAndActions(AppController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LivePrescriptionPreviewCard(
          settings: ctrl.settings,
          patient: ctrl.draftPatient,
          items: ctrl.draftItems,
          generalNotes: _generalNotesCtrl.text,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () async {
                _syncPatientToController();
                final saved = await ctrl.saveCurrentPrescription();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حفظ الروشتة (${saved.id}) وإنهاء دور المريض بنجاح')));
                }
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('حفظ الروشتة'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppPalette.of(context).primaryEmerald),
              onPressed: () async {
                _syncPatientToController();
                if (WhatsAppShareService.normalizeEgyptianPhone(_phoneCtrl.text).isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('يرجى إدخال رقم هاتف المريض أولاً لإرسال الروشتة عبر واتساب'),
                      backgroundColor: AppColors.dangerRose,
                    ),
                  );
                  return;
                }
                final saved = await ctrl.saveCurrentPrescription();
                if (!mounted) return;
                await WhatsAppShareService.promptAndSharePrescription(
                  context: context,
                  rx: saved,
                  clinic: ctrl.settings,
                );
              },
              icon: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.chat_rounded,
                    size: 14,
                    color: Color(0xFF25D366),
                  ),
                ),
              ),
              label: const Text('إرسال واتساب للمريض'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                _syncPatientToController();
                await LivePrescriptionPreviewCard.printPrescription(
                  settings: ctrl.settings,
                  patient: ctrl.draftPatient,
                  items: ctrl.draftItems,
                  generalNotes: _generalNotesCtrl.text,
                  context: context,
                );
              },
              icon: const Icon(Icons.print_rounded),
              label: const Text('طباعة / PDF'),
            ),
          ],
        ),
      ],
    );
  }
}
