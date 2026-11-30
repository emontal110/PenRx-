import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../theme/app_theme.dart';

/// خدمة التحديث التلقائي الداخلي الموحدة لـ PenRX+ (Android APK & Windows EXE)
/// تمنع ازدواجية طلبات التحقق وتنفّذ التنزيل والتثبيت مباشرة داخل التطبيق بدون متصفح خارجي.
class InAppUpdaterService {
  InAppUpdaterService._();
  static final InAppUpdaterService instance = InAppUpdaterService._();

  static const MethodChannel _androidUpdaterChannel =
      MethodChannel('com.penrxplus.app/updater');
  static const Duration _autoCheckCooldown = Duration(minutes: 15);
  static const Duration _minCheckCooldown = Duration(seconds: 30);
  static const String _kLastCheckAtKey = 'penrx_updater_last_check_at';
  static const String _kLastCheckResultKey = 'penrx_updater_last_result';

  Future<Map<String, dynamic>>? _inFlightCheck;
  Map<String, dynamic>? _lastCheckResult;
  DateTime? _lastCheckAt;
  bool _isDialogOpen = false;
  bool _startupCheckCompleted = false;
  String? _dismissedVersionInSession;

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

  Future<Map<String, dynamic>?> _readPersistedCache(Duration maxAge) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tsMs = prefs.getInt(_kLastCheckAtKey);
      final raw = prefs.getString(_kLastCheckResultKey);
      if (tsMs == null || raw == null || raw.isEmpty) return null;
      final checkedAt = DateTime.fromMillisecondsSinceEpoch(tsMs);
      if (DateTime.now().difference(checkedAt) >= maxAge) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      // إبطال الكاش تلقائياً إذا تغيّر إصدار التطبيق المثبت أو فشل الفحص السابق
      if (map['ok'] != true) return null;
      if ((map['currentVersion'] ?? '').toString() != AppConfig.appVersion) {
        return null;
      }
      final latest = (map['latestVersion'] ?? '').toString();
      map['hasUpdate'] = map['hasUpdate'] == true && isNewerVersion(AppConfig.appVersion, latest);
      _lastCheckResult = map;
      _lastCheckAt = checkedAt;
      return map;
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistCache(Map<String, dynamic> res) async {
    if (res['ok'] != true) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastCheckAtKey, DateTime.now().millisecondsSinceEpoch);
      await prefs.setString(_kLastCheckResultKey, jsonEncode(res));
    } catch (_) {}
  }

  /// فحص التحديثات عبر نقطة النهاية الموحدة مع منع التكرار والازدواجية وتخزين فترة التهدئة
  Future<Map<String, dynamic>> checkForUpdate({
    bool force = false,
    bool autoBackground = false,
  }) async {
    if (_inFlightCheck != null) {
      return _inFlightCheck!;
    }
    final cooldown = autoBackground ? _autoCheckCooldown : _minCheckCooldown;
    if (!force &&
        _lastCheckResult != null &&
        _lastCheckResult!['ok'] == true &&
        (_lastCheckResult!['currentVersion'] ?? '') == AppConfig.appVersion &&
        _lastCheckAt != null &&
        DateTime.now().difference(_lastCheckAt!) < cooldown) {
      return _lastCheckResult!;
    }
    if (!force) {
      final cached = await _readPersistedCache(cooldown);
      if (cached != null) {
        return cached;
      }
    }
    _inFlightCheck = _performCheck();
    try {
      final res = await _inFlightCheck!;
      if (res['ok'] == true) {
        _lastCheckResult = res;
        _lastCheckAt = DateTime.now();
        await _persistCache(res);
      }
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

  /// تشغيل فحص بدء التشغيل فوراً عند فتح التطبيق (مرة واحدة عند الإطلاق)
  Future<void> checkOnStartupOnce(BuildContext context) async {
    if (_startupCheckCompleted || kIsWeb) return;
    _startupCheckCompleted = true;
    final checkFuture = checkForUpdate(force: true);
    await WidgetsBinding.instance.endOfFrame;
    final res = await checkFuture;
    if (!context.mounted) return;
    final latest = (res['latestVersion'] ?? '').toString();
    if (res['ok'] == true &&
        res['hasUpdate'] == true &&
        _dismissedVersionInSession != latest) {
      await showUpdateDialog(context, res);
    }
  }

  /// فحص هادئ عند العودة للتطبيق فقط إذا انتهت فترة التهدئة (15 دقيقة)
  Future<void> checkOnResumeIfDue(BuildContext context) async {
    if (kIsWeb || _isDialogOpen) return;
    final res = await checkForUpdate(autoBackground: true);
    if (!context.mounted) return;
    final latest = (res['latestVersion'] ?? '').toString();
    if (res['ok'] == true &&
        res['hasUpdate'] == true &&
        _dismissedVersionInSession != latest) {
      await showUpdateDialog(context, res);
    }
  }

  void dismissForCurrentSession(String version) {
    _dismissedVersionInSession = version;
  }

  int _parseTotalFromContentRange(String? header) {
    if (header == null || header.isEmpty) return 0;
    final match = RegExp(r'/(\d+)\s*$').firstMatch(header);
    if (match == null) return 0;
    return int.tryParse(match.group(1)!) ?? 0;
  }

  /// تنزيل حزمة التحديث مباشرة مع استكمال تلقائي (HTTP Range) عند تبديل الشبكات أو انقطاعها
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

    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._+-]'), '_');
    final targetFile = File('${updatesDir.path}${Platform.pathSeparator}$safeName');
    final partFile = File('${targetFile.path}.part');

    // تنظيف أي ملفات تحديث قديمة لنسخ أخرى مع الإبقاء على ملف .part الحالي للاستكمال
    try {
      await for (final entity in updatesDir.list()) {
        if (entity is File && entity.path != partFile.path) {
          await entity.delete();
        }
      }
    } catch (_) {}

    const maxRetries = 15;
    int knownTotalBytes = 0;

    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      if (isCancelled()) {
        if (await partFile.exists()) await partFile.delete();
        throw Exception('CANCELLED');
      }

      final existingBytes = await partFile.exists() ? await partFile.length() : 0;
      final client = http.Client();
      IOSink? sink;

      try {
        final request = http.Request('GET', Uri.parse(url));
        request.headers['User-Agent'] = 'PenRX-Plus-InApp-Updater/${AppConfig.appVersion}';
        request.headers['Connection'] = 'keep-alive';
        if (existingBytes > 0) {
          request.headers['Range'] = 'bytes=$existingBytes-';
        }
        request.followRedirects = true;
        request.maxRedirects = 8;

        final response = await client.send(request).timeout(const Duration(seconds: 25));

        // إذا أبلغ الخادم أن النطاق مكتمل بالفعل
        if (response.statusCode == 416 && existingBytes >= 500 * 1024) {
          break;
        }
        if (response.statusCode != 200 && response.statusCode != 206) {
          throw HttpException('HTTP ${response.statusCode}');
        }

        final isResume = response.statusCode == 206 && existingBytes > 0;
        int receivedBytes = isResume ? existingBytes : 0;

        if (isResume) {
          final parsedRangeTotal = _parseTotalFromContentRange(response.headers['content-range']);
          if (parsedRangeTotal > 0) {
            knownTotalBytes = parsedRangeTotal;
          } else if ((response.contentLength ?? 0) > 0) {
            knownTotalBytes = existingBytes + response.contentLength!;
          }
        } else {
          if ((response.contentLength ?? 0) > 0) {
            knownTotalBytes = response.contentLength!;
          }
        }

        final activeSink = partFile.openWrite(mode: isResume ? FileMode.append : FileMode.write);
        sink = activeSink;
        if (receivedBytes > 0 && knownTotalBytes > 0) {
          onProgress((receivedBytes / knownTotalBytes).clamp(0.0, 1.0), receivedBytes, knownTotalBytes);
        }

        await for (final chunk in response.stream.timeout(const Duration(seconds: 25))) {
          if (isCancelled()) {
            await activeSink.close();
            sink = null;
            if (await partFile.exists()) await partFile.delete();
            throw Exception('CANCELLED');
          }
          activeSink.add(chunk);
          receivedBytes += chunk.length;
          final progress = knownTotalBytes > 0
              ? (receivedBytes / knownTotalBytes).clamp(0.0, 1.0)
              : 0.0;
          onProgress(progress, receivedBytes, knownTotalBytes);
        }

        await activeSink.flush();
        await activeSink.close();
        sink = null;
        break; // اكتمل التنزيل بنجاح
      } on HttpException catch (e) {
        if (attempt >= maxRetries) {
          throw Exception('تعذر تنزيل التحديث من الخادم (${e.message})');
        }
      } catch (e) {
        final msg = e.toString();
        if (msg.contains('CANCELLED')) rethrow;
        if (attempt >= maxRetries) {
          throw Exception('انقطع الاتصال بالإنترنت ولم يتمكن التطبيق من استكمال التنزيل. يرجى المحاولة مجدداً.');
        }
      } finally {
        try {
          await sink?.flush();
          await sink?.close();
        } catch (_) {}
        client.close();
      }

      // انتظار قصير لإتاحة استقرار الشبكة الجديدة (Wi-Fi <-> Data) قبل الاستكمال التلقائي
      final waitMs = ((attempt + 2) * 1000).clamp(2000, 5000);
      for (int elapsed = 0; elapsed < waitMs; elapsed += 250) {
        if (isCancelled()) {
          if (await partFile.exists()) await partFile.delete();
          throw Exception('CANCELLED');
        }
        await Future.delayed(const Duration(milliseconds: 250));
      }
    }

    if (!await partFile.exists()) {
      throw Exception('تعذر العثور على ملف التحديث بعد التنزيل.');
    }
    final finalSize = await partFile.length();
    if (finalSize < 500 * 1024) {
      await partFile.delete();
      throw Exception('ملف التحديث الذي تم تنزيله غير مكتمل أو تالف.');
    }

    if (await targetFile.exists()) {
      await targetFile.delete();
    }
    return partFile.rename(targetFile.path);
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
            onPressed: () {
              final v = (widget.updateInfo['latestVersion'] ?? '').toString();
              if (v.isNotEmpty) {
                InAppUpdaterService.instance.dismissForCurrentSession(v);
              }
              Navigator.of(context).pop();
            },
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
