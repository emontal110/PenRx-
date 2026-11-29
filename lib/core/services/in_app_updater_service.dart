import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../config/app_config.dart';
import '../theme/app_theme.dart';

/// خدمة التحديث التلقائي الداخلي الموحدة لـ PenRX+ (Android APK & Windows EXE)
/// تمنع ازدواجية طلبات التحقق وتنفّذ التنزيل والتثبيت مباشرة داخل التطبيق بدون متصفح خارجي.
class InAppUpdaterService {
  InAppUpdaterService._();
  static final InAppUpdaterService instance = InAppUpdaterService._();

  static const MethodChannel _androidUpdaterChannel =
      MethodChannel('com.penrxplus.app/updater');

  Future<Map<String, dynamic>>? _inFlightCheck;
  Map<String, dynamic>? _lastCheckResult;
  DateTime? _lastCheckAt;
  bool _isDialogOpen = false;
  bool _startupCheckCompleted = false;

  /// مقارنة Semver آمنة (تُرجع true إذا كان latest أحدث من current)
  bool isNewerVersion(String current, String latest) {
    try {
      final c = current
          .replaceFirst(RegExp(r'^v'), '')
          .split('+')
          .first
          .split('.')
          .map((e) => int.tryParse(e.trim()) ?? 0)
          .toList();
      final l = latest
          .replaceFirst(RegExp(r'^v'), '')
          .split('+')
          .first
          .split('.')
          .map((e) => int.tryParse(e.trim()) ?? 0)
          .toList();
      final maxLen = c.length > l.length ? c.length : l.length;
      for (int i = 0; i < (maxLen < 3 ? 3 : maxLen); i++) {
        final cv = i < c.length ? c[i] : 0;
        final lv = i < l.length ? l[i] : 0;
        if (lv > cv) return true;
        if (lv < cv) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// فحص التحديثات عبر نقطة النهاية الموحدة مع منع التكرار والازدواجية
  Future<Map<String, dynamic>> checkForUpdate({bool force = false}) async {
    if (!force &&
        _lastCheckResult != null &&
        _lastCheckAt != null &&
        DateTime.now().difference(_lastCheckAt!).inSeconds < 30) {
      return _lastCheckResult!;
    }
    if (_inFlightCheck != null) {
      return _inFlightCheck!;
    }
    _inFlightCheck = _performCheck();
    try {
      final res = await _inFlightCheck!;
      _lastCheckResult = res;
      _lastCheckAt = DateTime.now();
      return res;
    } finally {
      _inFlightCheck = null;
    }
  }

  Future<Map<String, dynamic>> _performCheck() async {
    try {
      final platform = kIsWeb
          ? 'web'
          : Platform.isAndroid
              ? 'android'
              : Platform.isWindows
                  ? 'windows'
                  : Platform.operatingSystem;

      final uri = Uri.parse('${AppConfig.cloudBaseUrl}/api/version/check')
          .replace(queryParameters: {
        'currentVersion': AppConfig.appVersion,
        'platform': platform,
      });

      final res = await http.get(
        uri,
        headers: const {'Cache-Control': 'no-cache'},
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final latest = (data['latestVersion'] ?? AppConfig.appVersion).toString().trim();
        final platformUrl = (!kIsWeb && Platform.isAndroid)
            ? (data['androidDownloadUrl'] ?? data['downloadUrl'] ?? '').toString()
            : (data['desktopDownloadUrl'] ?? data['downloadUrl'] ?? '').toString();

        final serverHasUpdate = data['hasUpdate'] == true;
        final verifiedNewer = isNewerVersion(AppConfig.appVersion, latest);
        final isDirectInstaller = platformUrl.isNotEmpty &&
            (platformUrl.contains('download=') ||
                platformUrl.toLowerCase().endsWith('.apk') ||
                platformUrl.toLowerCase().endsWith('.exe'));

        return {
          'ok': true,
          'hasUpdate': serverHasUpdate && verifiedNewer && isDirectInstaller,
          'latestVersion': latest,
          'currentVersion': AppConfig.appVersion,
          'downloadUrl': platformUrl,
          'fileName': (data['fileName'] ??
                  (Platform.isAndroid
                      ? 'PenRX-Plus-v$latest.apk'
                      : 'PenRX-Plus-Setup-v$latest.exe'))
              .toString(),
          'fileSize': data['fileSize'] is num ? (data['fileSize'] as num).toInt() : 0,
          'releaseNotes': (data['releaseNotes'] ??
                  'تحديث جديد يتضمن تحسينات في الأداء والاستقرار وقاعدة بيانات الأدوية.')
              .toString(),
          'deltaSupported': true,
        };
      }
    } catch (_) {}
    return {
      'ok': false,
      'hasUpdate': false,
      'currentVersion': AppConfig.appVersion,
      'latestVersion': AppConfig.appVersion,
      'downloadUrl': '',
    };
  }

  /// تشغيل فحص بدء التشغيل مرة واحدة فقط طوال الجلسة
  Future<void> checkOnStartupOnce(BuildContext context) async {
    if (_startupCheckCompleted || kIsWeb) return;
    _startupCheckCompleted = true;
    await Future.delayed(const Duration(seconds: 2));
    if (!context.mounted) return;
    final res = await checkForUpdate();
    if (!context.mounted) return;
    if (res['ok'] == true && res['hasUpdate'] == true) {
      await showUpdateDialog(context, res);
    }
  }

  /// تنزيل حزمة التحديث مباشرة داخل التطبيق مع متابعة النسبة المئوية لحظياً
  Future<File> downloadUpdateInApp({
    required String url,
    required String fileName,
    required void Function(double progress, int receivedBytes, int totalBytes) onProgress,
    required bool Function() isCancelled,
  }) async {
    final baseDir = (!kIsWeb && Platform.isAndroid)
        ? (await getExternalStorageDirectory() ?? await getTemporaryDirectory())
        : await getTemporaryDirectory();
    final updatesDir = Directory('${baseDir.path}${Platform.pathSeparator}updates');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }

    // تنظيف أي ملفات تحديث سابقة لمنع التكرار واستهلاك المساحة
    try {
      await for (final entity in updatesDir.list()) {
        if (entity is File) {
          await entity.delete();
        }
      }
    } catch (_) {}

    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._+-]'), '_');
    final targetFile = File('${updatesDir.path}${Platform.pathSeparator}$safeName');

    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['User-Agent'] = 'PenRX-Plus-InApp-Updater/${AppConfig.appVersion}';
      request.followRedirects = true;
      request.maxRedirects = 8;

      final response = await client.send(request).timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('تعذر تنزيل التحديث من الخادم (HTTP ${response.statusCode})');
      }

      final totalBytes = response.contentLength ?? 0;
      int receivedBytes = 0;
      sink = targetFile.openWrite();

      await for (final chunk in response.stream) {
        if (isCancelled()) {
          await sink.close();
          if (await targetFile.exists()) await targetFile.delete();
          throw Exception('CANCELLED');
        }
        sink.add(chunk);
        receivedBytes += chunk.length;
        final progress = totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
        onProgress(progress, receivedBytes, totalBytes);
      }

      await sink.flush();
      await sink.close();
      sink = null;

      final finalSize = await targetFile.length();
      if (finalSize < 500 * 1024) {
        await targetFile.delete();
        throw Exception('ملف التحديث الذي تم تنزيله غير مكتمل أو تالف.');
      }

      return targetFile;
    } finally {
      try {
        await sink?.close();
      } catch (_) {}
      client.close();
    }
  }

  /// تشغيل المثبّت مباشرة داخل النظام (تثبيت APK على أندرويد أو تحديث صامت تلقائي على ويندوز)
  Future<void> installDownloadedUpdate(File file) async {
    if (kIsWeb) return;

    if (Platform.isWindows) {
      await Process.start(
        file.path,
        const [
          '/SILENT',
          '/SUPPRESSMSGBOXES',
          '/CLOSEAPPLICATIONS',
          '/RESTARTAPPLICATIONS',
        ],
        mode: ProcessStartMode.detached,
      );
      // إغلاق النسخة الحالية للسماح للمثبت باستبدال الملفات وإعادة تشغيل البرنامج تلقائياً
      await Future.delayed(const Duration(milliseconds: 450));
      exit(0);
    }

    if (Platform.isAndroid) {
      final res = await _androidUpdaterChannel.invokeMethod<dynamic>(
        'installApk',
        {'path': file.path},
      );
      if (res == 'PERMISSION_REQUIRED') {
        throw Exception(
          'يرجى تفعيل خيار "السماح من هذا المصدر" للتطبيق من الإعدادات التي فُتحت الآن، ثم اضغط تثبيت مجدداً.',
        );
      }
    }
  }

  /// عرض نافذة التحديث الداخلي الموحدة (تمنع فتح أكثر من نافذة في نفس الوقت)
  Future<void> showUpdateDialog(
    BuildContext context,
    Map<String, dynamic> updateInfo,
  ) async {
    if (_isDialogOpen || !context.mounted) return;
    _isDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _InAppUpdateDialog(updateInfo: updateInfo),
      );
    } finally {
      _isDialogOpen = false;
    }
  }
}

