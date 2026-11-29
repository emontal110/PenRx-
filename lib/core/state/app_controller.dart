import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../security/device_security_service.dart';
import '../services/clinical_interaction_checker.dart';
import '../services/drug_search_engine.dart';
import '../services/local_prescription_store.dart';

/// المدير المركزي الموحد لحالة PenRX+ v2.1 (الاستقبال + الروشتة + الذكاء الاصطناعي + الفروع + المستخدمين + الاشتراكات)
class AppController extends ChangeNotifier {
  static const String _kSettingsKey = 'penrx_v2_clinic_settings';
  static const String _kBranchesKey = 'penrx_v2_clinic_branches';
  static const String _kPrescriptionsKey = 'penrx_v2_prescriptions';
  static const String _kCustomDrugsKey = 'penrx_v2_custom_drugs';
  static const String _kSubStateKey = 'penrx_v2_subscription_state';
  static const String _kThemeModeKey = 'penrx_v2_theme_mode';
  static const String _kDeviceRoleKey = 'penrx_v2_device_role';
  static const String _kAssignedBranchKey = 'penrx_v2_assigned_branch';
  static const String _kQueueKey = 'penrx_v2_reception_queue';
  static const String _kProtocolsKey = 'penrx_v2_clinical_protocols';
  static const String _kStaffProfilesKey = 'penrx_v2_staff_profiles';
  static const String _kActiveStaffIdKey = 'penrx_v2_active_staff_id';

  bool isInitialized = false;
  bool isLockedByBiometrics = false;
  bool isClockTampered = false;
  int currentTabIndex = 0;
  ThemeMode themeMode = ThemeMode.dark;
  bool get isDarkMode => themeMode == ThemeMode.dark;

  // بيانات الاشتراك المبسطة
  String deviceId = 'PRX-LOADING';
  String subscriptionStatus =
      'TRIAL'; // 'TRIAL' | 'ACTIVE' | 'PENDING' | 'EXPIRED'
  String subscriptionPlanId = 'trial';
  String subscriptionPlanName = 'الفترة التجريبية المجانية';
  DateTime subscriptionExpiresAt = DateTime.now().add(const Duration(days: 30));
  int daysRemaining = 30;
  List<String> linkedDevices = [];
  String deviceToken = '';
  String deviceRole = 'DOCTOR_OWNER'; // DOCTOR_OWNER | DOCTOR_BRANCH | RECEPTION
  String assignedBranchId = 'ALL'; // ALL | main | branch_2 | branch_3
  bool _isSyncingQueue = false;

  bool get isReceptionDevice => deviceRole == 'RECEPTION';
  bool get isBranchDoctor => deviceRole == 'DOCTOR_BRANCH';
  bool get isOwnerDoctor => deviceRole == 'DOCTOR_OWNER';

  ClinicIdentitySettings settings = const ClinicIdentitySettings();
  List<ClinicBranch> branches = const [
    ClinicBranch(
      id: 'main',
      name: 'الفرع الرئيسي',
      address: '',
      phone: '',
      isDefault: true,
    ),
  ];
  String activeBranchId = 'main';

  // المستخدمون المنفصلون (الطبيب / موظف الاستقبال / طبيب مساعد)
  List<ClinicStaffProfile> staffProfiles = const [
    ClinicStaffProfile(
      id: 'doc_1',
      fullName: 'الطبيب',
      role: 'DOCTOR',
      specialty: '',
      branchId: 'main',
    ),
    ClinicStaffProfile(
      id: 'rec_1',
      fullName: 'الاستقبال',
      role: 'RECEPTIONIST',
      specialty: 'الاستقبال',
      branchId: 'main',
    ),
  ];
  String activeStaffId = 'doc_1';

  ClinicStaffProfile get activeStaff => staffProfiles.firstWhere(
        (s) => s.id == activeStaffId,
        orElse: () => staffProfiles.first,
      );

  bool get isDoctorRole =>
      activeStaff.role == 'DOCTOR' ||
      activeStaff.role == 'ASSISTANT' ||
      settings.soloClinicMode;
  bool get isReceptionistRole =>
      activeStaff.role == 'RECEPTIONIST' && !settings.soloClinicMode;

  // طابور الاستقبال وحجز الدور
  List<ReceptionQueueEntry> queueEntries = [];
  String? activeQueueEntryId;
  Timer? _queueSyncTimer;

