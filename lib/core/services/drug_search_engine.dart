import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/models.dart';

/// محرك البحث الدوائي الهجين ذو الـ 5 طبقات (مطابق 100% للمحرك الأصلي مع فهرسة O(1) ودعم نجمة Drug Eye *)
class DrugSearchEngine {
  static final DrugSearchEngine instance = DrugSearchEngine._();
  DrugSearchEngine._();

  bool _initialized = false;
  final List<DrugEntity> _catalog = [];
  final Map<String, List<int>> _enPrefixIndex = {};
  final Map<String, List<int>> _arPrefixIndex = {};

  /// قاموس التحويل الصوتي ثنائي الاتجاه (عربي <-> إنجليزي) للأدوية المصرية والعالمية
  static const Map<String, String> _arabicToLatinPhonetic = {
    'اوجمنتين': 'augmentin',
    'كونكور': 'concor',
    'بانادول': 'panadol',
    'كتافلام': 'cataflam',
    'اموكسيل': 'amoxil',
    'زيثروماكس': 'zithromax',
    'انتينال': 'antinal',
    'فلاجيل': 'flagyl',
    'نكسيم': 'nexium',
    'كونترولوك': 'controloc',
    'بروفين': 'brufen',
    'فولتارين': 'voltaren',
    'سيبروفار': 'ciprofar',
    'جلوكوفاج': 'glucophage',
    'اماريل': 'amaryl',
    'ليبيتور': 'lipitor',
    'كريستور': 'crestor',
    'بلافيكس': 'plavix',
    'اسبوسيد': 'aspocid',
    'ميلجا': 'milga',
    'نيوروبيون': 'neurobion',
    'دافلون': 'daflon',
    'الفنترن': 'alphintern',
    'تلفاست': 'telfast',
    'زيرتك': 'zyrtec',
    'كلاريتين': 'claritin',
    'هايبوتك': 'hypotec',
    'كابوتن': 'capoten',
    'لازكس': 'lasix',
    'التروكسين': 'eltroxin',
  };

  /// قاموس دواعي الاستعمال السريرية (Clinical Indications Map)
  static const Map<String, List<String>> _clinicalIndications = {
    'ضغط': ['concor', 'amlodipine', 'capoten', 'tareg', 'exforge', 'ezapril'],
    'hypertension': ['concor', 'amlodipine', 'valsartan', 'bisoprolol'],
    'سكر': ['glucophage', 'amaryl', 'janumet', 'diamicron', 'forxiga'],
    'diabetes': ['metformin', 'glimepiride', 'sitagliptin', 'empagliflozin'],
    'مضاد حيوي': ['augmentin', 'hibiotic', 'curam', 'zithromax', 'tavanic', 'suprax'],
    'antibiotic': ['amoxicillin', 'azithromycin', 'ciprofloxacin', 'levofloxacin', 'cefixime'],
    'معده': ['nexium', 'controloc', 'antodine', 'gaviscon', 'zurcal'],
    'حموضه': ['nexium', 'controloc', 'gaviscon', 'omeprazole', 'pantoprazole'],
    'مسكن': ['cataflam', 'brufen', 'panadol', 'voltaren', 'ketolac'],
    'كحه': ['bronchicum', 'ivypront', 'tusskan', 'mucosolvan', 'allvent'],
    'حساسيه': ['telfast', 'zyrtec', 'claritin', 'histazine', 'levocetirizine'],
    'اسهال': ['antinal', 'streptoquin', 'kapect', 'nanazoxid', 'flagyl'],
    'مغص': ['visceralgine', 'buscopan', 'spasmofen', 'colona', 'coloverin'],
  };

  int get totalLoadedDrugs => _catalog.length;

