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

class _PrescriptionWriterScreenState extends State<PrescriptionWriterScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _bpCtrl;
  late TextEditingController _sugarCtrl;
  late TextEditingController _allergiesCtrl;
  late TextEditingController _historyCtrl;
  late TextEditingController _diagnosisCtrl;
  late TextEditingController _consultDateCtrl;
  late TextEditingController _generalNotesCtrl;

  bool _expandExtraVitals = false;

  @override
  void initState() {
    super.initState();
    _initControllersFromDraft();
  }

  void _initControllersFromDraft() {
    final p = widget.controller.draftPatient;
    _nameCtrl = TextEditingController(text: p.name);
    _ageCtrl = TextEditingController(text: p.age);
    _phoneCtrl = TextEditingController(text: p.phone);
    _weightCtrl = TextEditingController(text: p.weightKg);
    _heightCtrl = TextEditingController(text: p.heightCm);
    _bpCtrl = TextEditingController(text: p.bloodPressure);
    _sugarCtrl = TextEditingController(text: p.bloodSugarMgDl);
    _allergiesCtrl = TextEditingController(text: p.drugAllergies);
    _historyCtrl = TextEditingController(text: p.medicalHistory);
    _diagnosisCtrl = TextEditingController(text: p.diagnosis);
    _consultDateCtrl = TextEditingController(text: p.consultationDate);
    _generalNotesCtrl = TextEditingController(text: widget.controller.draftGeneralNotes);
  }

  @override
  void didUpdateWidget(covariant PrescriptionWriterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final p = widget.controller.draftPatient;
    if (_nameCtrl.text != p.name && p.name.isNotEmpty) {
      _nameCtrl.text = p.name;
      _ageCtrl.text = p.age;
      _phoneCtrl.text = p.phone;
      _weightCtrl.text = p.weightKg;
      _heightCtrl.text = p.heightCm;
      _bpCtrl.text = p.bloodPressure;
      _sugarCtrl.text = p.bloodSugarMgDl;
    }
  }

  void _syncPatientToController() {
    widget.controller.updateDraftPatient(
      widget.controller.draftPatient.copyWith(
        name: _nameCtrl.text.trim(),
        age: _ageCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        weightKg: _weightCtrl.text.trim(),
        heightCm: _heightCtrl.text.trim(),
        bloodPressure: _bpCtrl.text.trim(),
        bloodSugarMgDl: _sugarCtrl.text.trim(),
        drugAllergies: _allergiesCtrl.text.trim(),
        medicalHistory: _historyCtrl.text.trim(),
        diagnosis: _diagnosisCtrl.text.trim(),
        consultationDate: _consultDateCtrl.text.trim(),
      ),
    );
  }

  void _openTopDrugSearch() {
    TopSpotlightDrugSearchModal.openTopDocked(
      context,
      onDrugConfirmed: (item) => widget.controller.addDraftItem(item),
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
                color: palette.accentCyan.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.accentCyan.withOpacity(0.45)),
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

          // 2. شريط محرك البحث الدوائي (يفتح بأعلى الشاشة عند الضغط)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _openTopDrugSearch,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.primaryEmerald.withOpacity(0.6), width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: palette.primaryEmerald.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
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
                      color: palette.primaryEmerald.withOpacity(0.14),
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
          ),
          const SizedBox(height: 12),

          // شريط البروتوكولات السريعة
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ctrl.clinicalProtocols.map((proto) => Padding(
                    padding: const EdgeInsets.only(left: 8),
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
                  )).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // 3. شريط التحليلات الحيوية الذكية للمريض الحالي
          if (insights.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: insights.map((ins) {
                final col = ins.severity == 'CRITICAL'
                    ? AppColors.dangerRose
                    : (ins.severity == 'WARNING' ? AppColors.vipGold : palette.primaryEmerald);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: col.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: col.withOpacity(0.55)),
                  ),
                  child: Text('${ins.labelAr}: ${ins.summaryAr}', style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: 11.5)),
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
                  color: col.withOpacity(0.14),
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
            labelText: 'رقم الواتساب *',
            hintText: '010xxxxxxxx',
            prefixIcon: Icon(Icons.chat_rounded, color: AppColors.primaryEmerald),
          ),
        );
        final ageField = TextField(
          controller: _ageCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'السن'),
        );

        final weightField = TextField(controller: _weightCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'الوزن (كجم)'));
        final heightField = TextField(controller: _heightCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'الطول (سم)'));
        final bpField = TextField(controller: _bpCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'الضغط'));
        final sugarField = TextField(controller: _sugarCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'السكر'));

        final diagnosisField = TextField(
          controller: _diagnosisCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'التشخيص الطبي'),
        );
        final consultDateField = TextField(
          controller: _consultDateCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'موعد الاستشارة'),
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
                  Row(children: [
                    Expanded(flex: 2, child: phoneField),
                    const SizedBox(width: 8),
                    Expanded(flex: 1, child: ageField),
                  ]),
                ] else
                  Row(children: [
                    Expanded(flex: 3, child: nameField),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: phoneField),
                    const SizedBox(width: 10),
                    Expanded(flex: 1, child: ageField),
                  ]),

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
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.bgElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.primaryEmerald.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('بيانات الكشف السريري', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: palette.primaryEmerald)),
                        const SizedBox(height: 10),
                        if (isNarrow) ...[
                          diagnosisField,
                          const SizedBox(height: 8),
                          consultDateField,
                          const SizedBox(height: 8),
                          historyField,
                          const SizedBox(height: 8),
                          allergiesField,
                        ] else ...[
                          Row(children: [
                            Expanded(flex: 2, child: diagnosisField),
                            const SizedBox(width: 10),
                            Expanded(child: consultDateField),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(child: historyField),
                            const SizedBox(width: 10),
                            Expanded(child: allergiesField),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'الأدوية الموصوفة (${ctrl.draftItems.length})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _openTopDrugSearch,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('إضافة دواء'),
                    ),
                  ],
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
                                  Text('${it.tradeName} (${it.quantity})', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                                  Text('${it.dosage} • ${it.frequency} • ${it.timing} • ${it.duration}', style: TextStyle(color: palette.textSecondary, fontSize: 12)),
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
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669)),
              onPressed: () async {
                _syncPatientToController();
                final saved = await ctrl.saveCurrentPrescription();
                final pdfBytes = await LivePrescriptionPreviewCard.generatePdfBytes(
                  settings: ctrl.settings,
                  patient: saved.patient,
                  items: saved.items,
                  generalNotes: saved.generalNotes,
                );
                await WhatsAppShareService.sharePrescriptionViaWhatsApp(
                  rx: saved,
                  clinic: ctrl.settings,
                  attachmentBytes: pdfBytes,
                );
              },
              icon: const Icon(Icons.send_rounded),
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
