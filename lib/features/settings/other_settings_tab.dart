import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart' as intl;
import '../../core/services/in_app_updater_service.dart';
import '../../core/config/app_config.dart';
import '../../core/security/device_security_service.dart';
import '../../core/services/sync_and_backup_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_theme.dart';

class OtherSettingsTab extends StatefulWidget {
  final AppController controller;
  const OtherSettingsTab({super.key, required this.controller});

  @override
  State<OtherSettingsTab> createState() => _OtherSettingsTabState();
}

class _OtherSettingsTabState extends State<OtherSettingsTab> {
  int _innerTab = 0; // 0: الإعدادات العامة | 1: النسخ الاحتياطي والكاش
  bool _isCheckingUpdate = false;
  bool _isSyncingLicense = false;
  bool _isTogglingBiometric = false;

  // Backup & Cache state
  List<File> _localBackups = [];
  List<Map<String, dynamic>> _cloudBackups = [];
  String _dbSize = 'KB 0.0';
  int _archiveMonths = 6;
  bool _isLoadingBackups = false;
  bool _isUploadingCloud = false;

  @override
  void initState() {
    super.initState();
    _loadBackupData();
  }

  Future<void> _loadBackupData() async {
    final ctrl = widget.controller;
    if (mounted) setState(() => _isLoadingBackups = true);
    final locals = await SyncAndBackupService.instance.listLocalBackups();
    final dbSize = await SyncAndBackupService.instance.getDatabaseSizeFormatted(
      settings: ctrl.settings,
      branches: ctrl.branches,
      prescriptions: ctrl.prescriptions,
      customDrugs: ctrl.customDrugs,
    );
    final clouds = await SyncAndBackupService.instance.fetchCloudBackups();
    if (mounted) {
      setState(() {
        _localBackups = locals;
        _dbSize = dbSize;
        _cloudBackups = clouds;
        _isLoadingBackups = false;
      });
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.dangerRose : null,
      ),
    );
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_isTogglingBiometric) return;
    setState(() => _isTogglingBiometric = true);
    try {
      if (value) {
        final supported = await DeviceSecurityService.isBiometricHardwareAvailable();
        if (!supported) {
          _showMsg('هذا الجهاز لا يدعم مستشعر البصمة أو قفل الشاشة حالياً.', isError: true);
          return;
        }
        final ok = await DeviceSecurityService.authenticateWithBiometrics(
          reason: 'قم بتأكيد بصمتك لتفعيل الحماية والقفل التلقائي',
        );
        if (!ok) {
          _showMsg('لم يتم التحقق من البصمة، لم يُفعّل القفل.', isError: true);
          return;
        }
      }
      await widget.controller.updateSettings(
        widget.controller.settings.copyWith(biometricLockEnabled: value),
      );
      _showMsg(
        value
            ? 'تم تفعيل الدخول بالبصمة والقفل التلقائي بنجاح'
            : 'تم إلغاء قفل البصمة',
      );
    } finally {
      if (mounted) setState(() => _isTogglingBiometric = false);
    }
  }

  Future<void> _openSetPinDialog() async {
    final pinCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعيين رمز القفل السري (PIN)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: pinCtrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'الرمز السري (4 أرقام أو أكثر)'),
        ),
        actions: [
          if (widget.controller.settings.clinicPin.trim().isNotEmpty)
            TextButton(
              onPressed: () async {
                await widget.controller.updateSettings(
                  widget.controller.settings.copyWith(clinicPin: ''),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _showMsg('تم إلغاء الرمز السري الاحتياطي');
              },
              child: const Text('إلغاء الرمز', style: TextStyle(color: AppColors.dangerRose)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          ElevatedButton(
            onPressed: () async {
              final raw = pinCtrl.text.trim();
              if (raw.length < 4) {
                _showMsg('يجب أن يكون الرمز 4 أرقام على الأقل', isError: true);
                return;
              }
              await widget.controller.updateSettings(
                widget.controller.settings.copyWith(clinicPin: DeviceSecurityService.hashPin(raw)),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _showMsg('تم حفظ وتشفير رمز القفل السري بنجاح');
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditClinicProfileSheet() async {
    final s = widget.controller.settings;
    final nameCtrl = TextEditingController(text: s.clinicNameAr);
    final subCtrl = TextEditingController(text: s.clinicSubtitleAr);
    final phoneCtrl = TextEditingController(text: s.phone);
    final addrCtrl = TextEditingController(text: s.address);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('تعديل اسم وبيانات العيادة', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                  ),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم العيادة')),
              const SizedBox(height: 10),
              TextField(controller: subCtrl, decoration: const InputDecoration(labelText: 'الوصف المختصر')),
              const SizedBox(height: 10),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف')),
              const SizedBox(height: 10),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'العنوان')),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  await widget.controller.updateSettings(s.copyWith(
                    clinicNameAr: nameCtrl.text.trim(),
                    clinicSubtitleAr: subCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    address: addrCtrl.text.trim(),
                  ));
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showMsg('تم تحديث بيانات العيادة بنجاح');
                },
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('حفظ البيانات'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openChangeLogoDialog() async {
    final pathCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير شعار العيادة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final picked = await FilePicker.platform.pickFiles(
                      type: FileType.image,
                      allowMultiple: false,
                    );
                    final p = picked?.files.single.path;
                    if (p != null && p.isNotEmpty) {
                      pathCtrl.text = p;
                    }
                  } catch (_) {
                    _showMsg('تعذر فتح منتقي الصور', isError: true);
                  }
                },
                icon: const Icon(Icons.photo_library_rounded, size: 18),
                label: const Text('اختيار صورة الشعار من الجهاز'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pathCtrl,
              decoration: const InputDecoration(
                labelText: 'أو مسار صورة الشعار (PNG / JPG)',
                hintText: 'C:\\...\\logo.png',
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await widget.controller.updateSettings(
                    widget.controller.settings.copyWith(clearLogo: true),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showMsg('تمت استعادة الشعار الافتراضي');
                },
                icon: const Icon(Icons.restore_rounded, size: 18),
                label: const Text('استعادة الشعار الافتراضي'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final raw = pathCtrl.text.trim().replaceAll('"', '');
              if (raw.isEmpty) return;
              try {
                final file = File(raw);
                if (!await file.exists()) {
                  _showMsg('الملف غير موجود في المسار المحدد', isError: true);
                  return;
                }
                final bytes = await file.readAsBytes();
                final b64 = base64Encode(bytes);
                await widget.controller.updateSettings(
                  widget.controller.settings.copyWith(logoBase64: b64),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _showMsg('تم تغيير الشعار بنجاح');
              } catch (_) {
                _showMsg('تعذر قراءة ملف الصورة', isError: true);
              }
            },
            child: const Text('حفظ الشعار'),
          ),
        ],
      ),
    );
  }

  Future<void> _openSubscriptionSheet() async {
    final ctrl = widget.controller;
    final palette = AppPalette.of(context);
    SubscriptionPlanSpec? selectedPlan;
    String paymentMethod = 'VODAFONE_CASH';
    bool submitting = false;
    final docCtrl = TextEditingController(text: ctrl.settings.doctorNameAr);
    final clinicCtrl = TextEditingController(text: ctrl.settings.clinicNameAr);
    final senderCtrl = TextEditingController();
    final refCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('تجديد / ترقية الاشتراك', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                      ),
                      if (selectedPlan != null)
                        TextButton(
                          onPressed: () => setSheetState(() => selectedPlan = null),
                          child: const Text('الباقات'),
                        ),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (selectedPlan == null) ...[
                    ...AppConfig.plans.values.where((p) => !p.isTrial).map((plan) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => setSheetState(() => selectedPlan = plan),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: palette.bgElevated,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: palette.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(plan.nameAr, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                                        Text('${plan.durationDays} يوم', style: TextStyle(fontSize: 12, color: palette.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  Text('${plan.priceEgp} ج.م', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: palette.primaryEmerald)),
                                  const SizedBox(width: 6),
                                  Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: palette.textSecondary),
                                ],
                              ),
                            ),
                          ),
                        )),
                  ] else ...[
                    Text(
                      '${selectedPlan!.nameAr} — ${selectedPlan!.priceEgp} ج.م (${selectedPlan!.durationDays} يوم)',
                      style: TextStyle(fontWeight: FontWeight.w900, color: palette.primaryEmerald, fontSize: 14.5),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('فودافون كاش', style: TextStyle(fontWeight: FontWeight.w800))),
                            selected: paymentMethod == 'VODAFONE_CASH',
                            onSelected: (_) => setSheetState(() => paymentMethod = 'VODAFONE_CASH'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('إنستا باي', style: TextStyle(fontWeight: FontWeight.w800))),
                            selected: paymentMethod == 'INSTAPAY',
                            onSelected: (_) => setSheetState(() => paymentMethod = 'INSTAPAY'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.vipGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.vipGold.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('رقم التحويل المعتمد:', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                                const Text(AppConfig.officialTransferNumber, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.vipGold)),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(const ClipboardData(text: AppConfig.officialTransferNumber));
                              _showMsg('تم نسخ رقم التحويل');
                            },
                            icon: const Icon(Icons.copy_rounded, size: 15),
                            label: const Text('نسخ'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: docCtrl, decoration: const InputDecoration(labelText: 'اسم الطبيب *')),
                    const SizedBox(height: 8),
                    TextField(controller: clinicCtrl, decoration: const InputDecoration(labelText: 'اسم العيادة *')),
                    const SizedBox(height: 8),
                    TextField(controller: senderCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف المحول منه *')),
                    const SizedBox(height: 8),
                    TextField(controller: refCtrl, decoration: const InputDecoration(labelText: 'رقم العملية / المرجعي *')),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: submitting
                          ? null
                          : () async {
                              if (docCtrl.text.trim().isEmpty ||
                                  clinicCtrl.text.trim().isEmpty ||
                                  senderCtrl.text.trim().isEmpty ||
                                  refCtrl.text.trim().isEmpty) {
                                _showMsg('يرجى استكمال جميع الحقول الأربعة', isError: true);
                                return;
                              }
                              setSheetState(() => submitting = true);
                              try {
                                await http.post(
                                  Uri.parse('${AppConfig.cloudBaseUrl}/api/subscriptions'),
                                  headers: {'Content-Type': 'application/json'},
                                  body: jsonEncode({
                                    'machineId': ctrl.deviceId,
                                    'doctorName': docCtrl.text.trim(),
                                    'clinicName': clinicCtrl.text.trim(),
                                    'senderPhone': senderCtrl.text.trim(),
                                    'transactionRef': refCtrl.text.trim(),
                                    'paymentMethod': paymentMethod == 'INSTAPAY' ? 'instapay' : 'vodafone',
                                    'planId': selectedPlan!.id,
                                    'planName': selectedPlan!.nameAr,
                                    'amountEgp': selectedPlan!.priceEgp,
                                    'durationDays': selectedPlan!.durationDays,
                                  }),
                                ).timeout(const Duration(seconds: 10));
                                if (ctx.mounted) Navigator.pop(ctx);
                                _showMsg('تم إرسال طلب التفعيل بنجاح');
                              } catch (_) {
                                if (ctx.mounted) Navigator.pop(ctx);
                                _showMsg('تعذر الاتصال بالخادم حالياً', isError: true);
                              }
                            },
                      icon: const Icon(Icons.verified_rounded),
                      label: Text(submitting ? 'جاري الإرسال...' : 'تأكيد وإرسال التحويل'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _checkForUpdates() async {
    if (_isCheckingUpdate) return;
    setState(() => _isCheckingUpdate = true);
    final res = await InAppUpdaterService.instance.checkForUpdate(force: true);
    if (!mounted) return;
    setState(() => _isCheckingUpdate = false);
    if (res['ok'] == true && res['hasUpdate'] == true) {
      await InAppUpdaterService.instance.showUpdateDialog(context, res);
    } else if (res['ok'] == false) {
      _showMsg('تعذر الاتصال بخادم التحديثات حالياً، يرجى التحقق من الإنترنت.', isError: true);
    } else {
      _showMsg('أنت تستخدم أحدث إصدار حالياً (v${AppConfig.appVersion})');
    }
  }

  Widget _buildClinicLogoWidget({double size = 50}) {
    final b64 = widget.controller.settings.logoBase64;
    if (b64 != null && b64.isNotEmpty) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(base64Decode(b64), width: size, height: size, fit: BoxFit.cover),
        );
      } catch (_) {}
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset('assets/images/logo-penrx.jpg', width: size, height: size, fit: BoxFit.cover),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final ctrl = widget.controller;
    if (ctrl.isReceptionDevice) {
      final isDark = ctrl.themeMode == ThemeMode.dark;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.support_agent_rounded, color: palette.primaryEmerald, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('وضع جهاز الاستقبال والسكرتارية', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: palette.textPrimary)),
                        Text('الفرع المرتبط: ${ctrl.assignedBranchId == 'ALL' ? 'الرئيسي' : ctrl.assignedBranchId} • متزامن مع الطبيب', style: TextStyle(fontSize: 12, color: palette.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              secondary: Icon(isDark ? Icons.nightlight_round : Icons.wb_sunny_rounded, color: isDark ? AppColors.vipGold : AppColors.royalNavy),
              title: Text(isDark ? 'الوضع الليلي الفاخر' : 'الوضع النهاري الملكي', style: TextStyle(fontWeight: FontWeight.w800, color: palette.textPrimary)),
              subtitle: Text('تبديل مظهر شاشة الاستقبال', style: TextStyle(fontSize: 12, color: palette.textSecondary)),
              value: !isDark,
              onChanged: (_) => ctrl.toggleThemeMode(),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('تحديثات البرنامج (v${AppConfig.appVersion})', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: palette.textPrimary)),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _isCheckingUpdate ? null : _checkForUpdates,
                    icon: _isCheckingUpdate
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.system_update_alt_rounded, size: 18),
                    label: Text(_isCheckingUpdate ? 'جاري التحقق...' : 'التحقق من التحديثات'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // شريط التبويبين الفرعيين داخل إعدادات أخرى (الإعدادات العامة | النسخ الاحتياطي والكاش)
        Container(
          decoration: BoxDecoration(
            color: palette.bgSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.borderSubtle),
          ),
          child: Row(
            children: [
              _innerTabButton(palette, 0, 'الإعدادات العامة', Icons.tune_rounded),
              if (ctrl.isOwnerDoctor)
                _innerTabButton(palette, 1, 'النسخ الاحتياطي والكاش', Icons.cloud_upload_outlined),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_innerTab == 0 || !ctrl.isOwnerDoctor) _buildGeneralSettings(palette) else _buildBackupAndCache(palette),
      ],
    );
  }

  Widget _innerTabButton(AppPalette palette, int idx, String label, IconData icon) {
    final active = _innerTab == idx;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() => _innerTab = idx);
          if (idx == 1) _loadBackupData();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? palette.primaryEmerald : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: active ? palette.primaryEmerald : palette.textSecondary),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                  color: active ? palette.textPrimary : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGeneralSettings(AppPalette palette) {
    final ctrl = widget.controller;
    final s = ctrl.settings;
    final isDark = ctrl.themeMode == ThemeMode.dark;
    final expiryFormatted = ctrl.subscriptionExpiresAt.toIso8601String().substring(0, 10);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. كارد المظهر والوضع الليلي
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.palette_rounded, size: 19, color: palette.primaryEmerald),
                    const SizedBox(width: 8),
                    Text('المظهر والوضع الليلي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: palette.bgElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.indigoGlow : AppColors.vipGold).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isDark ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                          color: isDark ? AppColors.indigoGlow : AppColors.vipGold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isDark ? 'الوضع الليلي (مفعّل)' : 'الوضع النهاري (مفعّل)',
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: palette.textPrimary),
                            ),
                            Text(
                              isDark ? 'التبديل الفوري إلى الوضع النهاري' : 'التبديل الفوري إلى الوضع الليلي',
                              style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isDark,
                        onChanged: (_) => ctrl.toggleThemeMode(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 2. كارد بيانات وشعار العيادة
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.local_hospital_rounded, size: 19, color: palette.primaryEmerald),
                    const SizedBox(width: 8),
                    Text('بيانات وشعار العيادة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildClinicLogoWidget(size: 54),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.clinicNameAr.trim().isNotEmpty ? s.clinicNameAr : AppConfig.appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.textPrimary),
                          ),
                          Text(
                            s.clinicSubtitleAr.trim().isNotEmpty ? s.clinicSubtitleAr : 'منظومة إدارة العيادة والروشتات',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openEditClinicProfileSheet,
                    icon: const Icon(Icons.edit_rounded, size: 17),
                    label: const Text('تعديل اسم وبيانات العيادة'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _openChangeLogoDialog,
                    icon: const Icon(Icons.image_outlined, size: 17),
                    label: const Text('تغيير الشعار'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. كارد الأمان وحماية البيانات (بدون إظهار خيار تشفير النسخ الاحتياطية - يتم تلقائياً في الخلفية)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_user_outlined, size: 19, color: palette.primaryEmerald),
                    const SizedBox(width: 8),
                    Text('الأمان وحماية البيانات', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.primaryEmerald.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: palette.primaryEmerald.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.fingerprint_rounded, color: palette.primaryEmerald, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'تفعيل الدخول والقفل التلقائي بالبصمة',
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: palette.textPrimary),
                            ),
                            Text(
                              'تطلب البصمة عند الفتح وعند العودة من الخلفية',
                              style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: s.biometricLockEnabled,
                        onChanged: _isTogglingBiometric ? null : _toggleBiometric,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'مهلة القفل عند العودة من الخلفية:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: palette.textPrimary),
                      ),
                    ),
                    DropdownButton<int>(
                      value: [0, 30, 60, 120, 300].contains(s.biometricTimeoutSeconds) ? s.biometricTimeoutSeconds : 120,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('فوري')),
                        DropdownMenuItem(value: 30, child: Text('30 ثانية')),
                        DropdownMenuItem(value: 60, child: Text('دقيقة واحدة')),
                        DropdownMenuItem(value: 120, child: Text('دقيقتين')),
                        DropdownMenuItem(value: 300, child: Text('5 دقائق')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          ctrl.updateSettings(s.copyWith(biometricTimeoutSeconds: v));
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _openSetPinDialog,
                    icon: const Icon(Icons.pin_outlined, size: 18),
                    label: Text(s.clinicPin.trim().isEmpty ? 'تعيين رمز قفل احتياطي (PIN)' : 'تغيير رمز القفل السري (PIN)'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4. كارد الترخيص والتفعيل التجاري
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.bgSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.primaryEmerald, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: palette.primaryEmerald.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.verified_rounded, color: palette.primaryEmerald, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الترخيص والتفعيل التجاري', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                        Text(ctrl.subscriptionPlanName, style: TextStyle(fontSize: 11.5, color: palette.primaryEmerald, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isSyncingLicense
                        ? null
                        : () async {
                            setState(() => _isSyncingLicense = true);
                            await ctrl.refreshSubscriptionStatus();
                            if (mounted) {
                              setState(() => _isSyncingLicense = false);
                              _showMsg('تم تحديث حالة الاشتراك');
                            }
                          },
                    icon: _isSyncingLicense
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.bgElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.borderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('الرصيد المتبقي بالاشتراك:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textPrimary)),
                          const SizedBox(height: 2),
                          Text('صالح حتى: $expiryFormatted', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: palette.primaryEmerald,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text('${ctrl.daysRemaining}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                          const Text('أيام متبقية', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: palette.bgElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.borderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'معرف الجهاز: ${ctrl.deviceId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: palette.textPrimary),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: ctrl.deviceId));
                        _showMsg('تم نسخ معرف الجهاز');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _openSubscriptionSheet,
                icon: const Icon(Icons.star_rounded, color: AppColors.vipGold, size: 18),
                label: const Text('تجديد / ترقية الاشتراك'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 5. كارد التحقق من التحديثات وإصدار البرنامج
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    _buildClinicLogoWidget(size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(AppConfig.appName, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                          Text('منظومة العيادات والروشتات الذكية', style: TextStyle(fontSize: 11.5, color: palette.textSecondary)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: palette.primaryEmerald.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'الإصدار v${AppConfig.appVersion}',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: palette.primaryEmerald),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isCheckingUpdate ? null : _checkForUpdates,
                    icon: _isCheckingUpdate
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.system_update_alt_rounded, size: 18),
                    label: Text(_isCheckingUpdate ? 'جاري التحقق...' : 'التحقق من التحديثات'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBackupAndCache(AppPalette palette) {
    final ctrl = widget.controller;
    final archivedCount = ctrl.prescriptions.where((rx) => rx.isArchived).length;
    final eligibleCount = ctrl.countArchivablePrescriptions(_archiveMonths);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. 3 كروت إحصائيات عليا
        Row(
          children: [
            Expanded(child: _miniStatCard(palette, Icons.pie_chart_outline_rounded, 'حجم قاعدة البيانات', _dbSize, palette.accentCyan)),
            const SizedBox(width: 8),
            Expanded(child: _miniStatCard(palette, Icons.cloud_done_outlined, 'النسخ الاحتياطية', '${_localBackups.length} / 5', palette.primaryEmerald)),
            const SizedBox(width: 8),
            Expanded(child: _miniStatCard(palette, Icons.inventory_2_outlined, 'بالأرشيف', '$archivedCount روشتة', AppColors.vipGold)),
          ],
        ),
        const SizedBox(height: 12),

        // 2. أزرار الإجراءات السريعة (2x2)
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoadingBackups
                    ? null
                    : () async {
                        try {
                          await SyncAndBackupService.instance.createLocalEncryptedBackup(
                            settings: ctrl.settings,
                            branches: ctrl.branches,
                            prescriptions: ctrl.prescriptions,
                            customDrugs: ctrl.customDrugs,
                            clinicalProtocols: ctrl.clinicalProtocols,
                            staffProfiles: ctrl.staffProfiles,
                          );
                          await _loadBackupData();
                          _showMsg('تم إنشاء النسخة الاحتياطية المشفرة بنجاح');
                        } catch (e) {
                          _showMsg('تعذر إنشاء النسخة الاحتياطية: $e', isError: true);
                        }
                      },
                icon: const Icon(Icons.backup_outlined, size: 17),
                label: const Text('إنشاء نسخة احتياطية', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final res = await SyncAndBackupService.instance.cleanSmartCache();
                  _showMsg('تم تنظيف الكاش (${res["freedKb"]} KB)');
                },
                icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                label: const Text('تنظيف الكاش', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: palette.primaryEmerald),
                onPressed: () async {
                  try {
                    final file = await SyncAndBackupService.instance.createLocalEncryptedBackup(
                      settings: ctrl.settings,
                      branches: ctrl.branches,
                      prescriptions: ctrl.prescriptions,
                      customDrugs: ctrl.customDrugs,
                      clinicalProtocols: ctrl.clinicalProtocols,
                      staffProfiles: ctrl.staffProfiles,
                    );
                    await _loadBackupData();
                    await SyncAndBackupService.instance.shareBackupFile(file);
                  } catch (e) {
                    _showMsg('تعذر تصدير أو مشاركة النسخة الاحتياطية: $e', isError: true);
                  }
                },
                icon: const Icon(Icons.save_alt_rounded, size: 17),
                label: const Text('حفظ نسخة احتياطية', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openImportBackupDialog,
                icon: const Icon(Icons.upload_file_rounded, size: 17),
                label: const Text('استيراد نسخة', maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. الأرشفة الذكية للروشتات القديمة
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_fix_high_rounded, size: 19, color: palette.primaryEmerald),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('الأرشفة الذكية للروشتات القديمة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in [3, 6, 9, 12])
                      ChoiceChip(
                        label: Text(m == 12 ? 'أقدم من 12 شهر (سنة)' : 'أقدم من $m شهور'),
                        selected: _archiveMonths == m,
                        onSelected: (_) => setState(() => _archiveMonths = m),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: palette.primaryEmerald.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.primaryEmerald.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    eligibleCount == 0
                        ? 'لا توجد روشتات أقدم من $_archiveMonths شهور حالياً'
                        : 'يوجد $eligibleCount روشتة جاهزة للأرشفة (أقدم من $_archiveMonths شهور)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.primaryEmerald),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: eligibleCount == 0
                        ? null
                        : () async {
                            final archived = await ctrl.archiveOldPrescriptions(_archiveMonths);
                            _showMsg('تمت أرشفة $archived روشتة بنجاح');
                          },
                    icon: const Icon(Icons.archive_outlined, size: 18),
                    label: Text('أرشفة ($eligibleCount) روشتة الآن'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4. النسخ الاحتياطي السحابي المشفر
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.cloud_done_rounded, size: 20, color: palette.primaryEmerald),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('النسخ الاحتياطي السحابي المشفر', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                    ),
                    IconButton(onPressed: _loadBackupData, icon: const Icon(Icons.refresh_rounded, size: 20)),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: palette.primaryEmerald),
                    onPressed: _isUploadingCloud
                        ? null
                        : () async {
                            setState(() => _isUploadingCloud = true);
                            if (ctrl.deviceToken.isEmpty) {
                              await ctrl.refreshSubscriptionStatus();
                            }
                            final ok = await SyncAndBackupService.instance.syncCloudBackup(
                              settings: ctrl.settings,
                              branches: ctrl.branches,
                              prescriptions: ctrl.prescriptions,
                              customDrugs: ctrl.customDrugs,
                              clinicalProtocols: ctrl.clinicalProtocols,
                              staffProfiles: ctrl.staffProfiles,
                              deviceToken: ctrl.deviceToken,
                            );
                            if (mounted) {
                              setState(() => _isUploadingCloud = false);
                              _showMsg(ok ? 'تم رفع النسخة السحابية المشفرة بنجاح' : 'تعذر الاتصال بالسحابة حالياً', isError: !ok);
                              if (ok) await _loadBackupData();
                            }
                          },
                    icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                    label: Text(_isUploadingCloud ? 'جاري الرفع...' : 'رفع نسخة سحابية مشفرة الآن'),
                  ),
                ),
                if (_cloudBackups.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ..._cloudBackups.map((item) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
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
                                  Text((item['fileName'] ?? 'Cloud Backup').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                                  Text('${item['fileSizeKb'] ?? 0} KB', style: TextStyle(fontSize: 11, color: palette.textSecondary)),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                final rawB64 = (item['payloadBase64'] ?? '').toString();
                                if (rawB64.isEmpty) {
                                  _showMsg('بيانات النسخة السحابية غير مكتملة', isError: true);
                                  return;
                                }
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('تأكيد استعادة النسخة السحابية', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                                    content: const Text('سيتم حفظ نسخة أمان تلقائية للبيانات الحالية أولاً ثم استعادة النسخة السحابية. هل تريد المتابعة؟'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                                      ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('استعادة')),
                                    ],
                                  ),
                                );
                                if (confirm != true) return;
                                try {
                                  await SyncAndBackupService.instance.createLocalEncryptedBackup(
                                    settings: ctrl.settings,
                                    branches: ctrl.branches,
                                    prescriptions: ctrl.prescriptions,
                                    customDrugs: ctrl.customDrugs,
                                    clinicalProtocols: ctrl.clinicalProtocols,
                                    staffProfiles: ctrl.staffProfiles,
                                    isAuto: true,
                                  );
                                  final decoded = utf8.decode(base64Decode(rawB64));
                                  final map = await SyncAndBackupService.instance.decryptBackupContentAsync(decoded);
                                  await ctrl.restoreFromBackupPayload(map);
                                  await _loadBackupData();
                                  _showMsg('تمت استعادة النسخة السحابية بنجاح');
                                } catch (_) {
                                  _showMsg('تعذر فك تشفير أو استعادة النسخة السحابية', isError: true);
                                }
                              },
                              child: const Text('استعادة'),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.dangerRose, size: 19),
                              onPressed: () async {
                                final id = (item['id'] ?? '').toString();
                                if (id.isNotEmpty) {
                                  await SyncAndBackupService.instance.deleteCloudBackup(id);
                                  await _loadBackupData();
                                }
                              },
                            ),
                          ],
                        ),
                      )),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 5. سجل النسخ الاحتياطية على الموبايل والكمبيوتر
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.folder_copy_outlined, size: 19, color: palette.primaryEmerald),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('سجل النسخ الاحتياطية على الجهاز', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: palette.textPrimary)),
                    ),
                    IconButton(onPressed: _loadBackupData, icon: const Icon(Icons.refresh_rounded, size: 20)),
                  ],
                ),
                const SizedBox(height: 8),
                if (_localBackups.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: Text('لا توجد نسخ محلية محفوظة بعد', style: TextStyle(color: palette.textSecondary, fontSize: 12.5))),
                  )
                else
                  ..._localBackups.map((file) {
                    final name = file.path.split(Platform.pathSeparator).last;
                    final stat = file.statSync();
                    final kb = (stat.size / 1024).toStringAsFixed(1);
                    final dateStr = intl.DateFormat('yyyy-MM-dd HH:mm').format(stat.modified);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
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
                                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                                Text('$kb KB • $dateStr', style: TextStyle(fontSize: 11, color: palette.textSecondary)),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                            onPressed: () => _confirmAndRestoreLocal(file),
                            child: const Text('استعادة', style: TextStyle(fontSize: 12)),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.dangerRose, size: 19),
                            onPressed: () async {
                              await file.delete();
                              await _loadBackupData();
                            },
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 6. إعادة ضبط المصنع
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.dangerRose.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.dangerRose.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: AppColors.dangerRose, size: 20),
                  SizedBox(width: 8),
                  Text('إعادة ضبط المصنع', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.dangerRose)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'تصفير وتفريغ جميع بيانات البرنامج (الروشتات، المرضى، الطابور، الأدوية المضافة)، مع الإبقاء على النسخ الاحتياطية المحفوظة.',
                style: TextStyle(fontSize: 12, color: palette.textSecondary),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRose),
                  onPressed: _confirmFactoryReset,
                  icon: const Icon(Icons.delete_forever_rounded, size: 18),
                  label: const Text('إعادة ضبط المصنع وتصفير البيانات'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniStatCard(AppPalette palette, IconData icon, String title, String value, Color col) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: palette.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Column(
        children: [
          Icon(icon, color: col, size: 20),
          const SizedBox(height: 6),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, color: palette.textSecondary)),
          const SizedBox(height: 2),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: col)),
        ],
      ),
    );
  }

  Future<void> _confirmAndRestoreLocal(File file) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد استعادة النسخة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        content: const Text('سيتم استبدال البيانات الحالية بالبيانات المحفوظة في هذه النسخة. هل تريد المتابعة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('استعادة')),
        ],
      ),
    );
    if (ok == true) {
      try {
        final ctrl = widget.controller;
        await SyncAndBackupService.instance.createLocalEncryptedBackup(
          settings: ctrl.settings,
          branches: ctrl.branches,
          prescriptions: ctrl.prescriptions,
          customDrugs: ctrl.customDrugs,
          clinicalProtocols: ctrl.clinicalProtocols,
          staffProfiles: ctrl.staffProfiles,
          isAuto: true,
        );
        final payload = await SyncAndBackupService.instance.readAndDecryptBackupFile(file.path);
        await ctrl.restoreFromBackupPayload(payload);
        await _loadBackupData();
        _showMsg('تمت استعادة البيانات بنجاح');
      } catch (_) {
        _showMsg('تعذر قراءة أو فك تشفير النسخة', isError: true);
      }
    }
  }

  Future<void> _openImportBackupDialog() async {
    final pathCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استيراد نسخة من الجهاز', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final picked = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: const ['penrx', 'json'],
                      allowMultiple: false,
                    );
                    final p = picked?.files.single.path;
                    if (p != null && p.isNotEmpty) {
                      pathCtrl.text = p;
                    }
                  } catch (_) {
                    _showMsg('تعذر فتح منتقي الملفات', isError: true);
                  }
                },
                icon: const Icon(Icons.folder_open_rounded, size: 18),
                label: const Text('اختيار ملف النسخة (.penrx) من الجهاز'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pathCtrl,
              decoration: const InputDecoration(
                labelText: 'مسار ملف النسخة (.penrx)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'كلمة مرور النسخة (اختياري للنسخ المحمية بكلمة مرور)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final raw = pathCtrl.text.trim().replaceAll('"', '');
              if (raw.isEmpty) return;
              try {
                final ctrl = widget.controller;
                await SyncAndBackupService.instance.createLocalEncryptedBackup(
                  settings: ctrl.settings,
                  branches: ctrl.branches,
                  prescriptions: ctrl.prescriptions,
                  customDrugs: ctrl.customDrugs,
                  clinicalProtocols: ctrl.clinicalProtocols,
                  staffProfiles: ctrl.staffProfiles,
                  isAuto: true,
                );
                final payload = await SyncAndBackupService.instance.readAndDecryptBackupFile(
                  raw,
                  customPassphrase: passCtrl.text.trim(),
                );
                await ctrl.restoreFromBackupPayload(payload);
                await _loadBackupData();
                if (ctx.mounted) Navigator.pop(ctx);
                _showMsg('تم استيراد واستعادة النسخة بنجاح');
              } catch (_) {
                _showMsg('تعذر استيراد الملف، تأكد من المسار أو كلمة المرور', isError: true);
              }
            },
            child: const Text('استيراد واستعادة'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmFactoryReset() async {
    final step1 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة ضبط المصنع', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.dangerRose)),
        content: const Text('سيتم تصفير جميع الروشتات والمرضى والطابور. النسخ الاحتياطية المحفوظة ستبقى بأمان. هل تريد المتابعة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (step1 != true || !mounted) return;
    await widget.controller.factoryResetData();
    await _loadBackupData();
    _showMsg('تمت إعادة ضبط المصنع وتصفير البيانات بنجاح');
  }
}