  // السجل والأدوية والبروتوكولات
  List<SavedPrescription> prescriptions = [];
  List<DrugEntity> customDrugs = [];
  List<ClinicalProtocol> clinicalProtocols = [];

  // مسودة الروشتة الحالية + تنبيهات الذكاء الاصطناعي
  PatientVitals draftPatient = const PatientVitals();
  List<PrescribedItem> draftItems = [];
  String draftGeneralNotes = '';
  List<ClinicalInteractionAlert> liveInteractionAlerts = [];
  bool isCheckingAiInteractions = false;

  Future<void> initializeApp() async {
    final prefs = await SharedPreferences.getInstance();

    final savedTheme = prefs.getString(_kThemeModeKey) ?? 'dark';
    themeMode = savedTheme == 'light' ? ThemeMode.light : ThemeMode.dark;

    deviceId = await DeviceSecurityService.getHardwareDeviceId();
    isClockTampered = await DeviceSecurityService.detectSystemClockTampering();

    final rawSettings = prefs.getString(_kSettingsKey);
    if (rawSettings != null) {
      try {
        settings = ClinicIdentitySettings.fromJson(jsonDecode(rawSettings));
      } catch (_) {}
    }

    final rawBranches = prefs.getString(_kBranchesKey);
    if (rawBranches != null) {
      try {
        final list = jsonDecode(rawBranches) as List;
        branches = list
            .map((e) => ClinicBranch.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }
    activeBranchId = branches
        .firstWhere((b) => b.isDefault, orElse: () => branches.first)
        .id;

    final rawStaff = prefs.getString(_kStaffProfilesKey);
    if (rawStaff != null) {
      try {
        final list = jsonDecode(rawStaff) as List;
        if (list.isNotEmpty) {
          staffProfiles = list
              .map((e) =>
                  ClinicStaffProfile.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}
    }
    activeStaffId =
        prefs.getString(_kActiveStaffIdKey) ?? staffProfiles.first.id;

    prescriptions = await LocalPrescriptionStore.instance.loadAll(prefs);

    final rawCustomDrugs = prefs.getString(_kCustomDrugsKey);
    if (rawCustomDrugs != null) {
      try {
        final list = jsonDecode(rawCustomDrugs) as List;
        customDrugs = list
            .map((e) => DrugEntity.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }

    final rawQueue = prefs.getString(_kQueueKey);
    if (rawQueue != null) {
      try {
        final list = jsonDecode(rawQueue) as List;
        queueEntries = list
            .map((e) =>
                ReceptionQueueEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }

    final rawProtocols = prefs.getString(_kProtocolsKey);
    if (rawProtocols != null) {
      try {
        final list = jsonDecode(rawProtocols) as List;
        clinicalProtocols = list
            .map((e) => ClinicalProtocol.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {}
    }

    await DrugSearchEngine.instance
        .ensureInitialized(customClinicDrugs: customDrugs);

    if (settings.biometricLockEnabled) {
      isLockedByBiometrics = true;
    }

    linkedDevices = [deviceId];
    await _loadAndVerifySubscription(prefs);
    await syncQueueFromCloud();

    // مزامنة تلقائية خفيفة كل 20 ثانية لربط الاستقبال على الكمبيوتر مع الطبيب على الهاتف
    _queueSyncTimer?.cancel();
    _queueSyncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      syncQueueFromCloud();
    });

    isInitialized = true;
    notifyListeners();
  }

  Future<void> _loadAndVerifySubscription(SharedPreferences prefs) async {
    final rawSub = prefs.getString(_kSubStateKey);
    if (rawSub != null) {
      try {
        final map = jsonDecode(rawSub) as Map<String, dynamic>;
        subscriptionStatus = (map['status'] ?? 'TRIAL').toString();
        subscriptionPlanId = (map['planId'] ?? 'trial').toString();
        subscriptionPlanName = (map['planName'] ??
                AppConfig.plans[subscriptionPlanId]?.nameAr ??
                'الفترة التجريبية المجانية')
            .toString();
        daysRemaining = (map['daysRemaining'] as num?)?.toInt() ?? 30;
        if (map['expiresAt'] != null) {
          subscriptionExpiresAt =
              DateTime.tryParse(map['expiresAt'].toString()) ??
                  DateTime.now().add(Duration(days: daysRemaining));
        }
      } catch (_) {}
    } else {
      final exp = DateTime.now().add(const Duration(days: 30));
      subscriptionExpiresAt = exp;
      await prefs.setString(
        _kSubStateKey,
        jsonEncode({
          'status': 'TRIAL',
          'planId': 'trial',
          'planName': 'الفترة التجريبية المجانية',
          'daysRemaining': 30,
          'expiresAt': exp.toIso8601String(),
        }),
      );
    }

    deviceToken = prefs.getString('penrx_device_token') ?? '';
    deviceRole = prefs.getString(_kDeviceRoleKey) ?? 'DOCTOR_OWNER';
    assignedBranchId = prefs.getString(_kAssignedBranchKey) ?? 'ALL';
    if (assignedBranchId != 'ALL' && assignedBranchId.isNotEmpty) {
      activeBranchId = assignedBranchId;
    }
    try {
      final verifyUri =
          Uri.parse('${AppConfig.cloudBaseUrl}/api/system/verify').replace(
        queryParameters: {'machineId': deviceId},
      );
      final res = await http.get(verifyUri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map<String, dynamic>) {
          if (data['token'] != null && data['token'].toString().isNotEmpty) {
            deviceToken = data['token'].toString();
            await prefs.setString('penrx_device_token', deviceToken);
          }
          if (data['deviceRole'] != null && data['deviceRole'].toString().isNotEmpty) {
            deviceRole = data['deviceRole'].toString();
            await prefs.setString(_kDeviceRoleKey, deviceRole);
          }
          if (data['assignedBranchId'] != null && data['assignedBranchId'].toString().isNotEmpty) {
            assignedBranchId = data['assignedBranchId'].toString();
            await prefs.setString(_kAssignedBranchKey, assignedBranchId);
            if (assignedBranchId != 'ALL') {
              activeBranchId = assignedBranchId;
            }
          }
          if (data['subscription'] is Map) {
            final sub = data['subscription'] as Map<String, dynamic>;
            subscriptionStatus =
                (sub['status'] ?? subscriptionStatus).toString();
            subscriptionPlanId =
                (sub['planId'] ?? subscriptionPlanId).toString();
            subscriptionPlanName = (sub['planName'] ??
                    AppConfig.plans[subscriptionPlanId]?.nameAr ??
                    subscriptionPlanName)
                .toString();
            if (sub['expiresAt'] != null) {
              subscriptionExpiresAt =
                  DateTime.tryParse(sub['expiresAt'].toString()) ??
                      subscriptionExpiresAt;
            }
            if (data['daysRemaining'] is num) {
              daysRemaining = (data['daysRemaining'] as num).toInt();
            } else if (sub['daysRemaining'] is num) {
              daysRemaining = (sub['daysRemaining'] as num).toInt();
            } else {
              final diff =
                  subscriptionExpiresAt.difference(DateTime.now()).inDays;
              daysRemaining = diff < 0 ? 0 : diff;
            }
            final devicesList = sub['allowedMachineIds'] ?? sub['deviceIds'];
            if (devicesList is List) {
              linkedDevices = devicesList.map((e) => e.toString()).toList();
            }
            await prefs.setString(
              _kSubStateKey,
              jsonEncode({
                'status': subscriptionStatus,
                'planId': subscriptionPlanId,
                'planName': subscriptionPlanName,
                'daysRemaining': daysRemaining,
                'expiresAt': subscriptionExpiresAt.toIso8601String(),
              }),
            );
          }
        }
      }
    } catch (_) {}
  }

  Future<void> toggleThemeMode() async {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _kThemeModeKey, themeMode == ThemeMode.light ? 'light' : 'dark');
    notifyListeners();
  }

  void setTabIndex(int index) {
    currentTabIndex = index;
    notifyListeners();
  }

  void unlockApp() {
    isLockedByBiometrics = false;
    notifyListeners();
  }

  Future<void> switchActiveStaff(String staffId) async {
    activeStaffId = staffId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kActiveStaffIdKey, staffId);
    notifyListeners();
  }

  Future<void> addStaffProfile(ClinicStaffProfile profile) async {
    staffProfiles = [...staffProfiles, profile];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kStaffProfilesKey,
        jsonEncode(staffProfiles.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> updateSettings(ClinicIdentitySettings newSettings) async {
    settings = newSettings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettingsKey, jsonEncode(settings.toJson()));
    notifyListeners();
  }

  Future<void> updateBranches(List<ClinicBranch> newBranches) async {
    branches = newBranches;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _kBranchesKey, jsonEncode(branches.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> addCustomClinicDrug(DrugEntity drug) async {
    customDrugs = [drug, ...customDrugs];
    DrugSearchEngine.instance.registerCustomDrug(drug);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCustomDrugsKey,
        jsonEncode(customDrugs.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  // ===== إدارة طابور الاستقبال وحجز الدور (Reception Queue + Daily Cashbox + Harmony) =====
  List<ReceptionQueueEntry> get todayQueue {
    final now = DateTime.now();
    return queueEntries
        .where((q) =>
            q.branchId == activeBranchId &&
            q.createdAt.year == now.year &&
            q.createdAt.month == now.month &&
            q.createdAt.day == now.day)
        .toList()
      ..sort((a, b) => a.queueNumber.compareTo(b.queueNumber));
  }

  double get todayCashboxTotal =>
      todayQueue.fold(0.0, (sum, q) => sum + q.feeEgp);

  ReceptionQueueEntry? get currentActivePatientInQueue {
    final inProg = todayQueue.where((q) => q.status == 'IN_PROGRESS');
    if (inProg.isNotEmpty) return inProg.first;
    final waiting = todayQueue.where((q) => q.status == 'WAITING');
    if (waiting.isNotEmpty) return waiting.first;
    return null;
  }

  Future<ReceptionQueueEntry> registerPatientInQueue({
    required PatientVitals patient,
    required String visitType,
    required double feeEgp,
  }) async {
    final nextNum = todayQueue.isEmpty
        ? 1
        : (todayQueue
                .map((e) => e.queueNumber)
                .reduce((a, b) => a > b ? a : b) +
            1);
    final entry = ReceptionQueueEntry(
      id: 'Q-${DateTime.now().millisecondsSinceEpoch}',
      queueNumber: nextNum,
      branchId: activeBranchId,
      visitType: visitType,
      status: 'WAITING',
      feeEgp: feeEgp,
      patient: patient,
      createdAt: DateTime.now(),
    );
    queueEntries = [...queueEntries, entry];
    await _persistQueueAndPushCloud(entry);
    notifyListeners();
    return entry;
  }

  Future<void> callPatientToDoctorRoom(ReceptionQueueEntry entry) async {
    queueEntries = queueEntries.map((q) {
      if (q.id == entry.id) return q.copyWith(status: 'IN_PROGRESS');
      if (q.status == 'IN_PROGRESS') return q.copyWith(status: 'WAITING');
      return q;
    }).toList();
    activeQueueEntryId = entry.id;
    draftPatient = entry.patient;
    draftItems = [];
    draftGeneralNotes = '';
    liveInteractionAlerts = [];
    await _persistQueueAndPushCloud(entry.copyWith(status: 'IN_PROGRESS'));
    // الانتقال السلس مباشرة لصفحة الروشتة للطبيب
    currentTabIndex = settings.soloClinicMode ? 1 : 2;
    notifyListeners();
  }

  Future<void> updateQueueStatus(
    String id,
    String newStatus, {
    SavedPrescription? prescription,
  }) async {
    ReceptionQueueEntry? updated;
    queueEntries = queueEntries.map((q) {
      if (q.id == id) {
        updated = q.copyWith(status: newStatus, prescription: prescription);
        return updated!;
      }
      return q;
    }).toList();
    if (updated != null) {
      await _persistQueueAndPushCloud(updated!);
    }
    notifyListeners();
  }

  /// إيجاد الروشتة الصادرة لمريض في طابور الاستقبال (للطباعة والمشاركة الفورية من الاستقبال)
  SavedPrescription? findPrescriptionForQueueEntry(ReceptionQueueEntry entry) {
    if (entry.prescription != null) return entry.prescription;
    final targetName = entry.patient.name.trim().toLowerCase();
    if (targetName.isEmpty) return null;
    for (final rx in prescriptions) {
      if (rx.patient.name.trim().toLowerCase() == targetName &&
          rx.createdAt.year == entry.createdAt.year &&
          rx.createdAt.month == entry.createdAt.month &&
          rx.createdAt.day == entry.createdAt.day) {
        return rx;
      }
    }
    return null;
  }

  Future<void> _persistQueueAndPushCloud(ReceptionQueueEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _kQueueKey, jsonEncode(queueEntries.map((e) => e.toJson()).toList()));
    try {
      await http
          .post(
            Uri.parse('${AppConfig.cloudBaseUrl}/api/reception/queue'),
            headers: {
              'Content-Type': 'application/json',
              if (deviceToken.isNotEmpty) 'X-Device-Token': deviceToken,
            },
            body: jsonEncode({
              ...entry.toJson(),
              'clinicDeviceId': deviceId,
            }),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<void> syncQueueFromCloud() async {
    if (deviceId == 'PRX-LOADING') return;
    try {
      final uri =
          Uri.parse('${AppConfig.cloudBaseUrl}/api/reception/queue').replace(
        queryParameters: {
          'clinicDeviceId': deviceId,
          'branchId': activeBranchId
        },
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['queue'] as List?) ?? [];
        if (list.isNotEmpty) {
          final remote = list
              .map((e) =>
                  ReceptionQueueEntry.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          final byId = {for (final q in queueEntries) q.id: q};
          for (final r in remote) {
            byId[r.id] = r;
          }
          queueEntries = byId.values.toList();
          notifyListeners();
        }
      }
    } catch (_) {
    } finally {
      _isSyncingQueue = false;
    }
  }

  // ===== إدارة الروشتة وفحص التداخلات بالذكاء الاصطناعي =====
  void updateDraftPatient(PatientVitals patient) {
    draftPatient = patient;
    _triggerInteractionAnalysis();
    notifyListeners();
  }

  void addDraftItem(PrescribedItem item) {
    draftItems = [...draftItems, item];
    _triggerInteractionAnalysis();
    notifyListeners();
  }

  void removeDraftItem(String id) {
    draftItems = draftItems.where((e) => e.id != id).toList();
    _triggerInteractionAnalysis();
    notifyListeners();
  }

  void applyClinicalProtocol(ClinicalProtocol protocol) {
    for (final it in protocol.items) {
      draftItems = [
        ...draftItems,
        PrescribedItem(
          id: 'ITEM-${DateTime.now().microsecondsSinceEpoch}-${it.tradeName.hashCode}',
          tradeName: it.tradeName,
          arabicName: it.arabicName,
          genericName: it.genericName,
          form: it.form,
          dosage: it.dosage,
          frequency: it.frequency,
          duration: it.duration,
          timing: it.timing,
          quantity: it.quantity,
          notes: it.notes,
        ),
      ];
    }
    if (draftPatient.diagnosis.isEmpty && protocol.diagnosisHint.isNotEmpty) {
      draftPatient = draftPatient.copyWith(diagnosis: protocol.diagnosisHint);
    }
    _triggerInteractionAnalysis();
    notifyListeners();
  }

  Future<void> saveDraftAsProtocol(String titleAr) async {
    if (draftItems.isEmpty || titleAr.trim().isEmpty) return;
    final proto = ClinicalProtocol(
      id: 'PROTO-${DateTime.now().millisecondsSinceEpoch}',
      titleAr: titleAr.trim(),
      specialty: settings.specialtyAr,
      diagnosisHint: draftPatient.diagnosis,
      items: List<PrescribedItem>.from(draftItems),
    );
    clinicalProtocols = [proto, ...clinicalProtocols];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProtocolsKey,
        jsonEncode(clinicalProtocols.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> renameClinicalProtocol(String id, String newTitle) async {
    if (newTitle.trim().isEmpty) return;
    clinicalProtocols = clinicalProtocols.map((p) {
      if (p.id != id) return p;
      return ClinicalProtocol(
        id: p.id,
        titleAr: newTitle.trim(),
        specialty: p.specialty,
        diagnosisHint: p.diagnosisHint,
        items: p.items,
      );
    }).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProtocolsKey,
        jsonEncode(clinicalProtocols.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> deleteClinicalProtocol(String id) async {
    clinicalProtocols = clinicalProtocols.where((p) => p.id != id).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProtocolsKey,
        jsonEncode(clinicalProtocols.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> _triggerInteractionAnalysis() async {
    // 1. فحص فوري أوفلاين
    liveInteractionAlerts = ClinicalInteractionChecker.analyzeLocal(
      items: draftItems,
      patient: draftPatient,
    );
    notifyListeners();

    // 2. فحص عميق بالذكاء الاصطناعي عبر API إذا كان هناك دوائين أو أكثر
    if (draftItems.length >= 2) {
      isCheckingAiInteractions = true;
      notifyListeners();
      final aiMerged = await ClinicalInteractionChecker.analyzeWithAiApi(
        items: draftItems,
        patient: draftPatient,
      );
      liveInteractionAlerts = aiMerged;
      isCheckingAiInteractions = false;
      notifyListeners();
    }
  }

  void clearDraftPrescription() {
    draftPatient = const PatientVitals();
    draftItems = [];
    draftGeneralNotes = '';
    liveInteractionAlerts = [];
    activeQueueEntryId = null;
    notifyListeners();
  }

  Future<SavedPrescription> saveCurrentPrescription() async {
    final rx = SavedPrescription(
      id: 'RX-${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
      patient: draftPatient,
      items: List<PrescribedItem>.from(draftItems),
      generalNotes: draftGeneralNotes,
      branchId: activeBranchId,
      doctorId: activeStaffId,
    );
    prescriptions = [rx, ...prescriptions];
    final prefs = await SharedPreferences.getInstance();
    await LocalPrescriptionStore.instance.saveAll(prescriptions, prefs);

    // تحويل حالة المريض في طابور الاستقبال إلى "تم الكشف" وإرفاق الروشتة فوراً للطباعة والمشاركة من الاستقبال
    if (activeQueueEntryId != null) {
      await updateQueueStatus(activeQueueEntryId!, 'DONE', prescription: rx);
      activeQueueEntryId = null;
    }

    notifyListeners();
    return rx;
  }

  Future<void> deletePrescription(String id) async {
    prescriptions = prescriptions.where((e) => e.id != id).toList();
    final prefs = await SharedPreferences.getInstance();
    await LocalPrescriptionStore.instance.saveAll(prescriptions, prefs);
    notifyListeners();
  }

  Future<void> toggleArchivePrescription(String id) async {
    prescriptions = prescriptions.map((rx) {
      if (rx.id != id) return rx;
      return SavedPrescription(
        id: rx.id,
        createdAt: rx.createdAt,
        patient: rx.patient,
        items: rx.items,
        generalNotes: rx.generalNotes,
        branchId: rx.branchId,
        doctorId: rx.doctorId,
        isArchived: !rx.isArchived,
        archivedYear: !rx.isArchived ? rx.createdAt.year : null,
        syncedToCloud: rx.syncedToCloud,
      );
    }).toList();
    final prefs = await SharedPreferences.getInstance();
    await LocalPrescriptionStore.instance.saveAll(prescriptions, prefs);
    notifyListeners();
  }

  /// المرضى الذين يحين موعد استشارتهم اليوم (Smart Follow-Up Reminders)
  List<SavedPrescription> get followUpsDueToday {
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    return prescriptions
        .where((rx) => rx.patient.consultationDate.trim() == todayStr)
        .toList();
  }

  void lockApp() {
    if (settings.biometricLockEnabled && !isLockedByBiometrics) {
      isLockedByBiometrics = true;
      notifyListeners();
    }
  }

  int countArchivablePrescriptions(int months) {
    final cutoff = DateTime.now().subtract(Duration(days: months * 30));
    return prescriptions
        .where((rx) => !rx.isArchived && rx.createdAt.isBefore(cutoff))
        .length;
  }

  Future<int> archiveOldPrescriptions(int months) async {
    final cutoff = DateTime.now().subtract(Duration(days: months * 30));
    int count = 0;
    prescriptions = prescriptions.map((rx) {
      if (!rx.isArchived && rx.createdAt.isBefore(cutoff)) {
        count++;
        return SavedPrescription(
          id: rx.id,
          createdAt: rx.createdAt,
          patient: rx.patient,
          items: rx.items,
          generalNotes: rx.generalNotes,
          branchId: rx.branchId,
          doctorId: rx.doctorId,
          isArchived: true,
          archivedYear: rx.createdAt.year,
          syncedToCloud: rx.syncedToCloud,
        );
      }
      return rx;
    }).toList();
    if (count > 0) {
      final prefs = await SharedPreferences.getInstance();
      await LocalPrescriptionStore.instance.saveAll(prescriptions, prefs);
      notifyListeners();
    }
    return count;
  }

  Future<void> restoreFromBackupPayload(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    // 1. استعادة إعدادات وهوية العيادة (يدعم صيغة Flutter وصيغة الويب clinic)
    final rawSettings = data['settings'] ?? data['clinic'];
    if (rawSettings is Map) {
      final m = Map<String, dynamic>.from(rawSettings);
      if (data['settings'] == null && data['clinic'] is Map) {
        // مواءمة حقول نسخة الويب إلى نموذج Flutter
        m['doctorNameAr'] ??= m['doctorName'];
        m['clinicNameAr'] ??= m['nameAr'] ?? m['name'];
        m['specialtyAr'] ??= m['specialty'];
      }
      settings = ClinicIdentitySettings.fromJson(m);
      await prefs.setString(_kSettingsKey, jsonEncode(settings.toJson()));
    }
    // 2. استعادة الفروع والتحقق من الفرع النشط
    if (data['branches'] is List) {
      final parsedBranches = (data['branches'] as List)
          .whereType<Map>()
          .map((e) => ClinicBranch.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (parsedBranches.isNotEmpty) {
        branches = parsedBranches;
        if (!branches.any((b) => b.id == activeBranchId)) {
          activeBranchId = branches.first.id;
        }
        await prefs.setString(
            _kBranchesKey, jsonEncode(branches.map((e) => e.toJson()).toList()));
      }
    }
    // 3. استعادة الروشتات وسجل المرضى
    if (data['prescriptions'] is List) {
      prescriptions = (data['prescriptions'] as List)
          .whereType<Map>()
          .map((e) => SavedPrescription.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      await prefs.setString(_kPrescriptionsKey,
          jsonEncode(prescriptions.map((e) => e.toJson()).toList()));
    }
    // 4. استعادة الأدوية المخصصة وإعادة تسجيلها فوراً في محرك البحث
    if (data['customDrugs'] is List) {
      customDrugs = (data['customDrugs'] as List)
          .whereType<Map>()
          .map((e) => DrugEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      for (final d in customDrugs) {
        DrugSearchEngine.instance.registerCustomDrug(d);
      }
      await prefs.setString(_kCustomDrugsKey,
          jsonEncode(customDrugs.map((e) => e.toJson()).toList()));
    }
    // 5. استعادة البروتوكولات العلاجية
    if (data['clinicalProtocols'] is List) {
      clinicalProtocols = (data['clinicalProtocols'] as List)
          .whereType<Map>()
          .map((e) => ClinicalProtocol.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      await prefs.setString(_kProtocolsKey,
          jsonEncode(clinicalProtocols.map((e) => e.toJson()).toList()));
    }
    // 6. استعادة ملفات الطاقم الطبي
    if (data['staffProfiles'] is List) {
      final parsedStaff = (data['staffProfiles'] as List)
          .whereType<Map>()
          .map((e) => ClinicStaffProfile.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (parsedStaff.isNotEmpty) {
        staffProfiles = parsedStaff;
        if (!staffProfiles.any((s) => s.id == activeStaffId)) {
          activeStaffId = staffProfiles.first.id;
          await prefs.setString(_kActiveStaffIdKey, activeStaffId);
        }
        await prefs.setString(_kStaffProfilesKey,
            jsonEncode(staffProfiles.map((e) => e.toJson()).toList()));
      }
    }
    notifyListeners();
  }

  Future<void> factoryResetData() async {
    final prefs = await SharedPreferences.getInstance();
    prescriptions = [];
    queueEntries = [];
    customDrugs = [];
    clinicalProtocols = [];
    draftItems = [];
    draftPatient = const PatientVitals();
    draftGeneralNotes = '';
    liveInteractionAlerts = [];
    await LocalPrescriptionStore.instance.clearAll(prefs);
    await prefs.remove(_kQueueKey);
    await prefs.remove(_kCustomDrugsKey);
    await prefs.remove(_kProtocolsKey);
    notifyListeners();
  }

  Future<void> refreshSubscriptionStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await _loadAndVerifySubscription(prefs);
    notifyListeners();
  }

  /// سجل المرضى الموحد مع تاريخ القياسات الحيوية للمقارنة التطورية
  List<Map<String, dynamic>> get deduplicatedPatients {
    final map = <String, Map<String, dynamic>>{};
    for (final rx in prescriptions) {
      final cleanName = rx.patient.name.trim();
      if (cleanName.isEmpty) continue;
      final key = cleanName.toLowerCase();
      if (!map.containsKey(key)) {
        map[key] = {
          'patient': rx.patient,
          'visitCount': 1,
          'lastVisit': rx.createdAt,
          'prescriptions': <SavedPrescription>[rx],
        };
      } else {
        final entry = map[key]!;
        entry['visitCount'] = (entry['visitCount'] as int) + 1;
        (entry['prescriptions'] as List<SavedPrescription>).add(rx);
      }
    }
    return map.values.toList();
  }
}
