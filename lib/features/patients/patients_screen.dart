import 'package:flutter/material.dart';
import '../../core/models/models.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';

class PatientsScreen extends StatefulWidget {
  final AppController controller;
  const PatientsScreen({super.key, required this.controller});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _genderFilter = 'ALL';

  void _openPatientTrendSheet(BuildContext context, PatientVitals patient, List<SavedPrescription> history) {
    final palette = AppPalette.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.bgSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'ظ…ظ„ظپ ط§ظ„ظ…ط±ظٹط¶: ${patient.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: palette.textPrimary),
                  ),
                ),
                IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close_rounded)),
              ],
            ),
            Text('ظˆط§طھط³ط§ط¨: ${patient.phone} â€¢ ظپطµظٹظ„ط© ط§ظ„ط¯ظ…: ${patient.bloodType.isEmpty ? "â€”" : patient.bloodType} â€¢ ط¹ط¯ط¯ ط§ظ„ط²ظٹط§ط±ط§طھ: ${history.length}', style: TextStyle(color: palette.textSecondary, fontSize: 12.5)),
            const SizedBox(height: 14),
            Text('ظ…ظ‚ط§ط±ظ†ط© طھط·ظˆط± ط§ظ„ظ‚ظٹط§ط³ط§طھ ط§ظ„ط­ظٹظˆظٹط© ط¹ط¨ط± ط§ظ„ط²ظٹط§ط±ط§طھ (ط§ظ„ط¶ط؛ط· / ط§ظ„ط³ظƒط± / ط§ظ„ظˆط²ظ†):', style: TextStyle(fontWeight: FontWeight.w900, color: palette.primaryEmerald)),
            const SizedBox(height: 8),
            ...history.map((rx) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('طھط§ط±ظٹط® ط§ظ„ط²ظٹط§ط±ط©: ${rx.createdAt.toString().substring(0, 10)}', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                          Text('${rx.items.length} ط£ط¯ظˆظٹط©', style: TextStyle(color: palette.primaryEmerald, fontWeight: FontWeight.w800, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 12,
                        children: [
                          Text('ط§ظ„ظˆط²ظ†: ${rx.patient.weightKg.isEmpty ? "â€”" : "${rx.patient.weightKg} ظƒط¬ظ…"}', style: const TextStyle(fontSize: 12)),
                          Text('ط§ظ„ط¶ط؛ط·: ${rx.patient.bloodPressure.isEmpty ? "â€”" : rx.patient.bloodPressure}', style: const TextStyle(fontSize: 12)),
                          Text('ط§ظ„ط³ظƒط±: ${rx.patient.bloodSugarMgDl.isEmpty ? "â€”" : rx.patient.bloodSugarMgDl}', style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                      if (rx.patient.diagnosis.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('ط§ظ„طھط´ط®ظٹطµ: ${rx.patient.diagnosis}', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                        ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final allPatients = widget.controller.deduplicatedPatients;
    final query = _searchCtrl.text.trim().toLowerCase();

    final filtered = allPatients.where((entry) {
      final p = entry['patient'] as PatientVitals;
      if (_genderFilter != 'ALL' && p.gender != _genderFilter) return false;
      if (query.isEmpty) return true;
      return p.name.toLowerCase().contains(query) || p.phone.contains(query) || p.medicalHistory.toLowerCase().contains(query);
    }).toList();

    final isMobile = MediaQuery.of(context).size.width < 600;

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ط³ط¬ظ„ ط§ظ„ظ…ط±ط¶ظ‰',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: isMobile ? 18 : 20, fontWeight: FontWeight.w900, color: palette.textPrimary),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => widget.controller.setTabIndex(widget.controller.settings.soloClinicMode ? 1 : 2),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('ط±ظˆط´طھط© ط¬ط¯ظٹط¯ط©'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isMobile) ...[
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'ط§ط¨ط­ط« ط¨ط§ظ„ط§ط³ظ… ط£ظˆ ط±ظ‚ظ… ط§ظ„ظˆط§طھط³ط§ط¨...', prefixIcon: Icon(Icons.search_rounded)),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(label: const Text('ط§ظ„ظƒظ„'), selected: _genderFilter == 'ALL', onSelected: (_) => setState(() => _genderFilter = 'ALL')),
                  const SizedBox(width: 6),
                  ChoiceChip(label: const Text('ط°ظƒظˆط±'), selected: _genderFilter == 'MALE', onSelected: (_) => setState(() => _genderFilter = 'MALE')),
                  const SizedBox(width: 6),
                  ChoiceChip(label: const Text('ط¥ظ†ط§ط«'), selected: _genderFilter == 'FEMALE', onSelected: (_) => setState(() => _genderFilter = 'FEMALE')),
                ],
              ),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'ط§ط¨ط­ط« ط¨ط§ط³ظ… ط§ظ„ظ…ط±ظٹط¶ ط£ظˆ ط±ظ‚ظ… ط§ظ„ظˆط§طھط³ط§ط¨...', prefixIcon: Icon(Icons.search_rounded)),
                  ),
                ),
                const SizedBox(width: 10),
                ChoiceChip(label: const Text('ط§ظ„ظƒظ„'), selected: _genderFilter == 'ALL', onSelected: (_) => setState(() => _genderFilter = 'ALL')),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('ط°ظƒظˆط±'), selected: _genderFilter == 'MALE', onSelected: (_) => setState(() => _genderFilter = 'MALE')),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('ط¥ظ†ط§ط«'), selected: _genderFilter == 'FEMALE', onSelected: (_) => setState(() => _genderFilter = 'FEMALE')),
              ],
            ),
          const SizedBox(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text('ظ„ط§ ظٹظˆط¬ط¯ ظ…ط±ط¶ظ‰ ظ…ط³ط¬ظ„ظˆظ† ط¨ط¹ط¯.', style: TextStyle(color: palette.textSecondary)))
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final entry = filtered[i];
                      final p = entry['patient'] as PatientVitals;
                      final visits = entry['visitCount'] as int;
                      final history = entry['prescriptions'] as List<SavedPrescription>;
                      final initial = p.name.trim().isNotEmpty ? p.name.trim().characters.first : 'ظ…';

                      final infoRow = Row(
                        children: [
                          CircleAvatar(
                            radius: 21,
                            backgroundColor: palette.primaryEmerald.withValues(alpha: 0.16),
                            child: Text(initial, style: TextStyle(color: palette.primaryEmerald, fontWeight: FontWeight.w900)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name.isEmpty ? 'ظ…ط±ظٹط¶ ط§ظ„ط¹ظٹط§ط¯ط©' : p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.textPrimary)),
                                Text('ظˆط§طھط³ط§ط¨: ${p.phone} â€¢ ط§ظ„ط²ظٹط§ط±ط§طھ: $visits â€¢ ط§ظ„ظپطµظٹظ„ط©: ${p.bloodType.isEmpty ? "â€”" : p.bloodType}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: palette.textSecondary)),
                              ],
                            ),
                          ),
                        ],
                      );

                      final actions = [
                        OutlinedButton.icon(
                          onPressed: () => _openPatientTrendSheet(context, p, history),
                          icon: const Icon(Icons.show_chart_rounded, size: 17),
                          label: const Text('طھط·ظˆط± ط§ظ„ظ‚ظٹط§ط³ط§طھ'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            widget.controller.updateDraftPatient(p);
                            widget.controller.setTabIndex(widget.controller.settings.soloClinicMode ? 1 : 2);
                          },
                          child: const Text('ط±ظˆط´طھط©'),
                        ),
                      ];

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.bgSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: palette.borderSubtle),
                        ),
                        child: isMobile
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  infoRow,
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(child: actions[0]),
                                      actions[1],
                                      Expanded(child: actions[2]),
                                    ],
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(child: infoRow),
                                  const SizedBox(width: 10),
                                  ...actions,
                                ],
                              ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