class _InAppUpdateDialog extends StatefulWidget {
  final Map<String, dynamic> updateInfo;
  const _InAppUpdateDialog({required this.updateInfo});

  @override
  State<_InAppUpdateDialog> createState() => _InAppUpdateDialogState();
}

class _InAppUpdateDialogState extends State<_InAppUpdateDialog> {
  String _stage = 'prompt'; // prompt | downloading | installing | ready_retry | error
  double _progress = 0.0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _errorMsg;
  bool _cancelled = false;
  File? _downloadedFile;

  String _formatMb(int bytes) {
    if (bytes <= 0) return '0.0';
    return (bytes / (1024 * 1024)).toStringAsFixed(1);
  }

  Future<void> _startInAppUpdate() async {
    final url = (widget.updateInfo['downloadUrl'] ?? '').toString();
    final fileName = (widget.updateInfo['fileName'] ?? 'PenRX-Update').toString();
    if (url.isEmpty) {
      setState(() {
        _stage = 'error';
        _errorMsg = 'رابط حزمة التحديث غير متاح حالياً.';
      });
      return;
    }

    setState(() {
      _stage = 'downloading';
      _progress = 0.0;
      _receivedBytes = 0;
      _totalBytes = (widget.updateInfo['fileSize'] is int)
          ? widget.updateInfo['fileSize'] as int
          : 0;
      _errorMsg = null;
      _cancelled = false;
    });

    try {
      final file = await InAppUpdaterService.instance.downloadUpdateInApp(
        url: url,
        fileName: fileName,
        isCancelled: () => _cancelled,
        onProgress: (p, rec, tot) {
          if (!mounted) return;
          setState(() {
            _progress = p;
            _receivedBytes = rec;
            if (tot > 0) _totalBytes = tot;
          });
        },
      );
      if (!mounted) return;
      _downloadedFile = file;
      await _triggerInstall();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg == 'CANCELLED') {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _stage = 'error';
        _errorMsg = msg;
      });
    }
  }

  Future<void> _triggerInstall() async {
    final file = _downloadedFile;
    if (file == null) return;
    setState(() {
      _stage = 'installing';
      _errorMsg = null;
    });
    try {
      await InAppUpdaterService.instance.installDownloadedUpdate(file);
      if (mounted && Platform.isAndroid) {
        setState(() => _stage = 'ready_retry');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = 'ready_retry';
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final latest = (widget.updateInfo['latestVersion'] ?? '').toString();
    final notes = (widget.updateInfo['releaseNotes'] ?? '').toString();
    final pct = (_progress * 100).clamp(0, 100).toStringAsFixed(0);

    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: palette.primaryEmerald.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.system_update_rounded, color: palette.primaryEmerald, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تحديث جديد متاح (v$latest)',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  'تحديث مباشر داخل التطبيق بدون متصفح خارجي',
                  style: TextStyle(fontSize: 11, color: palette.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_stage == 'prompt') ...[
            Text(
              notes.isNotEmpty
                  ? notes
                  : 'يتوفر إصدار أحدث من PenRX+ بتحسينات وإصلاحات جديدة. سيتم تنزيل التحديث وتثبيته مباشرة داخل البرنامج.',
              style: TextStyle(fontSize: 13, color: palette.textSecondary, height: 1.5),
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
            ),
          ] else if (_stage == 'downloading') ...[
            Text(
              'جاري تنزيل التحديث داخل التطبيق... $pct%',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: _totalBytes > 0 ? _progress : null,
                minHeight: 10,
                backgroundColor: palette.bgElevated,
                valueColor: AlwaysStoppedAnimation<Color>(
                  palette.isDark ? palette.primaryEmerald : AppColors.royalGold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _totalBytes > 0
                  ? '${_formatMb(_receivedBytes)} MB / ${_formatMb(_totalBytes)} MB'
                  : '${_formatMb(_receivedBytes)} MB تم تنزيلها...',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: palette.textSecondary, fontWeight: FontWeight.w700),
            ),
          ] else if (_stage == 'installing') ...[
            const SizedBox(height: 6),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 14),
            Text(
              Platform.isWindows
                  ? 'اكتمل التنزيل! جاري تثبيت التحديث وإعادة تشغيل PenRX+ تلقائياً...'
                  : 'اكتمل التنزيل! جاري فتح شاشة التثبيت المباشر...',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: palette.textPrimary),
            ),
          ] else if (_stage == 'ready_retry') ...[
            Text(
              _errorMsg ?? 'التحديث جاهز للتثبيت الآن.',
              style: TextStyle(fontSize: 13, color: palette.textPrimary, height: 1.5),
            ),
          ] else if (_stage == 'error') ...[
            Text(
              _errorMsg ?? 'حدث خطأ أثناء تنزيل التحديث.',
              style: const TextStyle(fontSize: 13, color: AppColors.dangerRose, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
      actions: [
        if (_stage == 'prompt') ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('لاحقاً'),
          ),
          ElevatedButton.icon(
            onPressed: _startInAppUpdate,
            icon: const Icon(Icons.download_for_offline_rounded, size: 18),
            label: const Text('تحديث الآن'),
          ),
        ] else if (_stage == 'downloading') ...[
          TextButton(
            onPressed: () => _cancelled = true,
            child: const Text('إلغاء التنزيل', style: TextStyle(color: AppColors.dangerRose)),
          ),
        ] else if (_stage == 'ready_retry') ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إغلاق'),
          ),
          ElevatedButton.icon(
            onPressed: _triggerInstall,
            icon: const Icon(Icons.install_mobile_rounded, size: 18),
            label: const Text('تثبيت الآن'),
          ),
        ] else if (_stage == 'error') ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إغلاق'),
          ),
          ElevatedButton.icon(
            onPressed: _startInAppUpdate,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ],
    );
  }
}