  Future<void> ensureInitialized({List<DrugEntity> customClinicDrugs = const []}) async {
    if (_initialized) return;
    try {
      final rawMain = await rootBundle.loadString('assets/data/comprehensive-drugs.json');
      final List<dynamic> mainList = jsonDecode(rawMain);
      for (final item in mainList) {
        if (item is Map<String, dynamic>) {
          _catalog.add(DrugEntity.fromJson(item));
        }
      }
    } catch (_) {}

    try {
      final rawExt = await rootBundle.loadString('assets/data/extended-specialty-drugs.json');
      final List<dynamic> extList = jsonDecode(rawExt);
      for (final item in extList) {
        if (item is Map<String, dynamic>) {
          _catalog.add(DrugEntity.fromJson(item));
        }
      }
    } catch (_) {}

    for (final custom in customClinicDrugs) {
      _catalog.insert(0, custom);
    }

    _buildPrefixHashMaps();
    _initialized = true;
  }

  void registerCustomDrug(DrugEntity drug) {
    _catalog.insert(0, drug);
    _buildPrefixHashMaps();
  }

  void _buildPrefixHashMaps() {
    _enPrefixIndex.clear();
    _arPrefixIndex.clear();
    for (int i = 0; i < _catalog.length; i++) {
      final d = _catalog[i];
      final enClean = d.tradeName.toLowerCase().trim();
      for (int len = 1; len <= 3 && len <= enClean.length; len++) {
        final p = enClean.substring(0, len);
        (_enPrefixIndex[p] ??= []).add(i);
      }
      final arClean = _normalizeArabic(d.arabicName);
      for (int len = 1; len <= 3 && len <= arClean.length; len++) {
        final p = arClean.substring(0, len);
        (_arPrefixIndex[p] ??= []).add(i);
      }
    }
  }

