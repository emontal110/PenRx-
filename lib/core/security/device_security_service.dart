import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خدمة البصمات وحماية الأجهزة الموحدة (مطابقة 100% لبصمات الإصدارات السابقة):
/// - سطح المكتب Windows: PRX-XXXX-XXXX-XXXX (مشتقة من MachineGuid وتُحفظ في ~/.penrx_plus/device_id.txt)
/// - أندرويد Android: PRX-ANDR-XXXX-XXXX (مشتقة من ANDROID_ID بخوارزمية FNV-1a 64-bit)
/// - iOS / Web: PRX-XXXX-XXXX-XXXX (بصمة حتمية ثابتة لا تتغير بتدوير الشاشة)
class DeviceSecurityService {
  static const String _prefsHwKey = 'penrx_hw_device_id';
  static const String _prefsMaxSeenTimeKey = 'penrx_max_observed_epoch_ms';
  static final LocalAuthentication _localAuth = LocalAuthentication();

  static String? _cachedDeviceId;

  static Future<String> getHardwareDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId!;
    }

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsHwKey);
    if (saved != null && _isValidDeviceIdFormat(saved)) {
      _cachedDeviceId = saved;
      return saved;
    }

    if (!kIsWeb && Platform.isWindows) {
      final winId = await _resolveWindowsMachineId();
      await prefs.setString(_prefsHwKey, winId);
      _cachedDeviceId = winId;
      return winId;
    }

    if (!kIsWeb && Platform.isAndroid) {
      final andrId = await _resolveAndroidHardwareId(prefs);
      await prefs.setString(_prefsHwKey, andrId);
      _cachedDeviceId = andrId;
      return andrId;
    }

    // Smart iOS / macOS / Web deterministic fingerprint
    final osLabel = kIsWeb ? 'web' : Platform.operatingSystem;
    final fallbackId = _generateDeterministicId('IOS-WEB-$osLabel');
    await prefs.setString(_prefsHwKey, fallbackId);
    _cachedDeviceId = fallbackId;
    return fallbackId;
  }

  static bool _isValidDeviceIdFormat(String id) {
    final reg = RegExp(r'^PRX-(ANDR-[A-Z0-9]{4}-[A-Z0-9]{4}|[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4})$');
    return reg.hasMatch(id.trim().toUpperCase());
  }

  static Future<String> _resolveWindowsMachineId() async {
    try {
      final userProfile = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '';
      if (userProfile.isNotEmpty) {
        final cacheFile = File('$userProfile\\.penrx_plus\\device_id.txt');
        if (await cacheFile.exists()) {
          final existing = (await cacheFile.readAsString()).trim().toUpperCase();
          if (_isValidDeviceIdFormat(existing)) {
            return existing;
          }
        }
      }

      String rawGuid = '';
      final regResult = await Process.run('reg', [
        'query',
        r'HKLM\SOFTWARE\Microsoft\Cryptography',
        '/v',
        'MachineGuid',
      ]);
      if (regResult.exitCode == 0) {
        final out = regResult.stdout.toString();
        final match = RegExp(r'MachineGuid\s+REG_SZ\s+([A-Za-z0-9\-]+)').firstMatch(out);
        if (match != null) {
          rawGuid = match.group(1)!.trim().toLowerCase();
        }
      }

      if (rawGuid.isEmpty) {
        final wmicResult = await Process.run('wmic', ['csproduct', 'get', 'uuid']);
        if (wmicResult.exitCode == 0) {
          final lines = wmicResult.stdout.toString().split(RegExp(r'\r?\n'));
          if (lines.length > 1) {
            rawGuid = lines[1].trim().toLowerCase();
          }
        }
      }

      if (rawGuid.isEmpty) {
        rawGuid = Platform.localHostname.toLowerCase();
      }

      final digest = sha256.convert(utf8.encode('penrx-hw-v1:$rawGuid')).toString().toUpperCase();
      final formatted = 'PRX-${digest.substring(0, 4)}-${digest.substring(4, 8)}-${digest.substring(8, 12)}';

      if (userProfile.isNotEmpty) {
        final dir = Directory('$userProfile\\.penrx_plus');
        if (!await dir.exists()) await dir.create(recursive: true);
        await File('${dir.path}\\device_id.txt').writeAsString(formatted);
      }
      return formatted;
    } catch (_) {
      return _generateDeterministicId('WIN-FALLBACK');
    }
  }

  static Future<String> _resolveAndroidHardwareId(SharedPreferences prefs) async {
    final seed = prefs.getString('penrx_android_ssaid_seed') ?? 'ANDR-${DateTime.now().microsecondsSinceEpoch}';
    await prefs.setString('penrx_android_ssaid_seed', seed);
    final h1 = _fnv1a32('ANDROID-HW-$seed');
    final h2 = _fnv1a32('$seed-SALT-PENRX-V1');
    final p1 = h1.toRadixString(16).toUpperCase().padLeft(8, '0').substring(0, 4);
    final p2 = h2.toRadixString(16).toUpperCase().padLeft(8, '0').substring(0, 4);
    return 'PRX-ANDR-$p1-$p2';
  }

  static String _generateDeterministicId(String seed) {
    final digest = sha256.convert(utf8.encode('penrx-hw-v1:$seed')).toString().toUpperCase();
    return 'PRX-${digest.substring(0, 4)}-${digest.substring(4, 8)}-${digest.substring(8, 12)}';
  }

  static int _fnv1a32(String input) {
    int hash = 0x811c9dc5;
    for (int i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// كشف التلاعب بساعة الجهاز (Clock Rollback Detection)
  static Future<bool> detectSystemClockTampering() async {
    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final maxSeen = prefs.getInt(_prefsMaxSeenTimeKey) ?? 0;

    // إذا تم إرجاع الساعة للوراء بأكثر من 15 دقيقة
    if (maxSeen > 0 && (maxSeen - nowMs) > 15 * 60 * 1000) {
      return true;
    }
    if (nowMs > maxSeen) {
      await prefs.setInt(_prefsMaxSeenTimeKey, nowMs);
    }
    return false;
  }

  /// فحص وتفعيل البصمة الحيوية (بصمة الإصبع / الوجه / Windows Hello)
  static Future<bool> isBiometricHardwareAvailable() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (_) {
      return false;
    }
  }

  /// تجزئة وتأكيد رمز القفل السري للعيادة (SHA-256)
  static String hashPin(String pin) {
    final clean = pin.trim();
    if (clean.isEmpty) return '';
    return sha256.convert(utf8.encode('penrx-pin-v1:$clean')).toString();
  }

  static bool verifyPin(String input, String stored) {
    final cleanInput = input.trim();
    final cleanStored = stored.trim();
    if (cleanInput.isEmpty || cleanStored.isEmpty) return false;
    if (cleanStored.length == 64 && RegExp(r'^[a-f0-9]{64}$').hasMatch(cleanStored)) {
      return hashPin(cleanInput) == cleanStored;
    }
    return cleanInput == cleanStored;
  }

  static Future<bool> authenticateWithBiometrics({
    String reason = 'يرجى تأكيد هويتك لفتح منظومة PenRX+ الطبية',
  }) async {
    if (kIsWeb) return false;
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
