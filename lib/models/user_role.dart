enum UserRole {
  student,
  teacher;

  String get arabicLabel => this == UserRole.teacher ? 'معلم' : 'طالب';

  String get description => this == UserRole.teacher
      ? 'إنشاء بنوك الأسئلة، تحديد الإجابات النموذجية، مشاركة رموز الاختبار ومتابعة تقارير الطلاب'
      : 'المذاكرة الذاتية، الانضمام لبنوك المعلم، الإجابة بالصوت والكتابة، ومراجعة نقاط الضعف';
}

class UserProfile {
  final String name;
  final UserRole role;
  final String defaultDialect;
  final String geminiApiKey;
  final bool isDarkMode;
  final bool hasCompletedOnboarding;

  const UserProfile({
    required this.name,
    required this.role,
    this.defaultDialect = 'ar_EG',
    this.geminiApiKey = '',
    this.isDarkMode = false,
    this.hasCompletedOnboarding = false,
  });

  UserProfile copyWith({
    String? name,
    UserRole? role,
    String? defaultDialect,
    String? geminiApiKey,
    bool? isDarkMode,
    bool? hasCompletedOnboarding,
  }) {
    return UserProfile(
      name: name ?? this.name,
      role: role ?? this.role,
      defaultDialect: defaultDialect ?? this.defaultDialect,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'role': role.name,
        'defaultDialect': defaultDialect,
        'geminiApiKey': geminiApiKey,
        'isDarkMode': isDarkMode,
        'hasCompletedOnboarding': hasCompletedOnboarding,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final roleName = json['role'] as String? ?? 'student';
    return UserProfile(
      name: json['name'] as String? ?? 'مستخدم',
      role: roleName == 'teacher' ? UserRole.teacher : UserRole.student,
      defaultDialect: json['defaultDialect'] as String? ?? 'ar_EG',
      geminiApiKey: json['geminiApiKey'] as String? ?? '',
      isDarkMode: json['isDarkMode'] as bool? ?? false,
      hasCompletedOnboarding: json['hasCompletedOnboarding'] as bool? ?? false,
    );
  }
}

class ArabicDialectOption {
  final String localeId;
  final String label;
  final String subtitle;

  const ArabicDialectOption({
    required this.localeId,
    required this.label,
    required this.subtitle,
  });
}

const List<ArabicDialectOption> kArabicDialects = [
  ArabicDialectOption(
    localeId: 'ar_EG',
    label: 'مصرية',
    subtitle: 'العربية المصرية الدارجة',
  ),
  ArabicDialectOption(
    localeId: 'ar_SA',
    label: 'خليجية / سعودية',
    subtitle: 'العربية السعودية والفصحى المبسطة',
  ),
  ArabicDialectOption(
    localeId: 'ar_AE',
    label: 'إماراتية',
    subtitle: 'العربية الإماراتية',
  ),
  ArabicDialectOption(
    localeId: 'ar_JO',
    label: 'شامية / أردنية',
    subtitle: 'اللهجة الشامية',
  ),
  ArabicDialectOption(
    localeId: 'ar_MA',
    label: 'مغربية',
    subtitle: 'اللهجة المغربية',
  ),
  ArabicDialectOption(
    localeId: 'ar_IQ',
    label: 'عراقية',
    subtitle: 'اللهجة العراقية',
  ),
  ArabicDialectOption(
    localeId: 'ar',
    label: 'فصحى قياسية',
    subtitle: 'العربية الفصحى العامة',
  ),
];
