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
  String _visitType = 'EXAM'; // EXAM ظƒط´ظپ | RE_EXAM ط¥ط¹ط§ط¯ط© ظƒط´ظپ | CONSULTATION ط§ط³طھط´ط§ط±ط© ط·ط¨ظٹط©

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
        const SnackBar(content: Text('ظٹط±ط¬ظ‰ ط¥ط¯ط®ط§ظ„ ط§ط³ظ… ط§ظ„ظ…ط±ظٹط¶ ط£ظˆظ„ط§ظ‹')),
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
        SnackBar(content: Text('طھظ… ط­ط¬ط² ط§ظ„ط¯ظˆط± ط±ظ‚ظ… #${entry.queueNumber} (${entry.visitTypeAr}) ط¨ظ†ط¬ط§ط­ ظˆظ…ط²ط§ظ…ظ†طھظ‡ ظ…ط¹ ط§ظ„ط·ط¨ظٹط¨')),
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
        backgroundColor: const Color(0xFF060A12),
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
                        '${ctrl.settings.clinicNameAr} â€” طµط§ظ„ط© ط§ظ„ط§ظ†طھط¸ط§ط±',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontSize: isMobile ? 17 : 22, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                    ),
                  ],
                ),
                const Spacer(),
                Text('ط§ظ„ط¯ظˆط± ط§ظ„ط­ط§ظ„ظٹ ط¨ط؛ط±ظپط© ط§ظ„ظƒط´ظپ', textAlign: TextAlign.center, style: TextStyle(color: const Color(0xFF94A3B8), fontSize: isMobile ? 18 : 24)),
                const SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 40 : 60, vertical: isMobile ? 24 : 34),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF06B6D4)]),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: Text(
                    current != null ? '#${current.queueNumber.toString().padLeft(2, "0")}' : '--',
                    style: TextStyle(color: Colors.white, fontSize: isMobile ? 64 : 96, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  current != null ? '${current.patient.name} (${current.visitTypeAr})' : 'ظ„ط§ ظٹظˆط¬ط¯ ظ…ط±ط¶ظ‰ ظپظٹ ط§ظ„ط§ظ†طھط¸ط§ط± ط­ط§ظ„ظٹط§ظ‹',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: isMobile ? 20 : 28, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  '${ctrl.settings.doctorNameAr} â€¢ ${ctrl.settings.specialtyAr}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: const Color(0xFF10B981), fontSize: isMobile ? 15 : 18, fontWeight: FontWeight.w700),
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
          // 1. ط´ط±ظٹط· ط§ظ„ط§ط³طھظ‚ط¨ط§ظ„ ظˆطµظ†ط¯ظˆظ‚ ط§ظ„ط­ط³ط§ط¨ط§طھ ط§ظ„ظٹظˆظ…ظٹ + ط´ط§ط´ط© ط§ظ„ط§ظ†طھط¸ط§ط±
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: palette.heroBannerGradient),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.4)),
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
                    Text('ظ…ظ†ط¸ظˆظ…ط© ط§ظ„ط§ط³طھظ‚ط¨ط§ظ„ ظˆط­ط¬ط² ط§ظ„ط£ط¯ظˆط§ط± ط§ظ„ط°ظƒظٹط©', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                    Text(
                      'ط¥ط¬ظ…ط§ظ„ظٹ ط£ط¯ظˆط§ط± ط§ظ„ظٹظˆظ…: ${queue.length} â€¢ طµظ†ط¯ظˆظ‚ ط§ظ„ط­ط³ط§ط¨ط§طھ ط§ظ„ظٹظˆظ…ظٹ: ${ctrl.todayCashboxTotal.toStringAsFixed(0)} ط¬.ظ…',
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
                      label: const Text('ظ…ط²ط§ظ…ظ†ط© ظپظˆط±ظٹط©'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _openWaitingRoomTvMode,
                      icon: const Icon(Icons.tv_rounded, size: 18),
                      label: const Text('ط´ط§ط´ط© ط§ظ†طھط¸ط§ط± ط§ظ„ظ…ط±ط¶ظ‰ TV'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. طھظ†ط¨ظٹظ‡ ظ…ظˆط§ط¹ظٹط¯ ط§ظ„ط§ط³طھط´ط§ط±ط© ط§ظ„ظ…ط³طھط­ظ‚ط© ط§ظ„ظٹظˆظ… (Smart Follow-Up Reminders)
          if (followUps.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('طھط°ظƒظٹط± ظ…ظˆط§ط¹ظٹط¯ ط§ظ„ط§ط³طھط´ط§ط±ط© ط§ظ„ظٹظˆظ… (${followUps.length})', style: TextStyle(fontWeight: FontWeight.w900, color: palette.primaryEmerald)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: followUps.map((rx) {
                        return ActionChip(
                          avatar: const Icon(Icons.notifications_active_rounded, size: 16, color: AppColors.vipGold),
                          label: Text('${rx.patient.name} â€” ط¥ط±ط³ط§ظ„ طھط°ظƒظٹط± ظˆط§طھط³ط§ط¨'),
                          onPressed: () async {
                            final msg = 'ظ…ط±ط­ط¨ط§ظ‹ ${rx.patient.name}طŒ ظ†ط°ظƒط±ظƒظ… ط¨ظ…ظˆط¹ط¯ ط§ظ„ط§ط³طھط´ط§ط±ط© ط§ظ„ظٹظˆظ… ظپظٹ ${ctrl.settings.clinicNameAr}.';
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

          // 3. ظ†ظ…ظˆط°ط¬ طھط³ط¬ظٹظ„ ط§ظ„ظ…ط±ظٹط¶ ظˆط­ط¬ط² ط§ظ„ط¯ظˆط± + ظ‚ط§ط¦ظ…ط© ط§ظ„ط·ط§ط¨ظˆط±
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
    final isMobile = MediaQuery.of(context).size.width < 600;
    final nameField = TextField(
      controller: _nameCtrl,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'ط§ط³ظ… ط§ظ„ظ…ط±ظٹط¶ ط«ظ„ط§ط«ظٹط§ظ‹ *', prefixIcon: Icon(Icons.person_rounded)),
    );
    final phoneField = TextField(
      controller: _phoneCtrl,
      keyboardType: TextInputType.phone,
      decoration: const InputDecoration(
        labelText: 'ط±ظ‚ظ… ط§ظ„ظˆط§طھط³ط§ط¨ *',
        hintText: '010xxxxxxxx',
        prefixIcon: Icon(Icons.chat_rounded, color: AppColors.primaryEmerald),
      ),
    );
    final ageField = TextField(
      controller: _ageCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'ط§ظ„ط³ظ†'),
    );
    final genderField = DropdownButtonFormField<String>(
      initialValue: _gender,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'ط§ظ„ظ†ظˆط¹'),
      items: const [
        DropdownMenuItem(value: 'MALE', child: Text('ط°ظƒط±')),
        DropdownMenuItem(value: 'FEMALE', child: Text('ط£ظ†ط«ظ‰')),
      ],
      onChanged: (v) => setState(() => _gender = v ?? 'MALE'),
    );
    final bloodField = DropdownButtonFormField<String>(
      initialValue: _bloodType,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'ط§ظ„ظپطµظٹظ„ط©'),
      items: BloodTypeCatalog.allTypes.map((bt) => DropdownMenuItem(value: bt, child: Text(bt))).toList(),
      onChanged: (v) => setState(() => _bloodType = v ?? 'O+'),
    );
    final heightField = TextField(
      controller: _heightCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'ط§ظ„ط·ظˆظ„ (ط³ظ…)'),
    );
    final weightField = TextField(
      controller: _weightCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'ط§ظ„ظˆط²ظ† (ظƒط¬ظ…)'),
    );
    final bpField = TextField(
      controller: _bpCtrl,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'ط§ظ„ط¶ط؛ط· (120/80)'),
    );
    final sugarField = TextField(
      controller: _sugarCtrl,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'ط§ظ„ط³ظƒط± (mg/dL)'),
    );
    final sugarTypeField = DropdownButtonFormField<String>(
      initialValue: _sugarType,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'ظ†ظˆط¹ ط§ظ„ط³ظƒط±'),
      items: const [
        DropdownMenuItem(value: 'RANDOM', child: Text('ط¹ط´ظˆط§ط¦ظٹ')),
        DropdownMenuItem(value: 'FASTING', child: Text('طµط§ط¦ظ…')),
        DropdownMenuItem(value: 'POST_MEAL', child: Text('ظپط§ط·ط±')),
      ],
      onChanged: (v) => setState(() => _sugarType = v ?? 'RANDOM'),
    );
    final feeField = TextField(
      controller: _feeCtrl,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(labelText: 'ط§ظ„ط±ط³ظˆظ… (ط¬.ظ…)'),
    );

    return Card(
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 14 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('طھط³ط¬ظٹظ„ ظ…ط±ظٹط¶ ظˆط­ط¬ط² ط¯ظˆط±', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('ظƒط´ظپ ط¬ط¯ظٹط¯'),
                  selected: _visitType == 'EXAM',
                  onSelected: (_) => _onVisitTypeChanged('EXAM'),
                ),
                ChoiceChip(
                  label: const Text('ط¥ط¹ط§ط¯ط© ظƒط´ظپ'),
                  selected: _visitType == 'RE_EXAM',
                  onSelected: (_) => _onVisitTypeChanged('RE_EXAM'),
                ),
                ChoiceChip(
                  label: const Text('ط§ط³طھط´ط§ط±ط© ط·ط¨ظٹط©'),
                  selected: _visitType == 'CONSULTATION',
                  onSelected: (_) => _onVisitTypeChanged('CONSULTATION'),
                ),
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
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: bpField),
                const SizedBox(width: 8),
                Expanded(child: feeField),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: sugarField),
                const SizedBox(width: 8),
                Expanded(child: sugarTypeField),
              ]),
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
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: heightField),
                const SizedBox(width: 10),
                Expanded(child: weightField),
                const SizedBox(width: 10),
                Expanded(child: bpField),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: sugarField),
                const SizedBox(width: 10),
                Expanded(child: sugarTypeField),
                const SizedBox(width: 10),
                Expanded(child: feeField),
              ]),
            ],

            // ظ„ظˆط­ط© ط§ظ„طھط­ظ„ظٹظ„ط§طھ ط§ظ„ط­ظٹظˆظٹط© ط§ظ„ط°ظƒظٹط© ط§ظ„ظپظˆط±ظٹط© (BMI + ط§ظ„ظˆط²ظ† ط§ظ„ط²ط§ط¦ط¯ + ط§ظ„ط¶ط؛ط· + ط§ظ„ط³ظƒط±)
            if (insights.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.bgElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ط§ظ„طھط­ظ„ظٹظ„ ط§ظ„ط­ظٹظˆظٹ ط§ظ„ط°ظƒظٹ ط§ظ„طھظ„ظ‚ط§ط¦ظٹ ظ„ظ„ظ‚ظٹط§ط³ط§طھ:', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: palette.primaryEmerald)),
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
                              child: Text('${ins.labelAr} â€” ${ins.summaryAr}', style: TextStyle(fontSize: 11.5, color: palette.textPrimary, fontWeight: FontWeight.w600)),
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
                label: const Text('طھط³ط¬ظٹظ„ ط§ظ„ظ…ط±ظٹط¶ ظˆط­ط¬ط² ط§ظ„ط¯ظˆط± ظˆط¥ط±ط³ط§ظ„ظ‡ ظ„ظ‚ط§ط¦ظ…ط© ط§ظ„ط·ط¨ظٹط¨'),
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
            Text('ظ‚ط§ط¦ظ…ط© ط§ظ„ط§ظ†طھط¸ط§ط± ظˆط­ط¬ط² ط§ظ„ط£ط¯ظˆط§ط± ط§ظ„ظٹظˆظ… (${queue.length})', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: palette.textPrimary)),
            const SizedBox(height: 12),
            if (queue.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text('ظ„ط§ ظٹظˆط¬ط¯ ظ…ط±ط¶ظ‰ ظپظٹ ظ‚ط§ط¦ظ…ط© ط§ظ„ط§ظ†طھط¸ط§ط± ط§ظ„ظٹظˆظ… ط¨ط¹ط¯.', style: TextStyle(color: palette.textSecondary)),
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
                    border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: statusColor.withValues(alpha: 0.2),
                        child: Text('#${q.queueNumber}', style: TextStyle(color: statusColor, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(q.patient.name, style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                            Text(
                              '${q.visitTypeAr} â€¢ ${q.statusAr} â€¢ ${q.feeEgp.toStringAsFixed(0)} ط¬.ظ…',
                              style: TextStyle(fontSize: 11.5, color: statusColor, fontWeight: FontWeight.w700),
                            ),
                            if (q.patient.bloodPressure.isNotEmpty || q.patient.bloodSugarMgDl.isNotEmpty)
                              Text(
                                'ط¶ط؛ط·: ${q.patient.bloodPressure} | ط³ظƒط±: ${q.patient.bloodSugarMgDl} | ظپطµظٹظ„ط©: ${q.patient.bloodType}',
                                style: TextStyle(fontSize: 11, color: palette.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      if (q.status != 'DONE')
                        ElevatedButton.icon(
                          onPressed: () => ctrl.callPatientToDoctorRoom(q),
                          icon: const Icon(Icons.medical_services_rounded, size: 16),
                          label: const Text('ط§ط³طھط¯ط¹ط§ط،'),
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
