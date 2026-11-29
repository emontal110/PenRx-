import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../security/device_security_service.dart';
import 'in_app_updater_service.dart';

/// خدمة المزامنة السحابية، تنظيف الكاش الذكي، استقبال فروق التحديثات (Delta OTA)، والنسخ الاحتياطي المشفر (.penrx)
class SyncAndBackupService {
  static final SyncAndBackupService instance = SyncAndBackupService._();
  SyncAndBackupService._();

  /// تنظيف الكاش المؤقت وملفات التحديثات القديمة لتسريع البرنامج ومنع تضخم الذاكرة
  Future<Map<String, dynamic>> cleanSmartCache() async {
    int deletedFiles = 0;
    int freedBytes = 0;
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            final name = entity.path.toLowerCase();
            if (name.endsWith('.tmp') ||
                name.endsWith('.png') ||
                name.endsWith('.pdf') ||
                name.contains('blockmap') ||
                name.contains('cache')) {
              try {
                final len = await entity.length();
                await entity.delete();
                deletedFiles++;
                freedBytes += len;
              } catch (_) {}
            }
          }
        }
      }
    } catch (_) {}
    return {
      'deletedFiles': deletedFiles,
      'freedKb': (freedBytes / 1024).toStringAsFixed(1),
    };
  }

  /// فحص التحديثات الفرقية أونلاين عبر خدمة التحديث الموحدة (بدون تكرار أو ازدواجية)
  Future<Map<String, dynamic>> checkOnlineUpdatesAndDeltaSync({bool force = false}) {
    return InAppUpdaterService.instance.checkForUpdate(force: force);
  }

  /// تصدير نسخة احتياطية مشفرة بتشفير AES-256-CBC + HMAC-SHA256 ومضغوطة بصيغة PRX_AES256_V4 (.penrx)
  String exportEncryptedBackupBundle({
    required ClinicIdentitySettings settings,
    required List<ClinicBranch> branches,
    required List<SavedPrescription> prescriptions,
    required List<DrugEntity> customDrugs,
    List<ClinicalProtocol> clinicalProtocols = const [],
    List<ClinicStaffProfile> staffProfiles = const [],
    required String passphrase,
  }) {
    final payload = {
      'schema': 'PRX_AES256_V4',
      'exportedAt': DateTime.now().toIso8601String(),
      'appVersion': AppConfig.appVersion,
      'settings': settings.toJson(),
      'branches': branches.map((b) => b.toJson()).toList(),
      'prescriptions': prescriptions.map((p) => p.toJson()).toList(),
      'customDrugs': customDrugs.map((d) => d.toJson()).toList(),
      'clinicalProtocols': clinicalProtocols.map((p) => p.toJson()).toList(),
      'staffProfiles': staffProfiles.map((s) => s.toJson()).toList(),
    };
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final gzipped = GZipEncoder().encode(jsonBytes) ?? jsonBytes;
    final keyBytes = Uint8List.fromList(
      sha256.convert(utf8.encode('PRX-AES256-KEY-V4:$passphrase')).bytes,
    );
    final aesKey = enc.Key(keyBytes);
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(aesKey, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encryptBytes(gzipped, iv: iv);
    final mac = Hmac(sha256, keyBytes).convert([...iv.bytes, ...encrypted.bytes]).toString();
    return 'PRX_AES256_V4:${iv.base64}:$mac:${encrypted.base64}';
  }

  /// استيراد وفك تشفير حزمة النسخ الاحتياطي (.penrx) — يدعم AES-256 (V4) والنسخ الأقدم (V3)
  Map<String, dynamic> importEncryptedBackupBundle(String bundleText, String passphrase) {
    final trimmed = bundleText.trim();
    if (trimmed.startsWith('PRX_AES256_V4:')) {
      final parts = trimmed.split(':');
      if (parts.length < 4) {
        throw const FormatException('ملف النسخة الاحتياطية تالف أو غير مكتمل.');
      }
      final iv = enc.IV.fromBase64(parts[1]);
      final expectedMac = parts[2];
      final cipherBytes = base64Decode(parts.sublist(3).join(':'));
      final keyBytes = Uint8List.fromList(
        sha256.convert(utf8.encode('PRX-AES256-KEY-V4:$passphrase')).bytes,
      );
      final actualMac = Hmac(sha256, keyBytes).convert([...iv.bytes, ...cipherBytes]).toString();
      if (actualMac != expectedMac) {
        throw const FormatException('فشل التحقق من سلامة النسخة الاحتياطية.');
      }
      final encrypter = enc.Encrypter(enc.AES(enc.Key(keyBytes), mode: enc.AESMode.cbc));
      final decrypted = encrypter.decryptBytes(enc.Encrypted(cipherBytes), iv: iv);
      final unzipped = GZipDecoder().decodeBytes(decrypted);
      return jsonDecode(utf8.decode(unzipped)) as Map<String, dynamic>;
    }

    if (!trimmed.startsWith('PRX_ENC_V3:')) {
      // محاولة قراءة JSON مباشر للتوافق مع النسخ الأقدم
      return jsonDecode(trimmed) as Map<String, dynamic>;
    }
    final parts = trimmed.split(':');
    if (parts.length < 3) {
      throw const FormatException('ملف النسخة الاحتياطية تالف أو غير مكتمل.');
    }
    final expectedMac = parts[1];
    final cipherBytes = base64Decode(parts.sublist(2).join(':'));
    final keyHash = sha256.convert(utf8.encode('PENRX-V3-KEY:$passphrase')).bytes;
    final actualMac = Hmac(sha256, keyHash).convert(cipherBytes).toString();
    if (actualMac != expectedMac) {
      throw const FormatException('كلمة مرور فك التشفير غير صحيحة.');
    }
    final unxored = List<int>.generate(
      cipherBytes.length,
      (i) => cipherBytes[i] ^ keyHash[i % keyHash.length],
    );
    final unzipped = GZipDecoder().decodeBytes(unxored);
    return jsonDecode(utf8.decode(unzipped)) as Map<String, dynamic>;
  }

  static const String _defaultBackupPassphrase = 'PENRX-AES256-SECURE-BUNDLE-V3';

  /// اشتقاق مفتاح تشفير خاص ومعزول لكل عيادة بناءً على معرّف الجهاز الموثّق
  Future<String> getClinicBackupPassphrase({String? customPassphrase}) async {
    if (customPassphrase != null && customPassphrase.trim().isNotEmpty) {
      return customPassphrase.trim();
    }
    try {
      final deviceId = (await DeviceSecurityService.getHardwareDeviceId()).trim().toUpperCase();
      if (deviceId.isNotEmpty) {
        return 'PENRX-CLINIC-V4:$deviceId';
      }
    } catch (_) {}
    return _defaultBackupPassphrase;
  }

  /// قائمة مفاتيح فك التشفير المرشحة (المفتاح المخصص + مفتاح العيادة + المفتاح التوافقي للنسخ الأقدم)
  Future<List<String>> _getCandidateBackupPassphrases({String? customPassphrase}) async {
    final keys = <String>[];
    if (customPassphrase != null && customPassphrase.trim().isNotEmpty) {
      keys.add(customPassphrase.trim());
    }
    try {
      final deviceId = (await DeviceSecurityService.getHardwareDeviceId()).trim().toUpperCase();
      if (deviceId.isNotEmpty) {
        keys.add('PENRX-CLINIC-V4:$deviceId');
      }
    } catch (_) {}
    keys.add(_defaultBackupPassphrase);
    return keys.toSet().toList();
  }

  Future<Directory> getLocalBackupsDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}penrx_backups');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// إنشاء وحفظ نسخة احتياطية محلية مشفرة تلقائياً (.penrx)
  Future<File> createLocalEncryptedBackup({
    required ClinicIdentitySettings settings,
    required List<ClinicBranch> branches,
    required List<SavedPrescription> prescriptions,
    required List<DrugEntity> customDrugs,
    List<ClinicalProtocol> clinicalProtocols = const [],
    List<ClinicStaffProfile> staffProfiles = const [],
    String? customPassphrase,
    bool isAuto = false,
  }) async {
    final dir = await getLocalBackupsDirectory();
    final ts = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
    final prefix = isAuto ? 'PenRX_auto_backup_' : 'PenRX_manual_backup_';
    final file = File('${dir.path}${Platform.pathSeparator}$prefix$ts.penrx');
    final clinicPass = await getClinicBackupPassphrase(customPassphrase: customPassphrase);
    final encrypted = exportEncryptedBackupBundle(
      settings: settings,
      branches: branches,
      prescriptions: prescriptions,
      customDrugs: customDrugs,
      clinicalProtocols: clinicalProtocols,
      staffProfiles: staffProfiles,
      passphrase: clinicPass,
    );
    await file.writeAsString(encrypted, flush: true);

    if (isAuto) {
      final autos = (await listLocalBackups())
          .where((f) => f.path.contains('PenRX_auto_backup_'))
          .toList();
      if (autos.length > 5) {
        for (final old in autos.sublist(5)) {
          try {
            await old.delete();
          } catch (_) {}
        }
      }
    }
    return file;
  }

  Future<List<File>> listLocalBackups() async {
    if (kIsWeb) return [];
    try {
      final dir = await getLocalBackupsDirectory();
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.penrx') || f.path.endsWith('.json'))
          .toList();
      files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      return files;
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> readAndDecryptBackupFile(
    String filePath, {
    String? customPassphrase,
  }) async {
    final content = await File(filePath).readAsString();
    return decryptBackupContentAsync(content, customPassphrase: customPassphrase);
  }

  Future<Map<String, dynamic>> decryptBackupContentAsync(
    String content, {
    String? customPassphrase,
  }) async {
    final candidates = await _getCandidateBackupPassphrases(customPassphrase: customPassphrase);
    Object? lastErr;
    for (final pass in candidates) {
      try {
        return importEncryptedBackupBundle(content, pass);
      } catch (e) {
        lastErr = e;
      }
    }
    throw lastErr ?? const FormatException('فشل فك تشفير النسخة الاحتياطية.');
  }

  Map<String, dynamic> decryptBackupContent(String content, {String? customPassphrase}) {
    final candidates = [
      if (customPassphrase != null && customPassphrase.trim().isNotEmpty) customPassphrase.trim(),
      _defaultBackupPassphrase,
    ];
    Object? lastErr;
    for (final pass in candidates) {
      try {
        return importEncryptedBackupBundle(content, pass);
      } catch (e) {
        lastErr = e;
      }
    }
    throw lastErr ?? const FormatException('فشل فك تشفير النسخة الاحتياطية.');
  }

  Future<void> shareBackupFile(File file) async {
    await Share.shareXFiles([XFile(file.path)], text: 'نسخة احتياطية مشفرة PenRX+');
  }

  Future<String> getDatabaseSizeFormatted({
    required ClinicIdentitySettings settings,
    required List<ClinicBranch> branches,
    required List<SavedPrescription> prescriptions,
    required List<DrugEntity> customDrugs,
  }) async {
    final bytes = utf8.encode(jsonEncode({
      'settings': settings.toJson(),
      'branches': branches.map((b) => b.toJson()).toList(),
      'prescriptions': prescriptions.map((p) => p.toJson()).toList(),
      'customDrugs': customDrugs.map((d) => d.toJson()).toList(),
    })).length;
    if (bytes < 1024 * 1024) {
      return 'KB ${(bytes / 1024).toStringAsFixed(1)}';
    }
    return 'MB ${(bytes / (1024 * 1024)).toStringAsFixed(2)}';
  }

  /// جلب قائمة النسخ السحابية المتوفرة لهذا الجهاز
  Future<List<Map<String, dynamic>>> fetchCloudBackups({String? deviceToken}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = (deviceToken != null && deviceToken.isNotEmpty)
          ? deviceToken
          : (prefs.getString('penrx_device_token') ?? '');
      final deviceId = await DeviceSecurityService.getHardwareDeviceId();
      final uri = Uri.parse('${AppConfig.cloudBaseUrl}/api/backup/cloud').replace(
        queryParameters: {'deviceId': deviceId},
      );
      final headers = <String, String>{
        if (token.isNotEmpty) 'X-Device-Token': token,
      };
      final res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List) {
          return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
        }
        if (decoded is Map) {
          if (decoded['backup'] is Map) {
            return [Map<String, dynamic>.from(decoded['backup'])];
          }
          if (decoded['allBackups'] is List) {
            return (decoded['allBackups'] as List)
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['backups'] is List) {
            return (decoded['backups'] as List)
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        }
      }
    } catch (_) {}
    return [];
  }

  Future<bool> deleteCloudBackup(String id, {String? deviceToken}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = (deviceToken != null && deviceToken.isNotEmpty)
          ? deviceToken
          : (prefs.getString('penrx_device_token') ?? '');
      final deviceId = await DeviceSecurityService.getHardwareDeviceId();
      final uri = Uri.parse('${AppConfig.cloudBaseUrl}/api/backup/cloud').replace(
        queryParameters: {'deviceId': deviceId, 'id': id},
      );
      final headers = <String, String>{
        if (token.isNotEmpty) 'X-Device-Token': token,
      };
      final res = await http.delete(uri, headers: headers).timeout(const Duration(seconds: 8));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// رفع أو استعادة النسخة الاحتياطية السحابية عبر Vercel & Supabase (/api/backup/cloud)
  Future<bool> syncCloudBackup({
    required ClinicIdentitySettings settings,
    required List<ClinicBranch> branches,
    required List<SavedPrescription> prescriptions,
    required List<DrugEntity> customDrugs,
    List<ClinicalProtocol> clinicalProtocols = const [],
    List<ClinicStaffProfile> staffProfiles = const [],
    String? deviceToken,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = (deviceToken != null && deviceToken.isNotEmpty)
          ? deviceToken
          : (prefs.getString('penrx_device_token') ?? '');
      final deviceId = await DeviceSecurityService.getHardwareDeviceId();
      final clinicPass = await getClinicBackupPassphrase();
      final encryptedBundle = exportEncryptedBackupBundle(
        settings: settings,
        branches: branches,
        prescriptions: prescriptions,
        customDrugs: customDrugs,
        clinicalProtocols: clinicalProtocols,
        staffProfiles: staffProfiles,
        passphrase: clinicPass,
      );
      final payloadBase64 = base64Encode(utf8.encode(encryptedBundle));
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token.isNotEmpty) 'X-Device-Token': token,
      };
      final res = await http.post(
        Uri.parse('${AppConfig.cloudBaseUrl}/api/backup/cloud'),
        headers: headers,
        body: jsonEncode({
          'deviceId': deviceId,
          'fileName': 'PenRX_cloud_${DateTime.now().toIso8601String().substring(0, 10)}.penrx',
          'fileSizeKb': (payloadBase64.length / 1024).ceil(),
          'payloadBase64': payloadBase64,
          'metadata': {
            'clinicName': settings.clinicNameAr,
            'doctorName': settings.doctorNameAr,
            'prescriptionsCount': prescriptions.length,
          },
        }),
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('penrx_last_cloud_backup_iso', DateTime.now().toIso8601String());
        return true;
      }
    } catch (_) {}
    return false;
  }
}
