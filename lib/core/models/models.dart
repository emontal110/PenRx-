/// الفصائل الدموية الجاهزة (مع خيار غير محدد كافتراضي)
class BloodTypeCatalog {
  static const List<String> allTypes = [
    'غير محدد', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
  ];
}

/// التخصصات الطبية المدعومة لجميع أنواع العيادات والمراكز الكبرى
class MedicalSpecialties {
  static const List<String> all = [
    'الباطنة العامة والجهاز الهضمي',
    'أمراض القلب والأوعية الدموية',
    'الجراحة العامة والمناظير',
    'جراحة التجميل والجلدية والليزر',
    'الأطفال وحديثي الولادة',
    'العظام والمفاصل وإصابات الملاعب',
    'النساء والتوليد والحقن المجهري',
    'الأنف والأذن والحنجرة',
    'طب وجراحة العيون',
    'طب الأسنان وتقويم الفكين',
    'المخ والأعصاب والطب النفسي',
    'المسالك البولية وأمراض الكلى',
    'الأمراض الصدرية والحساسية',
    'الغدد الصماء والسكري والتغذية',
  ];
}

/// نتيجة التحليل الحيوي الذكي لقياسات المريض
class VitalsInsight {
  final String category; // 'BMI' | 'BP' | 'SUGAR' | 'RISK'
  final String labelAr;
  final String summaryAr;
  final String severity; // 'NORMAL' | 'WARNING' | 'CRITICAL'

  const VitalsInsight({
    required this.category,
    required this.labelAr,
    required this.summaryAr,
    required this.severity,
  });
}

class DrugEntity {
  final String id;
  final String tradeName;
  final String arabicName;
  final String genericName;
  final String category;
  final String form;
  final String defaultDosage;
  final String concentration;
  final double? priceEgp;
  final String? source;
  final bool isCustom;

  const DrugEntity({
    required this.id,
    required this.tradeName,
    this.arabicName = '',
    this.genericName = '',
    this.category = '',
    this.form = '',
    this.defaultDosage = 'قرص كل 12 ساعة بعد الأكل',
    this.concentration = '',
    this.priceEgp,
    this.source = 'local',
    this.isCustom = false,
  });

