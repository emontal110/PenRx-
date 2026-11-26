import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/config/app_config.dart';
import 'core/security/device_security_service.dart';
import 'core/state/app_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/history/history_screen.dart';
import 'features/patients/patients_screen.dart';
import 'features/prescriptions/prescription_writer_screen.dart';
import 'features/reception/reception_screen.dart';
import 'features/settings/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initializeApp();
  runApp(PenRxPlusUnifiedApp(controller: controller));
}

class PenRxPlusUnifiedApp extends StatelessWidget {
  final AppController controller;
  const PenRxPlusUnifiedApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (ctx, _) {
        return MaterialApp(
          title: 'PenRX+ v2.1 — المنظومة الشاملة للعيادات والروشتات الذكية',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightClinicalTheme,
          darkTheme: AppTheme.darkLuxuryTheme,
          themeMode: controller.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 250),
          themeAnimationCurve: Curves.easeInOutCubic,
          locale: const Locale('ar', 'EG'),
          supportedLocales: const [Locale('ar', 'EG'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: controller.isLockedByBiometrics
                ? _BiometricLockScreen(controller: controller)
                : _MainResponsiveShell(controller: controller),
          ),
        );
      },
    );
  }
}

class _BiometricLockScreen extends StatefulWidget {
  final AppController controller;
  const _BiometricLockScreen({required this.controller});

  @override
  State<_BiometricLockScreen> createState() => _BiometricLockScreenState();
}

class _BiometricLockScreenState extends State<_BiometricLockScreen> {
  final TextEditingController _pinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tryBiometrics();
  }

  Future<void> _tryBiometrics() async {
    final ok = await DeviceSecurityService.authenticateWithBiometrics();
    if (ok) widget.controller.unlockApp();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: palette.bgSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: palette.primaryEmerald.withOpacity(0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.fingerprint_rounded,
                  size: 68, color: palette.primaryEmerald),
              const SizedBox(height: 14),
              const Text('العيادة محمية بالبصمة الحيوية',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 16),
              TextField(
                controller: _pinCtrl,
                obscureText: true,
                textAlign: TextAlign.center,
                decoration:
                    const InputDecoration(hintText: 'رمز العيادة السري (PIN)'),
                onSubmitted: (v) {
                  if (v.trim() == widget.controller.settings.clinicPin)
                    widget.controller.unlockApp();
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                      child: ElevatedButton.icon(
                          onPressed: _tryBiometrics,
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: const Text('فتح بالبصمة'))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (_pinCtrl.text.trim() ==
                            widget.controller.settings.clinicPin)
                          widget.controller.unlockApp();
                      },
                      child: const Text('تأكيد'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MainResponsiveShell extends StatelessWidget {
  final AppController controller;
  const _MainResponsiveShell({required this.controller});

  List<Map<String, dynamic>> get _destinations {
    if (controller.settings.soloClinicMode) {
      return [
        {
          'label': 'الرئيسية',
          'icon': Icons.dashboard_rounded,
          'page': DashboardScreen(controller: controller)
        },
        {
          'label': 'الروشتة',
          'icon': Icons.edit_document,
          'page': PrescriptionWriterScreen(controller: controller)
        },
        {
          'label': 'المرضى',
          'icon': Icons.people_alt_rounded,
          'page': PatientsScreen(controller: controller)
        },
        {
          'label': 'السجل',
          'icon': Icons.inventory_2_rounded,
          'page': HistoryScreen(controller: controller)
        },
        {
          'label': 'الإعدادات',
          'icon': Icons.settings_suggest_rounded,
          'page': SettingsScreen(controller: controller)
        },
      ];
    }
    return [
      {
        'label': 'الرئيسية',
        'icon': Icons.dashboard_rounded,
        'page': DashboardScreen(controller: controller)
      },
      {
        'label': 'الاستقبال',
        'icon': Icons.support_agent_rounded,
        'page': ReceptionScreen(controller: controller)
      },
      {
        'label': 'الروشتة',
        'icon': Icons.edit_document,
        'page': PrescriptionWriterScreen(controller: controller)
      },
      {
        'label': 'المرضى',
        'icon': Icons.people_alt_rounded,
        'page': PatientsScreen(controller: controller)
      },
      {
        'label': 'السجل',
        'icon': Icons.inventory_2_rounded,
        'page': HistoryScreen(controller: controller)
      },
      {
        'label': 'الإعدادات',
        'icon': Icons.settings_suggest_rounded,
        'page': SettingsScreen(controller: controller)
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 920;
    final palette = AppPalette.of(context);
    final tabs = _destinations;
    final safeIdx = controller.currentTabIndex.clamp(0, tabs.length - 1);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(66),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: palette.bgSurface,
            border: Border(bottom: BorderSide(color: palette.borderSubtle)),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [palette.primaryEmerald, palette.accentCyan]),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.local_hospital_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${AppConfig.appName} — ${controller.settings.clinicNameAr}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                            color: palette.textPrimary),
                      ),
                      Text(
                        '${controller.activeStaff.fullName} • ${controller.settings.soloClinicMode ? "وضع الطبيب المنفرد" : "العيادة المتكاملة"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: palette.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                // اختصار للذهاب لكارد الاشتراك داخل الإعدادات
                ActionChip(
                  avatar: const Icon(Icons.verified_user_rounded,
                      size: 15, color: AppColors.vipGold),
                  label: Text('${controller.daysRemaining}ي',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: () => controller.setTabIndex(tabs.length - 1),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Row(
        children: [
          if (isDesktop)
            Container(
              width: 235,
              decoration: BoxDecoration(
                color: palette.bgSurface,
                border: Border(left: BorderSide(color: palette.borderSubtle)),
              ),
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: tabs.asMap().entries.map((entry) {
                  final i = entry.key;
                  final t = entry.value;
                  final selected = safeIdx == i;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: selected
                          ? palette.primaryEmerald.withOpacity(0.16)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: selected
                              ? palette.primaryEmerald.withOpacity(0.5)
                              : Colors.transparent,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: Icon(t['icon'] as IconData,
                            color: selected
                                ? palette.primaryEmerald
                                : palette.textSecondary),
                        title: Text(
                          t['label'] as String,
                          style: TextStyle(
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected
                                  ? palette.textPrimary
                                  : palette.textSecondary,
                              fontSize: 13.5),
                        ),
                        onTap: () => controller.setTabIndex(i),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          Expanded(child: tabs[safeIdx]['page'] as Widget),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              backgroundColor: palette.bgSurface,
              selectedIndex: safeIdx,
              onDestinationSelected: controller.setTabIndex,
              destinations: tabs
                  .map((t) => NavigationDestination(
                        icon: Icon(t['icon'] as IconData),
                        label: t['label'] as String,
                      ))
                  .toList(),
            ),
    );
  }
}
