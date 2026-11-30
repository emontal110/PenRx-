class SubscriptionPlanSpec {
  final String id;
  final String nameAr;
  final int durationDays;
  final int priceEgp;
  final int? originalPriceEgp;
  final int? saveAmountEgp;
  final String badgeAr;
  final bool isTrial;
  final bool isPopular;
  final bool isVip;
  final List<String> features;

  const SubscriptionPlanSpec({
    required this.id,
    required this.nameAr,
    required this.durationDays,
    required this.priceEgp,
    this.originalPriceEgp,
    this.saveAmountEgp,
    required this.badgeAr,
    this.isTrial = false,
    this.isPopular = false,
    this.isVip = false,
    required this.features,
  });
}

class AppConfig {
  static const String appName = 'PenRX+\u200E';
  static const String appId = 'com.penrxplus.app';
  static const String appVersion = '2.1.23';
  static const int versionCode = 45;

  static const String githubRepo = 'emontal110/PenRx-';
  static const String cloudBaseUrl = 'https://pen-rx.vercel.app';
  static const String supabaseUrl = 'https://zehmazkjbzhswigwkxgr.supabase.co';
  static const String officialTransferNumber = '01094085228';

  static const int maxDevicesPerSubscription = 3;
  static const int maxOfflineGraceHours = 72; // 3 Days
  static const int archiveRetentionDays = 365;

  static const Map<String, SubscriptionPlanSpec> plans = {
    'trial': SubscriptionPlanSpec(
      id: 'trial',
      nameAr: 'الفترة التجريبية المجانية',
      durationDays: 30,
      priceEgp: 0,
      badgeAr: 'هدية الترحيب',
      isTrial: true,
      features: [
        'جميع مميزات النظام مفتوحة بالكامل لمدة 30 يوماً',
        'محرك بحث الأدوية الهجين (43,713+ دواء مصري وعالمي)',
        'ربط حتى 3 أجهزة (كمبيوتر + هاتف + تابلت)',
        'إرسال الروشتات مباشرة عبر واتساب (صورة HD أو PDF)',
      ],
    ),
    'monthly': SubscriptionPlanSpec(
      id: 'monthly',
      nameAr: 'الاشتراك الشهري',
      durationDays: 30,
      priceEgp: 150,
      badgeAr: 'مرن واقتصادي',
      features: [
        'ترخيص كامل لمدة 30 يوماً لـ 3 أجهزة متزامنة',
        'نسخ احتياطي سحابي يومي صامت + تشفير محلي AES-256',
        'كاشف التداخلات الدوائية والجرعات الذكية بالذكاء الاصطناعي',
        'جميع قوالب الروشتات الاحترافية (10 قوالب فيكتور)',
      ],
    ),
    'quarterly': SubscriptionPlanSpec(
      id: 'quarterly',
      nameAr: 'اشتراك 3 شهور',
      durationDays: 90,
      priceEgp: 400,
      originalPriceEgp: 450,
      saveAmountEgp: 50,
      badgeAr: 'وفّر 50 ج.م',
      features: [
        'ترخيص كامل لمدة 90 يوماً لـ 3 أجهزة متزامنة',
        'توفير 50 ج.م مقارنة بالاشتراك الشهري',
        'تحديثات سحابية فورية لأسعار وبدائل الأدوية',
        'دعم فني مباشر عبر واتساب وأولوية التحديثات',
      ],
    ),
    'semi_annual': SubscriptionPlanSpec(
      id: 'semi_annual',
      nameAr: 'اشتراك 6 شهور',
      durationDays: 180,
      priceEgp: 800,
      originalPriceEgp: 900,
      saveAmountEgp: 100,
      badgeAr: 'الأكثر طلباً — وفّر 100 ج.م',
      isPopular: true,
      features: [
        'ترخيص كامل لمدة 180 يوماً لـ 3 أجهزة متزامنة',
        'توفير 100 ج.م مع ثبات السعر طوال نصف العام',
        'إدارة متعددة الفروع وبنك أدوية وبروتوكولات خاصة بالعيادة',
        'أرشيف سنوي ذكي وسجل مرضى موحد لا محدود',
      ],
    ),
    'annual_vip': SubscriptionPlanSpec(
      id: 'annual_vip',
      nameAr: 'الاشتراك السنوي VIP',
      durationDays: 365,
      priceEgp: 1500,
      originalPriceEgp: 1800,
      saveAmountEgp: 300,
      badgeAr: 'VIP — وفّر 300 ج.م (شهرين مجاناً)',
      isVip: true,
      features: [
        'ترخيص VIP كامل لمدة 365 يوماً لـ 3 أجهزة متزامنة',
        'توفير 300 ج.م (ما يعادل شهرين مجاناً)',
        'أولوية قصوى في محرك الذكاء الاصطناعي السحابي والنسخ الاحتياطي',
        'تخصيص كامل لهوية الروشتة والفروع والدعم الفني المميز VIP',
      ],
    ),
  };
}
