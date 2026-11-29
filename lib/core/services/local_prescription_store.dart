import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

/// مخزن محلي ذري (Atomic File Store) لحفظ الروشتات وسجل المرضى بأمان عالٍ وسرعة فائقة
/// يحل محل التخزين داخل SharedPreferences لمنع تضخم الذاكرة أو تلف البيانات عند انقطاع الطاقة،
/// مع ترحيل تلقائي سلس لأي بيانات سابقة محفوظة في SharedPreferences دون فقدان أي روشتة.
class LocalPrescriptionStore {
  LocalPrescriptionStore._();
  static final LocalPrescriptionStore instance = LocalPrescriptionStore._();

  static const String _legacyPrefsKey = 'penrx_v2_prescriptions';
  Future<void> _writeQueue = Future.value();

  Future<File> _getDbFile() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}penrx_data');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}${Platform.pathSeparator}prescriptions_db.json');
  }

  /// تحميل جميع الروشتات (مع الترحيل التلقائي من SharedPreferences أو الاسترداد من .bak عند الطوارئ)
  Future<List<SavedPrescription>> loadAll(SharedPreferences prefs) async {
    if (kIsWeb) {
      return _parseJsonList(prefs.getString(_legacyPrefsKey));
    }

    try {
      final dbFile = await _getDbFile();
      final bakFile = File('${dbFile.path}.bak');

      if (await dbFile.exists()) {
        try {
          final raw = await dbFile.readAsString();
          return _parseJsonList(raw);
        } catch (_) {
          // استرداد فوري من النسخة الاحتياطية الذرية في حال تلف الملف الرئيسي
          if (await bakFile.exists()) {
            final bakRaw = await bakFile.readAsString();
            final recovered = _parseJsonList(bakRaw);
            await saveAll(recovered, prefs);
            return recovered;
          }
        }
      }

      // ترحيل لمرة واحدة من SharedPreferences القديم إذا وُجدت بيانات
      final legacyRaw = prefs.getString(_legacyPrefsKey);
      if (legacyRaw != null && legacyRaw.trim().isNotEmpty) {
        final migrated = _parseJsonList(legacyRaw);
        await saveAll(migrated, prefs);
        await prefs.remove(_legacyPrefsKey);
        return migrated;
      }
    } catch (_) {
      return _parseJsonList(prefs.getString(_legacyPrefsKey));
    }
    return [];
  }

  /// حفظ ذري آمن (يكتب إلى .tmp ثم ينسخ .bak ثم يستبدل الملف الرئيسي بعملية rename ذرية)
  Future<void> saveAll(List<SavedPrescription> items, SharedPreferences prefs) {
    _writeQueue = _writeQueue.then((_) => _performAtomicSave(items, prefs));
    return _writeQueue;
  }

  Future<void> _performAtomicSave(
    List<SavedPrescription> items,
    SharedPreferences prefs,
  ) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    if (kIsWeb) {
      await prefs.setString(_legacyPrefsKey, encoded);
      return;
    }

    final dbFile = await _getDbFile();
    final tmpFile = File('${dbFile.path}.tmp');
    final bakFile = File('${dbFile.path}.bak');

    await tmpFile.writeAsString(encoded, flush: true);
    if (await dbFile.exists()) {
      try {
        await dbFile.copy(bakFile.path);
      } catch (_) {}
    }
    await tmpFile.rename(dbFile.path);
  }

  /// حذف قاعدة البيانات عند إعادة ضبط المصنع فقط
  Future<void> clearAll(SharedPreferences prefs) async {
    await prefs.remove(_legacyPrefsKey);
    if (kIsWeb) return;
    try {
      final dbFile = await _getDbFile();
      final bakFile = File('${dbFile.path}.bak');
      if (await dbFile.exists()) await dbFile.delete();
      if (await bakFile.exists()) await bakFile.delete();
    } catch (_) {}
  }

  List<SavedPrescription> _parseJsonList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => SavedPrescription.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}
