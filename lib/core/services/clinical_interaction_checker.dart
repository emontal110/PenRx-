import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/models.dart';

class ClinicalInteractionAlert {
  final String severity; // 'HIGH' | 'MODERATE' | 'LOW' | 'ALLERGY' | 'VITALS'
  final String titleAr;
  final String detailsAr;
  final String? alternativeAr;
  final List<String> involvedDrugs;
  final bool fromAi;

  const ClinicalInteractionAlert({
    required this.severity,
    required this.titleAr,
    required this.detailsAr,
    this.alternativeAr,
    required this.involvedDrugs,
    this.fromAi = false,
  });
}

/// محرك فحص التداخلات الدوائية الهجين (طبقة محلية فورية + فحص عميق بالذكاء الاصطناعي عبر API)
class ClinicalInteractionChecker {
  /// الطبقة 1: الفحص المحلي الفوري (بدون إنترنت — أقل من 10ms)
  static List<ClinicalInteractionAlert> analyzeLocal({
    required List<PrescribedItem> items,
    required PatientVitals patient,
  }) {
    final alerts = <ClinicalInteractionAlert>[];
    final allergiesLower = patient.drugAllergies.toLowerCase();
    final historyLower = patient.medicalHistory.toLowerCase();
    final bpParts = patient.bloodPressure.split('/');
    final sysBp = bpParts.isNotEmpty ? int.tryParse(bpParts[0].trim()) : null;
    final hasHighBp = sysBp != null && sysBp >= 140;

    for (final item in items) {
      final trade = item.tradeName.toLowerCase();
      final gen = item.genericName.toLowerCase();
      final combo = '$trade $gen';

      if ((allergiesLower.contains('بنسلين') || allergiesLower.contains('penicillin')) &&
          _hasAny(combo, ['amoxicillin', 'ampicillin', 'augmentin', 'hibiotic', 'curam', 'flumox'])) {
        alerts.add(ClinicalInteractionAlert(
          severity: 'ALLERGY',
          titleAr: 'تحذير حرج: حساسية البنسلين (${item.tradeName})',
          detailsAr: 'المريض لديه حساسية مسجلة للبنسلين. يُمنع صرف هذا الدواء.',
          alternativeAr: 'استبداله بـ Azithromycin (Zithromax) أو Clarithromycin.',
          involvedDrugs: [item.tradeName],
        ));
      }

      if ((allergiesLower.contains('سلفا') || allergiesLower.contains('sulfa')) &&
          _hasAny(combo, ['sulfamethoxazole', 'septrin', 'sutrim'])) {
        alerts.add(ClinicalInteractionAlert(
          severity: 'ALLERGY',
          titleAr: 'تحذير حرج: حساسية السلفا (${item.tradeName})',
          detailsAr: 'المريض يعاني من حساسية لمشتقات السلفا.',
          involvedDrugs: [item.tradeName],
        ));
      }

      final isNsaid = _hasAny(combo, [
        'diclofenac', 'ibuprofen', 'ketoprofen', 'meloxicam',
        'cataflam', 'brufen', 'voltaren', 'ketolac', 'naproxen',
      ]);

      if (isNsaid &&
          (hasHighBp || _hasAny(historyLower, ['قرح', 'كلي', 'كلى', 'ربو', 'ضغط']))) {
        alerts.add(ClinicalInteractionAlert(
          severity: 'VITALS',
          titleAr: 'تعارض مسكن NSAID مع قياس الضغط أو الأمراض المزمنة (${item.tradeName})',
          detailsAr: 'المسكنات غير الستيرويدية ترفع ضغط الدم وقد تضر المعدة أو الكلى أو الربو.',
          alternativeAr: 'يُفضل استبداله بـ Paracetamol (Panadol) كخيار أكثر أماناً.',
          involvedDrugs: [item.tradeName],
        ));
      }
    }

    for (int i = 0; i < items.length; i++) {
      for (int j = i + 1; j < items.length; j++) {
        final a = '${items[i].tradeName} ${items[i].genericName}'.toLowerCase();
        final b = '${items[j].tradeName} ${items[j].genericName}'.toLowerCase();

        if (_pairHas(a, b, ['warfarin', 'marevan', 'xarelto'], ['aspirin', 'aspocid', 'diclofenac', 'cataflam', 'ibuprofen', 'brufen'])) {
          alerts.add(ClinicalInteractionAlert(
            severity: 'HIGH',
            titleAr: 'تداخل خطر: زيادة احتمالية النزيف الدموي',
            detailsAr: 'الجمع بين مضاد التجلط (${items[i].tradeName}) و(${items[j].tradeName}) يضاعف خطر النزيف المعوي.',
            alternativeAr: 'استبدال المسكن بـ Paracetamol مع متابعة INR.',
            involvedDrugs: [items[i].tradeName, items[j].tradeName],
          ));
        }

        if (_pairHas(a, b, ['clopidogrel', 'plavix'], ['omeprazole', 'gastrozole'])) {
          alerts.add(ClinicalInteractionAlert(
            severity: 'MODERATE',
            titleAr: 'انخفاض كفاءة مضاد التجلط Plavix',
            detailsAr: 'الأوميبرازول يثبط إنزيم CYP2C19 مما يقلل فاعلية Clopidogrel.',
            alternativeAr: 'استبداله بـ Pantoprazole (Controloc 40mg).',
            involvedDrugs: [items[i].tradeName, items[j].tradeName],
          ));
        }

        if (_pairHas(a, b, ['sildenafil', 'tadalafil', 'viagra', 'cialis'], ['nitroglycerin', 'isosorbide', 'nitromack', 'dinitra'])) {
          alerts.add(ClinicalInteractionAlert(
            severity: 'HIGH',
            titleAr: 'تداخل خطير جداً: هبوط حاد بضغط الدم',
            detailsAr: 'يُمنع منعاً باتاً الجمع بين النيترات ومثبطات PDE5.',
            alternativeAr: 'إيقاف أحد الدوائين فوراً.',
            involvedDrugs: [items[i].tradeName, items[j].tradeName],
          ));
        }
      }
    }
    return alerts;
  }

