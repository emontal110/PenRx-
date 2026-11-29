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
  late TextEditingController _phoneCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _bpCtrl;
  late TextEditingController _sugarCtrl;
  late TextEditingController _allergiesCtrl;
  late TextEditingController _historyCtrl;
  late TextEditingController _diagnosisCtrl;
  late TextEditingController _generalNotesCtrl;

  bool _expandExtraVitals = false;
  bool _expandClinicalExam = false;

  @override
  void initState() {
    super.initState();
    _initControllersFromDraft();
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
  }

  @override
  void didUpdateWidget(covariant PrescriptionWriterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final p = widget.controller.draftPatient;
    if (_nameCtrl.text != p.name && p.name.isNotEmpty) {
      _nameCtrl.text = p.name;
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
        phone: _phoneCtrl.text.trim(),
        weightKg: _weightCtrl.text.trim(),
        heightCm: _heightCtrl.text.trim(),
        bloodPressure: _bpCtrl.text.trim(),
        bloodSugarMgDl: _sugarCtrl.text.trim(),
        drugAllergies: _allergiesCtrl.text.trim(),
        medicalHistory: _historyCtrl.text.trim(),
        diagnosis: _diagnosisCtrl.text.trim(),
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
        const SnackBar(content: Text('ط£ط¶ظپ ط£ط¯ظˆظٹط© ظ„ظ„ط±ظˆط´طھط© ط£ظˆظ„ط§ظ‹ ظ„ط­ظپط¸ظ‡ط§ ظƒط¨ط±ظˆطھظˆظƒظˆظ„')),
      );
      return;
    }
    final titleCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ط­ظپط¸ ظƒط¨ط±ظˆطھظˆظƒظˆظ„ ط¬ط¯ظٹط¯', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        content: TextField(
          controller: titleCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ط¨ط±ظˆطھظˆظƒظˆظ„'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ط¥ظ„ط؛ط§ط،')),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) Navigator.pop(ctx, true);
            },
            child: const Text('ط­ظپط¸'),
          ),
        ],
      ),
    );
    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await ctrl.saveDraftAsProtocol(titleCtrl.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('طھظ… ط­ظپط¸ "${titleCtrl.text.trim()}"')),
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
                        child: Text('ط¥ط¯ط§ط±ط© ط§ظ„ط¨ط±ظˆطھظˆظƒظˆظ„ط§طھ', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                      ),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('ظ„ط§ طھظˆط¬ط¯ ط¨ط±ظˆطھظˆظƒظˆظ„ط§طھ ظ…ط­ظپظˆط¸ط©', style: TextStyle(color: palette.textSecondary))),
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
                                      Text('${p.items.length} ط£ط¯ظˆظٹط©', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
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
                                        title: const Text('طھط¹ط¯ظٹظ„ ط§ط³ظ… ط§ظ„ط¨ط±ظˆطھظˆظƒظˆظ„', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                                        content: TextField(controller: renameCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'ط§ظ„ط§ط³ظ… ط§ظ„ط¬ط¯ظٹط¯')),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('ط¥ظ„ط؛ط§ط،')),
                                          ElevatedButton(onPressed: () => Navigator.pop(dCtx, true), child: const Text('ط­ظپط¸')),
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
          // 1. ط´ط±ظٹط· ط§ظ„ط¯ظˆط± ط§ظ„ظ‚ط§ط¯ظ… ظ…ظ† ط§ظ„ط§ط³طھظ‚ط¨ط§ظ„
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
                          'ط§ظ„ط¯ظˆط± ط§ظ„طھط§ظ„ظٹ: #${nextInQueue.queueNumber} â€” ${nextInQueue.patient.name} (${nextInQueue.visitTypeAr})',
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
                    label: const Text('ط§ط³طھط¯ط¹ط§ط،'),
                  ),
                ],
              ),
            ),
          ],

          // 2. ط´ط±ظٹط· ظ…ط­ط±ظƒ ط§ظ„ط¨ط­ط« ط§ظ„ط¯ظˆط§ط¦ظٹ (ظٹظپطھط­ ط¨ط£ط¹ظ„ظ‰ ط§ظ„ط´ط§ط´ط© ط¹ظ†ط¯ ط§ظ„ط¶ط؛ط·)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _openTopDrugSearch,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.6), width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: palette.primaryEmerald.withValues(alpha: 0.08),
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
                      'ط§ط¨ط­ط« ط¹ظ† ط¯ظˆط§ط،طŒ ظ…ط§ط¯ط© ظپط¹ط§ظ„ط©طŒ ط£ظˆ *gm*n*600...',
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
                          'ط¨ط­ط«',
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

          // ط´ط±ظٹط· ط§ظ„ط¨ط±ظˆطھظˆظƒظˆظ„ط§طھ ط§ظ„ط³ط±ظٹط¹ط© (ط¥ظ†ط´ط§ط،طŒ طھط·ط¨ظٹظ‚طŒ ظˆط¥ط¯ط§ط±ط© ظƒط§ظ…ظ„ط©)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  avatar: Icon(Icons.add_circle_outline_rounded, size: 16, color: palette.primaryEmerald),
                  label: Text('ط¨ط±ظˆطھظˆظƒظˆظ„ ط¬ط¯ظٹط¯', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: palette.primaryEmerald)),
                  onPressed: _showCreateProtocolDialog,
                ),
                if (ctrl.clinicalProtocols.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: Icon(Icons.tune_rounded, size: 16, color: palette.textSecondary),
                    label: const Text('ط¥ط¯ط§ط±ط©', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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

          // 3. ط´ط±ظٹط· ط§ظ„طھط­ظ„ظٹظ„ط§طھ ط§ظ„ط­ظٹظˆظٹط© ط§ظ„ط°ظƒظٹط© ظ„ظ„ظ…ط±ظٹط¶ ط§ظ„ط­ط§ظ„ظٹ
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
                    color: col.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: col.withValues(alpha: 0.55)),
                  ),
                  child: Text('${ins.labelAr}: ${ins.summaryAr}', style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: 11.5)),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],

          // 4. طھظ†ط¨ظٹظ‡ط§طھ طھط¹ط§ط±ط¶ ط§ظ„ط£ط¯ظˆظٹط© ط¨ط§ظ„ط°ظƒط§ط، ط§ظ„ط§طµط·ظ†ط§ط¹ظٹ (AI Drug-Drug Interaction API)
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
                  Text('ط¬ط§ط±ظٹ ظپط­طµ طھط¹ط§ط±ط¶ ط§ظ„ط£ط¯ظˆظٹط© ط¨ط§ظ„ط°ظƒط§ط، ط§ظ„ط§طµط·ظ†ط§ط¹ظٹ (AI Clinical API)...', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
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
                            '${a.fromAi ? "ًں¤– [ط°ظƒط§ط، ط§طµط·ظ†ط§ط¹ظٹ] " : ""}${a.titleAr}',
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
                        child: Text('ط§ظ„ط¨ط¯ظٹظ„ ط§ظ„ط¢ظ…ظ† ط§ظ„ظ…ظ‚طھط±ط­: ${a.alternativeAr}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: palette.primaryEmerald)),
                      ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
          ],

          // 5. طھظ‚ط³ظٹظ… ط§ظ„ط´ط§ط´ط©: ظ…ط­ط±ط± ط§ظ„ط±ظˆط´طھط© + ظ…ط¹ط§ظٹظ†ط© ط§ظ„ظ‚ط§ظ„ط¨ ط§ظ„ظپط¹ظ„ظٹ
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
          decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ظ…ط±ظٹط¶', prefixIcon: Icon(Icons.person_outline_rounded)),
        );
        final phoneField = TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(
            labelText: 'ط±ظ‚ظ… ط§ظ„ظ‡ط§طھظپ *',
            hintText: '010xxxxxxxx',
            prefixIcon: Icon(Icons.phone_rounded, color: AppColors.primaryEmerald),
          ),
        );

        final weightField = TextField(controller: _weightCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'ط§ظ„ظˆط²ظ† (ظƒط¬ظ…)'));
        final heightField = TextField(controller: _heightCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'ط§ظ„ط·ظˆظ„ (ط³ظ…)'));
        final bpField = TextField(controller: _bpCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'ط§ظ„ط¶ط؛ط·'));
        final sugarField = TextField(controller: _sugarCtrl, onChanged: (_) => _syncPatientToController(), decoration: const InputDecoration(labelText: 'ط§ظ„ط³ظƒط±'));

        final diagnosisField = TextField(
          controller: _diagnosisCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'ط§ظ„طھط´ط®ظٹطµ ط§ظ„ط·ط¨ظٹ'),
        );
        final historyField = TextField(
          controller: _historyCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'ط§ظ„ط£ظ…ط±ط§ط¶ ط§ظ„ظ…ط²ظ…ظ†ط©'),
        );
        final allergiesField = TextField(
          controller: _allergiesCtrl,
          onChanged: (_) => _syncPatientToController(),
          decoration: const InputDecoration(labelText: 'ط­ط³ط§ط³ظٹط© ط§ظ„ط£ط¯ظˆظٹط©'),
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
                        'ط¨ظٹط§ظ†ط§طھ ط§ظ„ظ…ط±ظٹط¶',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _expandExtraVitals = !_expandExtraVitals),
                      icon: Icon(_expandExtraVitals ? Icons.expand_less : Icons.expand_more, size: 18),
                      label: Text(_expandExtraVitals ? 'ط¥ط®ظپط§ط، ط§ظ„ظ‚ظٹط§ط³ط§طھ' : 'ط§ظ„ظ‚ظٹط§ط³ط§طھ ط§ظ„ط­ظٹظˆظٹط©'),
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
                                    'ط¨ظٹط§ظ†ط§طھ ظƒط´ظپ ط§ظ„ظ…ط±ظٹط¶',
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
                  'ط§ظ„ط£ط¯ظˆظٹط© ط§ظ„ظ…ظˆطµظˆظپط© (${ctrl.draftItems.length})',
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
                        Text('ظ„ط§ طھظˆط¬ط¯ ط£ط¯ظˆظٹط© ظ…ط¶ط§ظپط©', style: TextStyle(color: palette.textSecondary, fontWeight: FontWeight.w600)),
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
                                  Text('${it.dosage} â€¢ ${it.frequency} â€¢ ${it.timing} â€¢ ${it.duration}', style: TextStyle(color: palette.textSecondary, fontSize: 12)),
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
                  decoration: const InputDecoration(labelText: 'ظ…ظ„ط§ط­ط¸ط§طھ ظˆطھظˆطµظٹط§طھ ط§ظ„ط±ظˆط´طھط©'),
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
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('طھظ… ط­ظپط¸ ط§ظ„ط±ظˆط´طھط© (${saved.id}) ظˆط¥ظ†ظ‡ط§ط، ط¯ظˆط± ط§ظ„ظ…ط±ظٹط¶ ط¨ظ†ط¬ط§ط­')));
                }
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('ط­ظپط¸ ط§ظ„ط±ظˆط´طھط©'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669)),
              onPressed: () async {
                _syncPatientToController();
                if (WhatsAppShareService.normalizeEgyptianPhone(_phoneCtrl.text).isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('ظٹط±ط¬ظ‰ ط¥ط¯ط®ط§ظ„ ط±ظ‚ظ… ظ‡ط§طھظپ ط§ظ„ظ…ط±ظٹط¶ ط£ظˆظ„ط§ظ‹ ظ„ط¥ط±ط³ط§ظ„ ط§ظ„ط±ظˆط´طھط© ط¹ط¨ط± ظˆط§طھط³ط§ط¨'),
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
              icon: const Icon(Icons.send_rounded),
              label: const Text('ط¥ط±ط³ط§ظ„ ظˆط§طھط³ط§ط¨ ظ„ظ„ظ…ط±ظٹط¶'),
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
              label: const Text('ط·ط¨ط§ط¹ط© / PDF'),
            ),
          ],
        ),
      ],
    );
  }
}
