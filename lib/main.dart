import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:window_manager/window_manager.dart';
import 'core/config/app_config.dart';
import 'core/security/device_security_service.dart';
import 'core/services/in_app_updater_service.dart';
import 'core/state/app_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/history/history_screen.dart';
import 'features/prescriptions/prescription_writer_screen.dart';
import 'features/reception/reception_screen.dart';
import 'features/settings/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initializeApp();
  if (!kIsWeb && Platform.isWindows) {
    try {
      await windowManager.ensureInitialized();
      await windowManager.setBrightness(
        controller.themeMode == ThemeMode.dark ? Brightness.dark : Brightness.light,
      );
    } catch (_) {}
  }
  runApp(PenRxPlusUnifiedApp(controller: controller));
}

class PenRxPlusUnifiedApp extends StatefulWidget {
  final AppController controller;
  const PenRxPlusUnifiedApp({super.key, required this.controller});

  @override
  State<PenRxPlusUnifiedApp> createState() => _PenRxPlusUnifiedAppState();
}

class _PenRxPlusUnifiedAppState extends State<PenRxPlusUnifiedApp> with WidgetsBindingObserver {
  static const _windowThemeChannel = MethodChannel('com.penrxplus/window_theme');
  DateTime? _pausedAt;
  bool? _lastSyncedDark;

  bool _resolveIsDark(ThemeMode mode) {
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  }

  void _syncWindowsTitleBar(ThemeMode mode, {bool force = false}) {
    if (kIsWeb || !Platform.isWindows) return;
    final isDark = _resolveIsDark(mode);
    if (!force && _lastSyncedDark == isDark) return;
    _lastSyncedDark = isDark;
    _windowThemeChannel.invokeMethod('setTitleBarTheme', isDark).catchError((_) {});
    windowManager
        .setBrightness(isDark ? Brightness.dark : Brightness.light)
        .catchError((_) {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncWindowsTitleBar(widget.controller.themeMode, force: true);
    });
  }

  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    _syncWindowsTitleBar(widget.controller.themeMode, force: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = widget.controller;
    if (!ctrl.settings.biometricLockEnabled) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed && _pausedAt != null) {
      final elapsed = DateTime.now().difference(_pausedAt!).inSeconds;
      _pausedAt = null;
      if (elapsed >= ctrl.settings.biometricTimeoutSeconds) {
        ctrl.lockApp();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return AnimatedBuilder(
      animation: controller,
      builder: (ctx, _) {
        _syncWindowsTitleBar(controller.themeMode);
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.45)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: palette.isDark ? 0.45 : 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/images/logo-penrx.jpg',
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'العيادة محمية بالبصمة الحيوية',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 16),
                  if (widget.controller.settings.clinicPin.trim().isNotEmpty) ...[
                    TextField(
                      controller: _pinCtrl,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(hintText: 'رمز العيادة السري (PIN)'),
                      onSubmitted: (v) {
                        if (DeviceSecurityService.verifyPin(v, widget.controller.settings.clinicPin)) {
                          widget.controller.unlockApp();
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _tryBiometrics,
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: const Text('فتح بالبصمة'),
                        ),
                      ),
                      if (widget.controller.settings.clinicPin.trim().isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              if (DeviceSecurityService.verifyPin(_pinCtrl.text, widget.controller.settings.clinicPin)) {
                                widget.controller.unlockApp();
                              }
                            },
                            child: const Text('تأكيد'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MainResponsiveShell extends StatefulWidget {
  final AppController controller;
  const _MainResponsiveShell({required this.controller});

  @override
  State<_MainResponsiveShell> createState() => _MainResponsiveShellState();
}

class _MainResponsiveShellState extends State<_MainResponsiveShell> with WidgetsBindingObserver {
  bool _checkedUpdate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkUpdateOnStartup();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !controller.isLockedByBiometrics && mounted) {
      InAppUpdaterService.instance.checkOnResumeIfDue(context);
    }
  }

  Future<void> _checkUpdateOnStartup() async {
    if (_checkedUpdate) return;
    _checkedUpdate = true;
    await InAppUpdaterService.instance.checkOnStartupOnce(context);
  }

  AppController get controller => widget.controller;

  List<Map<String, dynamic>> get _destinations {
    if (controller.isReceptionDevice) {
      return [
        {
          'label': 'الاستقبال والحسابات',
          'icon': Icons.support_agent_rounded,
          'page': ReceptionScreen(controller: controller)
        },
        {
          'label': 'السجل والطباعة',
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
    final clinicTitle = controller.settings.clinicNameAr.trim().isNotEmpty
        ? '${AppConfig.appName} — ${controller.settings.clinicNameAr}'
        : AppConfig.appName;
    final modeLabel = controller.settings.soloClinicMode ? 'وضع الطبيب المنفرد' : 'العيادة المتكاملة';
    final subTitle = controller.activeStaff.fullName.trim().isNotEmpty
        ? '${controller.activeStaff.fullName} • $modeLabel'
        : modeLabel;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(isDesktop ? 68 : 62),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 18 : 12),
          decoration: BoxDecoration(
            color: palette.bgSurface,
            border: Border(bottom: BorderSide(color: palette.borderSubtle)),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                Container(
                  width: isDesktop ? 40 : 36,
                  height: isDesktop ? 40 : 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: palette.primaryEmerald.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.primaryEmerald.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/logo-penrx.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clinicTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: isDesktop ? 15 : 13.5,
                            color: palette.textPrimary),
                      ),
                      Text(
                        subTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: palette.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          ? palette.primaryEmerald.withValues(alpha: 0.16)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: selected
                              ? palette.primaryEmerald.withValues(alpha: 0.5)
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
          : Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: palette.borderSubtle)),
              ),
              child: NavigationBar(
                selectedIndex: safeIdx,
                labelBehavior: width < 480
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: controller.setTabIndex,
                destinations: tabs
                    .map((t) => NavigationDestination(
                          icon: Icon(t['icon'] as IconData),
                          label: t['label'] as String,
                        ))
                    .toList(),
              ),
            ),
    );
  }
}