  factory DrugEntity.fromJson(Map<String, dynamic> json) {
    double? parsedPrice;
    final rawPrice = json['priceEgp'] ?? json['price_egp'] ?? json['price'];
    if (rawPrice is num) {
      parsedPrice = rawPrice.toDouble();
    } else if (rawPrice is String && rawPrice.trim().isNotEmpty) {
      parsedPrice = double.tryParse(rawPrice.replaceAll(RegExp(r'[^0-9.]'), ''));
    }

    return DrugEntity(
      id: (json['id'] ?? json['tradeName'] ?? '').toString(),
      tradeName: (json['tradeName'] ?? json['name'] ?? '').toString(),
      arabicName: (json['arabicName'] ?? json['nameAr'] ?? '').toString(),
      genericName: (json['genericName'] ?? json['activeIngredient'] ?? '').toString(),
      category: (json['category'] ?? json['pharmacologicalClass'] ?? '').toString(),
      form: (json['form'] ?? json['dosageForm'] ?? '').toString(),
      defaultDosage: (json['defaultDosage'] ?? 'قرص كل 12 ساعة بعد الأكل').toString(),
      concentration: (json['concentration'] ?? '').toString(),
      priceEgp: parsedPrice,
      source: (json['source'] ?? 'local').toString(),
      isCustom: json['isCustom'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tradeName': tradeName,
    'arabicName': arabicName,
    'genericName': genericName,
    'category': category,
    'form': form,
    'defaultDosage': defaultDosage,
    'concentration': concentration,
    'priceEgp': priceEgp,
    'source': source,
    'isCustom': isCustom,
  };
}

class PrescribedItem {
  final String id;
  final String tradeName;
  final String arabicName;
  final String genericName;
  final String form;
  final String dosage;
  final String frequency;
  final String duration;
  final String timing;
  final String quantity;
  final String notes;
  final double? priceEgp;

  const PrescribedItem({
    required this.id,
    required this.tradeName,
    this.arabicName = '',
    this.genericName = '',
    this.form = '',
    required this.dosage,
    this.frequency = 'كل 12 ساعة',
    this.duration = 'لمدة 5 أيام',
    this.timing = 'بعد الأكل',
    this.quantity = '1 علبة',
    this.notes = '',
    this.priceEgp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'tradeName': tradeName,
    'arabicName': arabicName,
    'genericName': genericName,
    'form': form,
    'dosage': dosage,
    'frequency': frequency,
    'duration': duration,
    'timing': timing,
    'quantity': quantity,
    'notes': notes,
    'priceEgp': priceEgp,
  };

  factory PrescribedItem.fromJson(Map<String, dynamic> j) => PrescribedItem(
    id: (j['id'] ?? '').toString(),
    tradeName: (j['tradeName'] ?? '').toString(),
    arabicName: (j['arabicName'] ?? '').toString(),
    genericName: (j['genericName'] ?? '').toString(),
    form: (j['form'] ?? '').toString(),
    dosage: (j['dosage'] ?? '').toString(),
    frequency: (j['frequency'] ?? '').toString(),
    duration: (j['duration'] ?? '').toString(),
    timing: (j['timing'] ?? '').toString(),
    quantity: (j['quantity'] ?? '1 علبة').toString(),
    notes: (j['notes'] ?? '').toString(),
    priceEgp: j['priceEgp'] is num ? (j['priceEgp'] as num).toDouble() : null,
  );
}

/// بيانات المريض والقياسات الحيوية الكاملة + المحرك التحليلي الذكي
class PatientVitals {
  final String name;
  final String age;
  final String gender; // 'MALE' | 'FEMALE'
  final String phone; // رقم هاتف الواتس الأساسي
  final String weightKg;
  final String heightCm;
  final String bloodType; // A+, A-, B+, B-, AB+, AB-, O+, O-
  final String bloodSugarMgDl; // قياس السكر
  final String bloodSugarType; // 'FASTING' صائم | 'POST_MEAL' فاطر | 'RANDOM' عشوائي
  final String bloodPressure; // قياس الضغط (مثل 120/80)
  final String temperatureC;
  // حقول خاصة بالطبيب فقط (Doctor-Only)
  final String medicalHistory; // الأمراض المزمنة
  final String drugAllergies; // حساسية الأدوية
  final String diagnosis; // التشخيص
  final String consultationDate; // موعد الاستشارة القادم YYYY-MM-DD

  const PatientVitals({
    this.name = '',
    this.age = '',
    this.gender = 'MALE',
    this.phone = '',
    this.weightKg = '',
    this.heightCm = '',
    this.bloodType = '',
    this.bloodSugarMgDl = '',
    this.bloodSugarType = 'RANDOM',
    this.bloodPressure = '',
    this.temperatureC = '',
    this.medicalHistory = '',
    this.drugAllergies = '',
    this.diagnosis = '',
    this.consultationDate = '',
  });

  PatientVitals copyWith({
    String? name,
    String? age,
    String? gender,
    String? phone,
    String? weightKg,
    String? heightCm,
    String? bloodType,
    String? bloodSugarMgDl,
    String? bloodSugarType,
    String? bloodPressure,
    String? temperatureC,
    String? medicalHistory,
    String? drugAllergies,
    String? diagnosis,
    String? consultationDate,
  }) {
    return PatientVitals(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      bloodType: bloodType ?? this.bloodType,
      bloodSugarMgDl: bloodSugarMgDl ?? this.bloodSugarMgDl,
      bloodSugarType: bloodSugarType ?? this.bloodSugarType,
      bloodPressure: bloodPressure ?? this.bloodPressure,
      temperatureC: temperatureC ?? this.temperatureC,
      medicalHistory: medicalHistory ?? this.medicalHistory,
      drugAllergies: drugAllergies ?? this.drugAllergies,
      diagnosis: diagnosis ?? this.diagnosis,
      consultationDate: consultationDate ?? this.consultationDate,
    );
  }

  /// حساب مؤشر كتلة الجسم BMI
  double? get bmi {
    final w = double.tryParse(weightKg.trim());
    final h = double.tryParse(heightCm.trim());
    if (w == null || h == null || w <= 2 || h <= 40) return null;
    final hm = h / 100.0;
    return double.parse((w / (hm * hm)).toStringAsFixed(1));
  }

  /// الوزن المثالي الأعلى (عند BMI = 24.9) والوزن المثالي الوسطي (عند BMI = 22)
  double? get idealWeightKg {
    final h = double.tryParse(heightCm.trim());
    if (h == null || h <= 40) return null;
    final hm = h / 100.0;
    return double.parse((22.0 * hm * hm).toStringAsFixed(1));
  }

  /// حساب الوزن الزائد أو الناقص عن النطاق الصحي تلقائياً بالكيلوجرام
  double? get excessWeightKg {
    final w = double.tryParse(weightKg.trim());
    final h = double.tryParse(heightCm.trim());
    if (w == null || h == null || w <= 2 || h <= 40) return null;
    final hm = h / 100.0;
    final maxHealthy = 24.9 * hm * hm;
    final minHealthy = 18.5 * hm * hm;
    if (w > maxHealthy) {
      return double.parse((w - maxHealthy).toStringAsFixed(1));
    } else if (w < minHealthy) {
      return double.parse((w - minHealthy).toStringAsFixed(1)); // سالب = نقص وزن
    }
    return 0.0;
  }

  String get bmiCategoryAr {
    final v = bmi;
    if (v == null) return '';
    if (v < 18.5) return 'نحافة ($v)';
    if (v < 25.0) return 'وزن مثالي ($v)';
    if (v < 30.0) return 'زيادة وزن ($v)';
    if (v < 35.0) return 'سمنة درجة أولى ($v)';
    return 'سمنة مفرطة ($v)';
  }

  /// التحليلات الذكية التلقائية الشاملة بناءً على قياسات المريض
  List<VitalsInsight> get smartClinicalInsights {
    final list = <VitalsInsight>[];

    // 1. تحليل الكتلة والوزن الزائد
    final b = bmi;
    final excess = excessWeightKg;
    final ideal = idealWeightKg;
    if (b != null && excess != null && ideal != null) {
      if (excess > 0) {
        list.add(VitalsInsight(
          category: 'BMI',
          labelAr: 'مؤشر الكتلة: $bmiCategoryAr',
          summaryAr: 'وزن زائد بمقدار +$excess كجم فوق الحد الصحي (الوزن المثالي المقترح: $ideal كجم)',
          severity: b >= 30 ? 'CRITICAL' : 'WARNING',
        ));
      } else if (excess < 0) {
        list.add(VitalsInsight(
          category: 'BMI',
          labelAr: 'مؤشر الكتلة: $bmiCategoryAr',
          summaryAr: 'نقص وزن بمقدار ${excess.abs()} كجم عن الحد الأدنى الصحي (المثالي: $ideal كجم)',
          severity: 'WARNING',
        ));
      } else {
        list.add(VitalsInsight(
          category: 'BMI',
          labelAr: 'مؤشر الكتلة: $bmiCategoryAr',
          summaryAr: 'الوزن داخل النطاق الصحي المثالي تماماً.',
          severity: 'NORMAL',
        ));
      }
    }

    // 2. تحليل ضغط الدم التلقائي
    final bpClean = bloodPressure.trim();
    if (bpClean.contains('/')) {
      final parts = bpClean.split('/');
      final sys = int.tryParse(parts[0].trim());
      final dia = parts.length > 1 ? int.tryParse(parts[1].trim()) : null;
      if (sys != null && dia != null) {
        if (sys >= 160 || dia >= 100) {
          list.add(VitalsInsight(
            category: 'BP',
            labelAr: 'ضغط دم مرتفع جداً ($sys/$dia)',
            summaryAr: 'ارتفاع ضغط درجة ثانية — يُنصح بتجنب المسكنات الرافعة للضغط (NSAIDs) ومراجعة خافضات الضغط.',
            severity: 'CRITICAL',
          ));
        } else if (sys >= 140 || dia >= 90) {
          list.add(VitalsInsight(
            category: 'BP',
            labelAr: 'ارتفاع ضغط درجة أولى ($sys/$dia)',
            summaryAr: 'الضغط أعلى من المعدل الطبيعي؛ يُراعى تقليل الصوديوم ومراقبة القياس.',
            severity: 'WARNING',
          ));
        } else if (sys < 90 || dia < 60) {
          list.add(VitalsInsight(
            category: 'BP',
            labelAr: 'انخفاض ضغط الدم ($sys/$dia)',
            summaryAr: 'ضغط منخفض — يُنصح بالحذر من الأدوية الموسعة للأوعية أو المدرات.',
            severity: 'WARNING',
          ));
        } else {
          list.add(VitalsInsight(
            category: 'BP',
            labelAr: 'ضغط دم طبيعي ($sys/$dia)',
            summaryAr: 'قراءة ضغط الدم مستقرة ضمن المعدل الطبيعي.',
            severity: 'NORMAL',
          ));
        }
      }
    }

    // 3. تحليل قياس السكر التلقائي
    final sugar = int.tryParse(bloodSugarMgDl.trim());
    if (sugar != null && sugar > 0) {
      final typeAr = bloodSugarType == 'FASTING'
          ? 'صائم'
          : (bloodSugarType == 'POST_MEAL' ? 'بعد الأكل' : 'عشوائي');
      if (sugar < 70) {
        list.add(VitalsInsight(
          category: 'SUGAR',
          labelAr: 'هبوط حاد في السكر ($sugar mg/dL)',
          summaryAr: 'قراءة منخفضة تستدعي الانتباه الفوري وتعديل جرعة الإنسولين أو خافضات السكر.',
          severity: 'CRITICAL',
        ));
      } else if ((bloodSugarType == 'FASTING' && sugar >= 126) || sugar >= 200) {
        list.add(VitalsInsight(
          category: 'SUGAR',
          labelAr: 'ارتفاع ملحوظ بالسكر ($sugar $typeAr)',
          summaryAr: 'ارتفاع السكر يتطلب الحذر من الكورتيزون والسكريات المضافة في الشراب.',
          severity: 'CRITICAL',
        ));
      } else if ((bloodSugarType == 'FASTING' && sugar >= 100) || sugar >= 140) {
        list.add(VitalsInsight(
          category: 'SUGAR',
          labelAr: 'ما قبل السكري / ارتفاع طفيف ($sugar $typeAr)',
          summaryAr: 'يُنصح بمتابعة السكر التراكمي HbA1c والالتزام بالحمية.',
          severity: 'WARNING',
        ));
      } else {
        list.add(VitalsInsight(
          category: 'SUGAR',
          labelAr: 'سكر دم طبيعي ($sugar $typeAr)',
          summaryAr: 'مستوى الجلوكوز بالدم ضمن الحدود الآمنة.',
          severity: 'NORMAL',
        ));
      }
    }

    // 4. تنبيه السن (أطفال / كبار السن)
    final ageVal = int.tryParse(age.replaceAll(RegExp(r'[^0-9]'), ''));
    if (ageVal != null) {
      if (ageVal < 12) {
        list.add(VitalsInsight(
          category: 'RISK',
          labelAr: 'مريض أطفال ($ageVal سنة)',
          summaryAr: 'يُراعى حساب الجرعة بدقة حسب الوزن وتجنب الأسبرين والكينولونات.',
          severity: 'WARNING',
        ));
      } else if (ageVal >= 65) {
        list.add(VitalsInsight(
          category: 'RISK',
          labelAr: 'مريض من كبار السن ($ageVal سنة)',
          summaryAr: 'يُفضل مراعاة وظائف الكلى وتجنب التداخلات الدوائية المتعددة.',
          severity: 'WARNING',
        ));
      }
    }

    return list;
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'age': age,
    'gender': gender,
    'phone': phone,
    'weightKg': weightKg,
    'heightCm': heightCm,
    'bloodType': bloodType,
    'bloodSugarMgDl': bloodSugarMgDl,
    'bloodSugarType': bloodSugarType,
    'bloodPressure': bloodPressure,
    'temperatureC': temperatureC,
    'medicalHistory': medicalHistory,
    'drugAllergies': drugAllergies,
    'diagnosis': diagnosis,
    'consultationDate': consultationDate,
  };

  factory PatientVitals.fromJson(Map<String, dynamic> j) => PatientVitals(
    name: (j['name'] ?? '').toString(),
    age: (j['age'] ?? '').toString(),
    gender: (j['gender'] ?? 'MALE').toString(),
    phone: (j['phone'] ?? '').toString(),
    weightKg: (j['weightKg'] ?? '').toString(),
    heightCm: (j['heightCm'] ?? '').toString(),
    bloodType: (j['bloodType'] ?? '').toString(),
    bloodSugarMgDl: (j['bloodSugarMgDl'] ?? '').toString(),
    bloodSugarType: (j['bloodSugarType'] ?? 'RANDOM').toString(),
    bloodPressure: (j['bloodPressure'] ?? '').toString(),
    temperatureC: (j['temperatureC'] ?? '').toString(),
    medicalHistory: (j['medicalHistory'] ?? '').toString(),
    drugAllergies: (j['drugAllergies'] ?? '').toString(),
    diagnosis: (j['diagnosis'] ?? '').toString(),
    consultationDate: (j['consultationDate'] ?? '').toString(),
  );
}

/// سجل حجز الدور في الاستقبال (كشف / إعادة كشف / استشارة طبية)
class ReceptionQueueEntry {
  final String id;
  final int queueNumber;
  final String branchId;
  final String visitType; // 'EXAM' كشف | 'RE_EXAM' إعادة كشف | 'CONSULTATION' استشارة طبية
  final String status; // 'WAITING' | 'IN_PROGRESS' | 'DONE' | 'DEFERRED'
  final double feeEgp;
  final PatientVitals patient;
  final DateTime createdAt;
  final String? assignedDoctorId;
  final SavedPrescription? prescription;

  const ReceptionQueueEntry({
    required this.id,
    required this.queueNumber,
    this.branchId = 'main',
    this.visitType = 'EXAM',
    this.status = 'WAITING',
    this.feeEgp = 200,
    required this.patient,
    required this.createdAt,
    this.assignedDoctorId,
    this.prescription,
  });

  String get visitTypeAr {
    switch (visitType) {
      case 'RE_EXAM':
        return 'إعادة كشف';
      case 'CONSULTATION':
        return 'استشارة';
      default:
        return 'كشف جديد';
    }
  }

  String get statusAr {
    switch (status) {
      case 'IN_PROGRESS':
        return 'جاري الكشف';
      case 'DONE':
        return 'تم الكشف';
      case 'DEFERRED':
        return 'مؤجل';
      default:
        return 'في الانتظار';
    }
  }

  ReceptionQueueEntry copyWith({
    String? status,
    double? feeEgp,
    PatientVitals? patient,
    String? visitType,
    SavedPrescription? prescription,
  }) {
    return ReceptionQueueEntry(
      id: id,
      queueNumber: queueNumber,
      branchId: branchId,
      visitType: visitType ?? this.visitType,
      status: status ?? this.status,
      feeEgp: feeEgp ?? this.feeEgp,
      patient: patient ?? this.patient,
      createdAt: createdAt,
      assignedDoctorId: assignedDoctorId,
      prescription: prescription ?? this.prescription,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'queueNumber': queueNumber,
    'branchId': branchId,
    'visitType': visitType,
    'status': status,
    'feeEgp': feeEgp,
    'patient': patient.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'assignedDoctorId': assignedDoctorId,
    if (prescription != null) 'prescription': prescription!.toJson(),
  };

  factory ReceptionQueueEntry.fromJson(Map<String, dynamic> j) {
    SavedPrescription? parsedRx;
    final rawRx = j['prescription'] ?? j['prescriptionJson'];
    if (rawRx is Map) {
      try {
        parsedRx = SavedPrescription.fromJson(Map<String, dynamic>.from(rawRx));
      } catch (_) {}
    }
    return ReceptionQueueEntry(
      id: (j['id'] ?? '').toString(),
      queueNumber: (j['queueNumber'] as num?)?.toInt() ?? 1,
      branchId: (j['branchId'] ?? 'main').toString(),
      visitType: (j['visitType'] ?? 'EXAM').toString(),
      status: (j['status'] ?? 'WAITING').toString(),
      feeEgp: (j['feeEgp'] as num?)?.toDouble() ?? 0,
      patient: PatientVitals.fromJson(
        Map<String, dynamic>.from((j['patient'] ?? j['patientJson'] ?? {}) as Map),
      ),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ?? DateTime.now(),
      assignedDoctorId: j['assignedDoctorId']?.toString(),
      prescription: parsedRx,
    );
  }
}

/// بروتوكول روشتة سريعة (One-Tap Clinical Protocol)
class ClinicalProtocol {
  final String id;
  final String titleAr;
  final String specialty;
  final String diagnosisHint;
  final List<PrescribedItem> items;

  const ClinicalProtocol({
    required this.id,
    required this.titleAr,
    required this.specialty,
    this.diagnosisHint = '',
    required this.items,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'titleAr': titleAr,
    'specialty': specialty,
    'diagnosisHint': diagnosisHint,
    'items': items.map((e) => e.toJson()).toList(),
  };

  factory ClinicalProtocol.fromJson(Map<String, dynamic> j) => ClinicalProtocol(
    id: (j['id'] ?? '').toString(),
    titleAr: (j['titleAr'] ?? '').toString(),
    specialty: (j['specialty'] ?? 'عام').toString(),
    diagnosisHint: (j['diagnosisHint'] ?? '').toString(),
    items: ((j['items'] as List?) ?? [])
        .map((e) => PrescribedItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

/// ملف مستخدم منفصل (طبيب / موظف استقبال / طبيب مساعد) لدعم المراكز الطبية الكبرى
class ClinicStaffProfile {
  final String id;
  final String fullName;
  final String role; // 'DOCTOR' | 'RECEPTIONIST' | 'ASSISTANT'
  final String specialty;
  final String branchId;
  final String pinCode;

  const ClinicStaffProfile({
    required this.id,
    required this.fullName,
    required this.role,
    this.specialty = 'الباطنة العامة والجهاز الهضمي',
    this.branchId = 'main',
    this.pinCode = '0000',
  });

  String get roleAr {
    switch (role) {
      case 'RECEPTIONIST':
        return 'موظف استقبال';
      case 'ASSISTANT':
        return 'طبيب مساعد';
      default:
        return 'الطبيب / مدير العيادة';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'role': role,
    'specialty': specialty,
    'branchId': branchId,
    'pinCode': pinCode,
  };

  factory ClinicStaffProfile.fromJson(Map<String, dynamic> j) => ClinicStaffProfile(
    id: (j['id'] ?? 'doc_1').toString(),
    fullName: (j['fullName'] ?? 'الطبيب الرئيسي').toString(),
    role: (j['role'] ?? 'DOCTOR').toString(),
    specialty: (j['specialty'] ?? 'الباطنة العامة').toString(),
    branchId: (j['branchId'] ?? 'main').toString(),
    pinCode: (j['pinCode'] ?? '0000').toString(),
  );
}

class SavedPrescription {
  final String id;
  final DateTime createdAt;
  final PatientVitals patient;
  final List<PrescribedItem> items;
  final String generalNotes;
  final String branchId;
  final String doctorId;
  final bool isArchived;
  final int? archivedYear;
  final bool syncedToCloud;

  const SavedPrescription({
    required this.id,
    required this.createdAt,
    required this.patient,
    required this.items,
    this.generalNotes = '',
    this.branchId = 'main',
    this.doctorId = 'doc_1',
    this.isArchived = false,
    this.archivedYear,
    this.syncedToCloud = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'patient': patient.toJson(),
    'items': items.map((e) => e.toJson()).toList(),
    'generalNotes': generalNotes,
    'branchId': branchId,
    'doctorId': doctorId,
    'isArchived': isArchived,
    'archivedYear': archivedYear,
    'syncedToCloud': syncedToCloud,
  };

  factory SavedPrescription.fromJson(Map<String, dynamic> j) => SavedPrescription(
    id: (j['id'] ?? '').toString(),
    createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ?? DateTime.now(),
    patient: PatientVitals.fromJson((j['patient'] as Map<String, dynamic>?) ?? {}),
    items: ((j['items'] as List?) ?? [])
        .map((e) => PrescribedItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    generalNotes: (j['generalNotes'] ?? '').toString(),
    branchId: (j['branchId'] ?? 'main').toString(),
    doctorId: (j['doctorId'] ?? 'doc_1').toString(),
    isArchived: j['isArchived'] == true,
    archivedYear: j['archivedYear'] is int ? j['archivedYear'] as int : null,
    syncedToCloud: j['syncedToCloud'] == true,
  );
}

class ClinicBranch {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String workingHours;
  final bool isDefault;

  const ClinicBranch({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    this.workingHours = 'يومياً من 5 م إلى 10 م عدا الجمعة',
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'phone': phone,
    'workingHours': workingHours,
    'isDefault': isDefault,
  };

  factory ClinicBranch.fromJson(Map<String, dynamic> j) => ClinicBranch(
    id: (j['id'] ?? 'main').toString(),
    name: (j['name'] ?? 'الفرع الرئيسي').toString(),
    address: (j['address'] ?? '').toString(),
    phone: (j['phone'] ?? '').toString(),
    workingHours: (j['workingHours'] ?? '').toString(),
    isDefault: j['isDefault'] == true,
  );
}

class ClinicIdentitySettings {
  final String clinicNameAr;
  final String clinicNameEn;
  final String doctorNameAr;
  final String doctorTitleAr;
  final String specialtyAr;
  final String syndicateId;
  final String phone;
  final String address;
  final String workingHours;
  final String footerNotes;
  final String? logoBase64;
  final String primaryColorHex;
  final String fontFamily;
  final String paperSize; // 'A5' | 'A6' | 'A4' | 'B5'
  final String templateId; // 10 templates
  final bool showHeader;
  final bool showFooter;
  final bool showWatermark;
  final bool showQrCode;
  final bool biometricLockEnabled;
  final int biometricTimeoutSeconds;
  final bool soloClinicMode; // وضع العيادة الصغيرة بدون موظف استقبال
  final double defaultExamFee;
  final double defaultReExamFee;
  final double defaultConsultationFee;
  final String clinicPin;
  final String clinicSubtitleAr;
  final Map<String, bool> visiblePatientFields;

  const ClinicIdentitySettings({
    this.clinicNameAr = '',
    this.clinicNameEn = '',
    this.doctorNameAr = '',
    this.doctorTitleAr = '',
    this.specialtyAr = 'الباطنة العامة والجهاز الهضمي',
    this.syndicateId = '',
    this.phone = '',
    this.address = '',
    this.workingHours = '',
    this.footerNotes = '',
    this.clinicSubtitleAr = '',
    this.logoBase64,
    this.primaryColorHex = '#10B981',
    this.fontFamily = 'Cairo',
    this.paperSize = 'A5',
    this.templateId = 'classic',
    this.showHeader = true,
    this.showFooter = true,
    this.showWatermark = true,
    this.showQrCode = true,
    this.biometricLockEnabled = false,
    this.biometricTimeoutSeconds = 120,
    this.soloClinicMode = false,
    this.defaultExamFee = 250,
    this.defaultReExamFee = 100,
    this.defaultConsultationFee = 0,
    this.clinicPin = '',
    this.visiblePatientFields = const {
      'age': true,
      'gender': true,
      'phone': true,
      'weight': true,
      'height': true,
      'bloodType': true,
      'bloodSugar': true,
      'bloodPressure': true,
      'medicalHistory': true,
      'drugAllergies': true,
      'diagnosis': true,
      'consultationDate': true,
    },
  });

  ClinicIdentitySettings copyWith({
    String? clinicNameAr,
    String? clinicNameEn,
    String? doctorNameAr,
    String? doctorTitleAr,
    String? specialtyAr,
    String? syndicateId,
    String? phone,
    String? address,
    String? workingHours,
    String? footerNotes,
    String? clinicSubtitleAr,
    String? logoBase64,
    bool clearLogo = false,
    String? primaryColorHex,
    String? paperSize,
    String? templateId,
    bool? showHeader,
    bool? showFooter,
    bool? showWatermark,
    bool? showQrCode,
    bool? biometricLockEnabled,
    int? biometricTimeoutSeconds,
    bool? soloClinicMode,
    double? defaultExamFee,
    double? defaultReExamFee,
    double? defaultConsultationFee,
    String? clinicPin,
  }) {
    return ClinicIdentitySettings(
      clinicNameAr: clinicNameAr ?? this.clinicNameAr,
      clinicNameEn: clinicNameEn ?? this.clinicNameEn,
      doctorNameAr: doctorNameAr ?? this.doctorNameAr,
      doctorTitleAr: doctorTitleAr ?? this.doctorTitleAr,
      specialtyAr: specialtyAr ?? this.specialtyAr,
      syndicateId: syndicateId ?? this.syndicateId,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      workingHours: workingHours ?? this.workingHours,
      footerNotes: footerNotes ?? this.footerNotes,
      clinicSubtitleAr: clinicSubtitleAr ?? this.clinicSubtitleAr,
      logoBase64: clearLogo ? null : (logoBase64 ?? this.logoBase64),
      primaryColorHex: primaryColorHex ?? this.primaryColorHex,
      fontFamily: fontFamily,
      paperSize: paperSize ?? this.paperSize,
      templateId: templateId ?? this.templateId,
      showHeader: showHeader ?? this.showHeader,
      showFooter: showFooter ?? this.showFooter,
      showWatermark: showWatermark ?? this.showWatermark,
      showQrCode: showQrCode ?? this.showQrCode,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      biometricTimeoutSeconds: biometricTimeoutSeconds ?? this.biometricTimeoutSeconds,
      soloClinicMode: soloClinicMode ?? this.soloClinicMode,
      defaultExamFee: defaultExamFee ?? this.defaultExamFee,
      defaultReExamFee: defaultReExamFee ?? this.defaultReExamFee,
      defaultConsultationFee: defaultConsultationFee ?? this.defaultConsultationFee,
      clinicPin: clinicPin ?? this.clinicPin,
      visiblePatientFields: visiblePatientFields,
    );
  }

  Map<String, dynamic> toJson() => {
    'clinicNameAr': clinicNameAr,
    'clinicNameEn': clinicNameEn,
    'doctorNameAr': doctorNameAr,
    'doctorTitleAr': doctorTitleAr,
    'specialtyAr': specialtyAr,
    'syndicateId': syndicateId,
    'phone': phone,
    'address': address,
    'workingHours': workingHours,
    'footerNotes': footerNotes,
    'clinicSubtitleAr': clinicSubtitleAr,
    'logoBase64': logoBase64,
    'primaryColorHex': primaryColorHex,
    'fontFamily': fontFamily,
    'paperSize': paperSize,
    'templateId': templateId,
    'showHeader': showHeader,
    'showFooter': showFooter,
    'showWatermark': showWatermark,
    'showQrCode': showQrCode,
    'biometricLockEnabled': biometricLockEnabled,
    'biometricTimeoutSeconds': biometricTimeoutSeconds,
    'soloClinicMode': soloClinicMode,
    'defaultExamFee': defaultExamFee,
    'defaultReExamFee': defaultReExamFee,
    'defaultConsultationFee': defaultConsultationFee,
    'clinicPin': clinicPin,
    'visiblePatientFields': visiblePatientFields,
  };

  factory ClinicIdentitySettings.fromJson(Map<String, dynamic> j) {
    final rawFields = j['visiblePatientFields'];
    final parsedFields = <String, bool>{
      'age': true,
      'gender': true,
      'phone': true,
      'weight': true,
      'height': true,
      'bloodType': true,
      'bloodSugar': true,
      'bloodPressure': true,
      'medicalHistory': true,
      'drugAllergies': true,
      'diagnosis': true,
      'consultationDate': true,
    };
    if (rawFields is Map) {
      rawFields.forEach((k, v) => parsedFields[k.toString()] = v == true);
    }
    return ClinicIdentitySettings(
      clinicNameAr: (j['clinicNameAr'] ?? '').toString(),
      clinicNameEn: (j['clinicNameEn'] ?? '').toString(),
      doctorNameAr: (j['doctorNameAr'] ?? '').toString(),
      doctorTitleAr: (j['doctorTitleAr'] ?? '').toString(),
      specialtyAr: (j['specialtyAr'] ?? 'الباطنة العامة والجهاز الهضمي').toString(),
      syndicateId: (j['syndicateId'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      workingHours: (j['workingHours'] ?? '').toString(),
      footerNotes: (j['footerNotes'] ?? '').toString(),
      clinicSubtitleAr: (j['clinicSubtitleAr'] ?? '').toString(),
      logoBase64: j['logoBase64']?.toString(),
      primaryColorHex: (j['primaryColorHex'] ?? '#10B981').toString(),
      fontFamily: (j['fontFamily'] ?? 'Cairo').toString(),
      paperSize: (j['paperSize'] ?? 'A5').toString(),
      templateId: (j['templateId'] ?? 'classic').toString(),
      showHeader: j['showHeader'] != false,
      showFooter: j['showFooter'] != false,
      showWatermark: j['showWatermark'] != false,
      showQrCode: j['showQrCode'] != false,
      biometricLockEnabled: j['biometricLockEnabled'] == true,
      biometricTimeoutSeconds: (j['biometricTimeoutSeconds'] as num?)?.toInt() ?? 120,
      soloClinicMode: j['soloClinicMode'] == true,
      defaultExamFee: (j['defaultExamFee'] as num?)?.toDouble() ?? 250,
      defaultReExamFee: (j['defaultReExamFee'] as num?)?.toDouble() ?? 100,
      defaultConsultationFee: (j['defaultConsultationFee'] as num?)?.toDouble() ?? 0,
      clinicPin: (j['clinicPin'] ?? '').toString(),
      visiblePatientFields: parsedFields,
    );
  }
}