  /// الطبقة 2: فحص عميق بالذكاء الاصطناعي عبر API (/api/drugs/interactions) عند كتابة دوائين أو أكثر
  static Future<List<ClinicalInteractionAlert>> analyzeWithAiApi({
    required List<PrescribedItem> items,
    required PatientVitals patient,
  }) async {
    final local = analyzeLocal(items: items, patient: patient);
    if (items.length < 2) return local;

    try {
      final res = await http.post(
        Uri.parse('${AppConfig.cloudBaseUrl}/api/drugs/interactions'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'items': items
              .map((e) => {
                    'tradeName': e.tradeName,
                    'genericName': e.genericName,
                    'dosage': e.dosage,
                  })
              .toList(),
          'patient': {
            'age': patient.age,
            'gender': patient.gender,
            'weightKg': patient.weightKg,
            'bloodPressure': patient.bloodPressure,
            'bloodSugarMgDl': patient.bloodSugarMgDl,
            'medicalHistory': patient.medicalHistory,
            'drugAllergies': patient.drugAllergies,
          },
        }),
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final findings = (decoded['findings'] as List?) ?? [];
        final merged = List<ClinicalInteractionAlert>.from(local);
        for (final f in findings) {
          if (f is Map) {
            final title = (f['titleAr'] ?? '').toString();
            if (title.isEmpty || merged.any((m) => m.titleAr == title)) continue;
            merged.add(ClinicalInteractionAlert(
              severity: (f['severity'] ?? 'MODERATE').toString(),
              titleAr: title,
              detailsAr: (f['detailsAr'] ?? '').toString(),
              alternativeAr: f['alternativeAr']?.toString(),
              involvedDrugs: ((f['involvedDrugs'] as List?) ?? []).map((e) => e.toString()).toList(),
              fromAi: f['source'] == 'AI',
            ));
          }
        }
        return merged;
      }
    } catch (_) {
      // استمرار سلس بالطبقة المحلية عند انقطاع الإنترنت
    }
    return local;
  }

  static bool _hasAny(String text, List<String> keywords) =>
      keywords.any((k) => text.contains(k));

  static bool _pairHas(String a, String b, List<String> g1, List<String> g2) =>
      (_hasAny(a, g1) && _hasAny(b, g2)) || (_hasAny(b, g1) && _hasAny(a, g2));
}
