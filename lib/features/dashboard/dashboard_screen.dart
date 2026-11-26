import 'package:flutter/material.dart';
import '../../core/models/models.dart';
import '../../core/services/drug_search_engine.dart';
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. بطاقة الترحيب العصرية + التبديل السريع بين وضع العيادة المتكاملة ووضع الطبيب المنفرد
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: palette.heroBannerGradient),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.primaryEmerald.withOpacity(0.4)),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 14,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: palette.primaryEmerald.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${ctrl.activeStaff.roleAr} • ${ctrl.settings.specialtyAr}',
                            style: TextStyle(color: palette.primaryEmerald, fontWeight: FontWeight.w800, fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('مرحباً، ${ctrl.settings.doctorNameAr}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                    Text(
                      '${ctrl.settings.clinicNameAr} • ${DrugSearchEngine.instance.totalLoadedDrugs}+ دواء جاهز للبحث الفوري',
                      style: TextStyle(color: palette.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => ctrl.setTabIndex(ctrl.settings.soloClinicMode ? 1 : 2),
                      icon: const Icon(Icons.edit_document, size: 18),
                      label: const Text('كتابة روشتة جديدة'),
                    ),
                    if (!ctrl.settings.soloClinicMode)
                      OutlinedButton.icon(
                        onPressed: () => ctrl.setTabIndex(1),
                        icon: const Icon(Icons.people_outline_rounded, size: 18),
                        label: Text('الاستقبال والطابور ($waitingCount انتظار)'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. شريط استدعاء المريض التالي مباشرة من الصفحة الرئيسية
          if (!ctrl.settings.soloClinicMode && nextPatient != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.accentCyan.withOpacity(0.55)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: palette.accentCyan.withOpacity(0.18),
                    child: Text('#${nextPatient.queueNumber}', style: TextStyle(color: palette.accentCyan, fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('المريض التالي في صالة الانتظار: ${nextPatient.patient.name}', style: TextStyle(fontWeight: FontWeight.w900, color: palette.textPrimary)),
                        Text('${nextPatient.visitTypeAr} • واتساب: ${nextPatient.patient.phone}', style: TextStyle(fontSize: 12, color: palette.textSecondary)),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => ctrl.callPatientToDoctorRoom(nextPatient),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('بدء الكشف الآن'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // 3. بطاقات المؤشرات العصرية (4 KPIs)
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth > 920 ? 4 : (c.maxWidth > 540 ? 2 : 1);
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.25,
                children: [
                  _kpi(palette, 'إجمالي المرضى', '${ctrl.deduplicatedPatients.length}', 'ملفات موحدة', Icons.groups_rounded, palette.primaryEmerald),
                  _kpi(palette, 'الروشتات المحررة', '${filtered.length}', 'فترة نشطة', Icons.description_rounded, palette.accentCyan),
                  _kpi(palette, 'صندوق اليوم', '${ctrl.todayCashboxTotal.toStringAsFixed(0)} ج.م', 'إيرادات الاستقبال', Icons.account_balance_wallet_rounded, AppColors.vipGold),
                  _kpi(palette, 'صلاحية الاشتراك', '${ctrl.daysRemaining} يوم', 'متبقي من الباقة', Icons.verified_user_rounded, AppColors.indigoGlow),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('أحدث الروشتات (مشاركة واتساب)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: palette.textPrimary)),
                          Wrap(
                            spacing: 6,
                            children: [
                              ChoiceChip(label: const Text('الكل'), selected: _dateFilter == 'ALL', onSelected: (_) => setState(() => _dateFilter = 'ALL')),
                              ChoiceChip(label: const Text('اليوم'), selected: _dateFilter == 'TODAY', onSelected: (_) => setState(() => _dateFilter = 'TODAY')),
                            ],
                          ),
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
                                    onPressed: () => WhatsAppShareService.sharePrescriptionViaWhatsApp(rx: rx, clinic: ctrl.settings),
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: palette.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: col.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: col.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: col),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                Text(sub, style: TextStyle(fontSize: 10.5, color: col, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