  static String _normalizeArabic(String input) {
    return input
        .trim()
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u065F]'), '');
  }

  /// البحث الفوري المحلي + نجمة Drug Eye (*) + المادة الفعالة + دواعي الاستعمال
  List<DrugEntity> searchLocal(
    String rawQuery, {
    String mode = 'ALL', // 'ALL' | 'TRADE' | 'GENERIC' | 'INDICATION'
    String? alphaPrefix,
    int limit = 35,
  }) {
    final q = rawQuery.trim();
    if (q.isEmpty && (alphaPrefix == null || alphaPrefix.isEmpty)) {
      return _catalog.take(limit).toList();
    }

    final qLower = q.toLowerCase();
    final qArNorm = _normalizeArabic(q);

    // 1. دعم نجمة Drug Eye الذكية (مثال: *gm*n*600 أو a*g*600)
    if (qLower.contains('*')) {
      final pattern = qLower
          .split('*')
          .map((part) => RegExp.escape(part))
          .join('.*');
      final regex = RegExp(pattern, caseSensitive: false);
      final matches = <DrugEntity>[];
      for (final d in _catalog) {
        if (regex.hasMatch(d.tradeName) ||
            regex.hasMatch(d.genericName) ||
            regex.hasMatch(d.arabicName)) {
          matches.add(d);
          if (matches.length >= limit) break;
        }
      }
      return matches;
    }

    // 2. فحص دواعي الاستعمال السريرية
    for (final entry in _clinicalIndications.entries) {
      if (qArNorm.contains(entry.key) || qLower.contains(entry.key)) {
        final targets = entry.value;
        final results = _catalog.where((d) {
          final t = d.tradeName.toLowerCase();
          final g = d.genericName.toLowerCase();
          return targets.any((kw) => t.contains(kw) || g.contains(kw));
        }).take(limit).toList();
        if (results.isNotEmpty) return results;
      }
    }

    // 3. تحويل صوتي إذا كتب الطبيب اسم الدواء بالعربية
    String effectiveQuery = qLower;
    for (final entry in _arabicToLatinPhonetic.entries) {
      if (qArNorm.contains(entry.key)) {
        effectiveQuery = entry.value;
        break;
      }
    }

    // 4. استرجاع فوري O(1) عبر Prefix Index عندما يبحث بالاسم التجاري
    Iterable<DrugEntity> candidatePool = _catalog;
    if (mode != 'GENERIC' && effectiveQuery.isNotEmpty) {
      final prefixKey = effectiveQuery.substring(0, effectiveQuery.length.clamp(1, 3));
      final idxList = _enPrefixIndex[prefixKey] ?? _arPrefixIndex[prefixKey];
      if (idxList != null && idxList.length >= 5) {
        candidatePool = idxList.map((idx) => _catalog[idx]);
      }
    }

    final exactPrefixMatches = <DrugEntity>[];
    final substringMatches = <DrugEntity>[];

    for (final d in candidatePool) {
      if (alphaPrefix != null && alphaPrefix.isNotEmpty && alphaPrefix != 'ALL') {
        if (!d.tradeName.toUpperCase().startsWith(alphaPrefix.toUpperCase())) {
          continue;
        }
      }

      final tLower = d.tradeName.toLowerCase();
      final gLower = d.genericName.toLowerCase();
      final aNorm = _normalizeArabic(d.arabicName);

      if (mode == 'GENERIC') {
        if (gLower.startsWith(effectiveQuery)) {
          exactPrefixMatches.add(d);
        } else if (gLower.contains(effectiveQuery)) {
          substringMatches.add(d);
        }
      } else {
        if (tLower.startsWith(effectiveQuery) || aNorm.startsWith(qArNorm)) {
          exactPrefixMatches.add(d);
        } else if (tLower.contains(effectiveQuery) ||
            gLower.contains(effectiveQuery) ||
            aNorm.contains(qArNorm)) {
          substringMatches.add(d);
        }
      }

      if (exactPrefixMatches.length >= limit) break;
    }

    final combined = [...exactPrefixMatches, ...substringMatches];
    if (combined.length >= limit) return combined.take(limit).toList();

    // إذا لم تكفِ نتائج البادئة، نكمل من الفهرس الشامل
    if (combined.length < 8 && candidatePool != _catalog) {
      for (final d in _catalog) {
        if (combined.contains(d)) continue;
        final tLower = d.tradeName.toLowerCase();
        final gLower = d.genericName.toLowerCase();
        final aNorm = _normalizeArabic(d.arabicName);
        if (tLower.contains(effectiveQuery) ||
            gLower.contains(effectiveQuery) ||
            aNorm.contains(qArNorm)) {
          combined.add(d);
          if (combined.length >= limit) break;
        }
      }
    }

    return combined;
  }

  /// البحث السحابي الهجين (Supabase Community + OpenFDA + RxNorm + Gemini AI)
  Future<List<DrugEntity>> searchHybridCloud(String query) async {
    final localResults = searchLocal(query, limit: 30);
    if (query.trim().length < 2) return localResults;

    try {
      final uri = Uri.parse('${AppConfig.cloudBaseUrl}/api/drugs/search')
          .replace(queryParameters: {'q': query.trim()});
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List<dynamic> cloudItems = decoded is List
            ? decoded
            : (decoded['results'] as List<dynamic>? ?? []);
        final existingNames = localResults.map((e) => e.tradeName.toLowerCase()).toSet();
        for (final item in cloudItems) {
          if (item is Map<String, dynamic>) {
            final entity = DrugEntity.fromJson(item);
            if (entity.tradeName.isNotEmpty &&
                !existingNames.contains(entity.tradeName.toLowerCase())) {
              localResults.add(entity);
              existingNames.add(entity.tradeName.toLowerCase());
            }
          }
        }
      }
    } catch (_) {
      // يعمل النظام بكفاءة 100% أوفلاين عند انقطاع الإنترنت
    }
    return localResults;
  }

  /// البحث عن المثائل والبدائل الدوائية بنفس المادة الفعالة
  List<DrugEntity> findEquivalents(DrugEntity target, {int limit = 12}) {
    final g = target.genericName.trim().toLowerCase();
    if (g.isEmpty) return [];
    return _catalog
        .where((d) =>
            d.tradeName.toLowerCase() != target.tradeName.toLowerCase() &&
            d.genericName.toLowerCase() == g)
        .take(limit)
        .toList();
  }
}
