import 'package:flutter/material.dart';
import '../../core/models/models.dart';
import '../../core/services/whatsapp_share_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  final AppController controller;
  const DashboardScreen({super.key, required this.controller});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _dateFilter = 'ALL';

  List<SavedPrescription> get _filteredRx {
    final now = DateTime.now();
    return widget.controller.prescriptions.where((rx) {
      if (rx.isArchived) return false;
      if (_dateFilter == 'TODAY') {
        return rx.createdAt.year == now.year && rx.createdAt.month == now.month && rx.createdAt.day == now.day;
      }
      if (_dateFilter == 'WEEK') return now.difference(rx.createdAt).inDays <= 7;
      if (_dateFilter == 'MONTH') return rx.createdAt.year == now.year && rx.createdAt.month == now.month;
      return true;
    }).toList();
  }

  List<int> get _last7DaysVelocity {
    final now = DateTime.now();
    return List.generate(7, (idx) {
      final day = now.subtract(Duration(days: 6 - idx));
      return widget.controller.prescriptions.where((rx) =>
          rx.createdAt.year == day.year && rx.createdAt.month == day.month && rx.createdAt.day == day.day).length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final palette = AppPalette.of(context);
    final filtered = _filteredRx;
    final waitingCount = ctrl.todayQueue.where((q) => q.status == 'WAITING').length;
    final nextPatient = ctrl.currentActivePatientInQueue;
    final velocity = _last7DaysVelocity;
    final maxVel = velocity.fold<int>(1, (m, v) => v > m ? v : m);

    final isMobile = MediaQuery.of(context).size.width < 600;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. ط¨ط·ط§ظ‚ط© ط§ظ„طھط±ط­ظٹط¨ ط§ظ„ط¹طµط±ظٹط©
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(isMobile ? 16 : 22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: palette.heroBannerGradient),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/images/logo-penrx.jpg',
                        width: isMobile ? 46 : 54,
                        height: isMobile ? 46 : 54,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: palette.primaryEmerald.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${ctrl.activeStaff.roleAr} â€¢ ${ctrl.settings.specialtyAr}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: palette.primaryEmerald, fontWeight: FontWeight.w800, fontSize: 11),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'ظ…ط±ط­ط¨ط§ظ‹طŒ ${ctrl.settings.doctorNameAr}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: isMobile ? 18 : 22, fontWeight: FontWeight.w900, color: palette.textPrimary),
                          ),
                          Text(
                            ctrl.settings.clinicNameAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => ctrl.setTabIndex(ctrl.settings.soloClinicMode ? 1 : 2),
                      icon: const Icon(Icons.edit_document, size: 18),
                      label: const Text('ط±ظˆط´طھط© ط¬ط¯ظٹط¯ط©'),
                    ),
                    if (!ctrl.settings.soloClinicMode)
                      OutlinedButton.icon(
                        onPressed: () => ctrl.setTabIndex(1),
                        icon: const Icon(Icons.people_outline_rounded, size: 18),
                        label: Text('ط§ظ„ط§ط³طھظ‚ط¨ط§ظ„ ($waitingCount)'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. ط´ط±ظٹط· ط§ط³طھط¯ط¹ط§ط، ط§ظ„ظ…ط±ظٹط¶ ط§ظ„طھط§ظ„ظٹ
          if (!ctrl.settings.soloClinicMode && nextPatient != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.accentCyan.withValues(alpha: 0.55)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: palette.accentCyan.withValues(alpha: 0.18),
                    child: Text('#${nextPatient.queueNumber}', style: TextStyle(color: palette.accentCyan, fontWeight: FontWeight.w900, fontSize: 13)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ط§ظ„طھط§ظ„ظٹ: ${nextPatient.patient.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w900, color: palette.textPrimary, fontSize: 13.5),
                        ),
                        Text(
                          '${nextPatient.visitTypeAr} â€¢ ${nextPatient.patient.phone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => ctrl.callPatientToDoctorRoom(nextPatient),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('ط¨ط¯ط، ط§ظ„ظƒط´ظپ'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 3. ط¨ط·ط§ظ‚ط§طھ ط§ظ„ظ…ط¤ط´ط±ط§طھ ط§ظ„ط¹طµط±ظٹط© (4 KPIs)
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth > 920 ? 4 : 2;
              final kpis = [
                _kpi(palette, 'ط¥ط¬ظ…ط§ظ„ظٹ ط§ظ„ظ…ط±ط¶ظ‰', '${ctrl.deduplicatedPatients.length}', 'ظ…ظ„ظپ ظ…ظˆط­ط¯', Icons.groups_rounded, palette.primaryEmerald),
                _kpi(palette, 'ط§ظ„ط±ظˆط´طھط§طھ', '${filtered.length}', 'ظپطھط±ط© ظ†ط´ط·ط©', Icons.description_rounded, palette.accentCyan),
                _kpi(palette, 'طµظ†ط¯ظˆظ‚ ط§ظ„ظٹظˆظ…', '${ctrl.todayCashboxTotal.toStringAsFixed(0)} ط¬.ظ…', 'ط¥ظٹط±ط§ط¯ط§طھ ط§ظ„ظٹظˆظ…', Icons.account_balance_wallet_rounded, AppColors.vipGold),
                _kpi(palette, 'ط§ظ„ط§ط´طھط±ط§ظƒ', '${ctrl.daysRemaining} ظٹظˆظ…', 'ظ…طھط¨ظ‚ظٹ', Icons.verified_user_rounded, AppColors.indigoGlow),
              ];
              return GridView.builder(
                itemCount: kpis.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: isMobile ? 92 : 102,
                ),
                itemBuilder: (_, idx) => kpis[idx],
              );
            },
          ),
          const SizedBox(height: 14),

          // 4. ط§ظ„ط±ط³ظ… ط§ظ„ط¨ظٹط§ظ†ظٹ ط§ظ„ط£ط³ط¨ظˆط¹ظٹ + ط£ط­ط¯ط« ط§ظ„ط±ظˆط´طھط§طھ
          LayoutBuilder(
            builder: (ctx, c) {
              final isWide = c.maxWidth > 900;
              final chartCard = Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ط­ط±ظƒط© ط§ظ„ظƒط´ظˆظپط§طھ ظˆط§ظ„ط±ظˆط´طھط§طھ (ط¢ط®ط± 7 ط£ظٹط§ظ…)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: palette.textPrimary)),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 140,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: velocity.asMap().entries.map((e) {
                            final ratio = e.value / maxVel;
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text('${e.value}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: palette.primaryEmerald)),
                                const SizedBox(height: 4),
                                Container(
                                  width: 24,
                                  height: (95 * ratio).clamp(10, 95).toDouble(),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [palette.primaryEmerald, palette.accentCyan],
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text('ظٹظˆظ… ${e.key + 1}', style: TextStyle(fontSize: 10.5, color: palette.textSecondary)),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final recentCard = Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'ط£ط­ط¯ط« ط§ظ„ط±ظˆط´طھط§طھ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: palette.textPrimary),
                            ),
                          ),
                          ChoiceChip(label: const Text('ط§ظ„ظƒظ„'), selected: _dateFilter == 'ALL', onSelected: (_) => setState(() => _dateFilter = 'ALL')),
                          const SizedBox(width: 6),
                          ChoiceChip(label: const Text('ط§ظ„ظٹظˆظ…'), selected: _dateFilter == 'TODAY', onSelected: (_) => setState(() => _dateFilter = 'TODAY')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(child: Text('ظ„ط§ طھظˆط¬ط¯ ط±ظˆط´طھط§طھ ظ…ط³ط¬ظ„ط© ط¨ط¹ط¯.', style: TextStyle(color: palette.textSecondary))),
                        )
                      else
                        ...filtered.take(5).map((rx) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(11),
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
                                        Text(rx.patient.name.isEmpty ? 'ظ…ط±ظٹط¶ ط§ظ„ط¹ظٹط§ط¯ط©' : rx.patient.name, style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                                        Text('${rx.items.length} ط£ط¯ظˆظٹط© â€¢ ${rx.createdAt.toString().substring(0, 16)}', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.send_rounded, color: palette.primaryEmerald),
                                    onPressed: () => WhatsAppShareService.promptAndSharePrescription(
                                      context: context,
                                      rx: rx,
                                      clinic: ctrl.settings,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                    ],
                  ),
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: chartCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: recentCard),
                  ],
                );
              }
              return Column(children: [chartCard, const SizedBox(height: 14), recentCard]);
            },
          ),
        ],
      ),
    );
  }

  Widget _kpi(AppPalette palette, String title, String value, String sub, IconData icon, Color col) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: col.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: col.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: col, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: palette.textSecondary)),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: col, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
