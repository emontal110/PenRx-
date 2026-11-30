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

  List<MapEntry<String, int>> get _topPrescribedDrugs {
    final counts = <String, int>{};
    for (final rx in widget.controller.prescriptions) {
      if (rx.isArchived) continue;
      for (final item in rx.items) {
        final name = item.tradeName.trim();
        if (name.isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(5).toList();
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
          // 1. بطاقة الترحيب العصرية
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
                              '${ctrl.activeStaff.roleAr} • ${ctrl.settings.specialtyAr}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: palette.primaryEmerald, fontWeight: FontWeight.w800, fontSize: 11),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'مرحباً، ${ctrl.settings.doctorNameAr}',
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
                      label: const Text('روشتة جديدة'),
                    ),
                    if (!ctrl.settings.soloClinicMode)
                      OutlinedButton.icon(
                        onPressed: () => ctrl.setTabIndex(1),
                        icon: const Icon(Icons.people_outline_rounded, size: 18),
                        label: Text('الاستقبال ($waitingCount)'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. بطاقة المريض التالي في الطابور (Next Patient Spotlight)
          if (!ctrl.settings.soloClinicMode && nextPatient != null) ...[
            Builder(
              builder: (_) {
                final np = nextPatient.patient;
                final vitalsChips = <String>[
                  if (np.age.isNotEmpty) 'السن: ${np.age}',
                  if (np.bloodPressure.isNotEmpty) 'الضغط: ${np.bloodPressure}',
                  if (np.bloodSugarMgDl.isNotEmpty) 'السكر: ${np.bloodSugarMgDl}',
                  if (np.bmi != null) 'BMI: ${np.bmi}',
                ];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.bgSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: palette.accentCyan.withValues(alpha: 0.55), width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: palette.accentCyan.withValues(alpha: 0.16),
                            child: Text(
                              '#${nextPatient.queueNumber}',
                              style: TextStyle(color: palette.accentCyan, fontWeight: FontWeight.w900, fontSize: 13.5),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: palette.primaryEmerald.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'المريض التالي في الطابور • ${nextPatient.visitTypeAr}',
                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: palette.primaryEmerald),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  np.name.isEmpty ? 'مريض العيادة' : np.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w900, color: palette.textPrimary, fontSize: 15),
                                ),
                                if (np.phone.isNotEmpty)
                                  Text(
                                    'واتساب: ${np.phone}',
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
                            label: const Text('بدء الكشف الآن'),
                          ),
                        ],
                      ),
                      if (vitalsChips.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: vitalsChips.map((chip) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: palette.bgElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: palette.borderSubtle),
                            ),
                            child: Text(chip, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.textSecondary)),
                          )).toList(),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
          ],

          // 3. بطاقات المؤشرات العصرية (4 KPIs)
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth > 920 ? 4 : 2;
              final kpis = [
                _kpi(palette, 'إجمالي المرضى', '${ctrl.deduplicatedPatients.length}', 'ملف موحد', Icons.groups_rounded, palette.primaryEmerald),
                _kpi(palette, 'الروشتات', '${filtered.length}', 'فترة نشطة', Icons.description_rounded, palette.accentCyan),
                _kpi(palette, 'صندوق اليوم', '${ctrl.todayCashboxTotal.toStringAsFixed(0)} ج.م', 'إيرادات اليوم', Icons.account_balance_wallet_rounded, AppColors.vipGold),
                _kpi(palette, 'الاشتراك', '${ctrl.daysRemaining} يوم', 'متبقي', Icons.verified_user_rounded, AppColors.indigoGlow),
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

          // 4. الرسم البياني الأسبوعي + أحدث الروشتات
          LayoutBuilder(
            builder: (ctx, c) {
              final isWide = c.maxWidth > 900;
              final chartCard = Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('حركة الكشوفات والروشتات (آخر 7 أيام)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: palette.textPrimary)),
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
                                Text('يوم ${e.key + 1}', style: TextStyle(fontSize: 10.5, color: palette.textSecondary)),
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
                              'أحدث الروشتات',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: palette.textPrimary),
                            ),
                          ),
                          ChoiceChip(label: const Text('الكل'), selected: _dateFilter == 'ALL', onSelected: (_) => setState(() => _dateFilter = 'ALL')),
                          const SizedBox(width: 6),
                          ChoiceChip(label: const Text('اليوم'), selected: _dateFilter == 'TODAY', onSelected: (_) => setState(() => _dateFilter = 'TODAY')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(child: Text('لا توجد روشتات مسجلة بعد.', style: TextStyle(color: palette.textSecondary))),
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
                                        Text(rx.patient.name.isEmpty ? 'مريض العيادة' : rx.patient.name, style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
                                        Text('${rx.items.length} أدوية • ${rx.createdAt.toString().substring(0, 16)}', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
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
          const SizedBox(height: 14),

          // 5. أكثر الأدوية استخداماً في عيادتك (Top Prescribed Drugs)
          Builder(
            builder: (_) {
              final topDrugs = _topPrescribedDrugs;
              final maxCount = topDrugs.isEmpty ? 1 : topDrugs.first.value;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.medication_rounded, color: palette.primaryEmerald, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'أكثر الأدوية استخداماً في عيادتك',
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: palette.textPrimary),
                            ),
                          ),
                          if (topDrugs.isNotEmpty)
                            Text(
                              'أعلى ${topDrugs.length}',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.primaryEmerald),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (topDrugs.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'ستظهر هنا أكثر الأدوية استخداماً فور حفظ أول روشتة.',
                              style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
                            ),
                          ),
                        )
                      else
                        ...topDrugs.asMap().entries.map((entry) {
                          final rank = entry.key + 1;
                          final drug = entry.value;
                          final ratio = (drug.value / maxCount).clamp(0.08, 1.0);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: palette.primaryEmerald.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '$rank',
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: palette.primaryEmerald),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        drug.key,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: palette.textPrimary),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${drug.value} مرة',
                                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.accentCyan),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 6,
                                    backgroundColor: palette.bgElevated,
                                    valueColor: AlwaysStoppedAnimation<Color>(palette.primaryEmerald),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              );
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
