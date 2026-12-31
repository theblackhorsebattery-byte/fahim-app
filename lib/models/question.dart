enum Difficulty {
  easy,
  medium,
  hard;

  String get arabicLabel {
    switch (this) {
      case Difficulty.easy:
        return 'سهل';
      case Difficulty.medium:
        return 'متوسط';
      case Difficulty.hard:
        return 'متقدم';
    }
  }

  static Difficulty fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'easy':
      case 'سهل':
      case 'بسيط':
        return Difficulty.easy;
      case 'hard':
      case 'صعب':
      case 'متقدم':
        return Difficulty.hard;
      default:
        return Difficulty.medium;
    }
  }
}

enum MasteryLevel {
  mastered, // 85% - 100%
  partial, // 50% - 84%
  urgent, // < 50%
  unseen;

  String get arabicLabel {
    switch (this) {
      case MasteryLevel.mastered:
        return 'متقن';
      case MasteryLevel.partial:
        return 'فهم جزئي';
      case MasteryLevel.urgent:
        return 'يحتاج مراجعة عاجلة';
      case MasteryLevel.unseen:
        return 'لم يُختبر بعد';
    }
  }

  String get shortLabel {
    switch (this) {
      case MasteryLevel.mastered:
        return 'متقن';
      case MasteryLevel.partial:
        return 'فهم جزئي';
      case MasteryLevel.urgent:
        return 'مراجعة عاجلة';
      case MasteryLevel.unseen:
        return 'جديد';
    }
  }

  static MasteryLevel fromScore(double score) {
    if (score >= 85) return MasteryLevel.mastered;
    if (score >= 50) return MasteryLevel.partial;
    return MasteryLevel.urgent;
  }

  static MasteryLevel fromString(String? value) {
    switch (value) {
      case 'mastered':
        return MasteryLevel.mastered;
      case 'partial':
        return MasteryLevel.partial;
      case 'urgent':
        return MasteryLevel.urgent;
      default:
        return MasteryLevel.unseen;
    }
  }
}

class Question {
  final String id;
  final String bankId;
  final String text;
  final String modelAnswer;
  final List<String> keyElements;
  final Difficulty difficulty;
  final String unitTag;
  final String? simplifiedExplanation;

  // Smart Spaced Repetition state
  final double? lastScore;
  final MasteryLevel masteryLevel;
  final DateTime? lastReviewedAt;
  final DateTime? nextReviewAt;
  final int attemptCount;
  final int intervalDays;
  final List<String> lastMissingPoints;

  const Question({
    required this.id,
    required this.bankId,
    required this.text,
    required this.modelAnswer,
    required this.keyElements,
    this.difficulty = Difficulty.medium,
    this.unitTag = 'عام',
    this.simplifiedExplanation,
    this.lastScore,
    this.masteryLevel = MasteryLevel.unseen,
    this.lastReviewedAt,
    this.nextReviewAt,
    this.attemptCount = 0,
    this.intervalDays = 0,
    this.lastMissingPoints = const [],
  });

  bool get isDueForReview {
    if (masteryLevel == MasteryLevel.urgent) return true;
    if (nextReviewAt == null) return false;
    return DateTime.now().isAfter(nextReviewAt!);
  }

  Question copyWith({
    String? id,
    String? bankId,
    String? text,
    String? modelAnswer,
    List<String>? keyElements,
    Difficulty? difficulty,
    String? unitTag,
    String? simplifiedExplanation,
    double? lastScore,
    MasteryLevel? masteryLevel,
    DateTime? lastReviewedAt,
    DateTime? nextReviewAt,
    int? attemptCount,
    int? intervalDays,
    List<String>? lastMissingPoints,
  }) {
    return Question(
      id: id ?? this.id,
      bankId: bankId ?? this.bankId,
      text: text ?? this.text,
      modelAnswer: modelAnswer ?? this.modelAnswer,
      keyElements: keyElements ?? this.keyElements,
      difficulty: difficulty ?? this.difficulty,
      unitTag: unitTag ?? this.unitTag,
      simplifiedExplanation:
          simplifiedExplanation ?? this.simplifiedExplanation,
      lastScore: lastScore ?? this.lastScore,
      masteryLevel: masteryLevel ?? this.masteryLevel,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      attemptCount: attemptCount ?? this.attemptCount,
      intervalDays: intervalDays ?? this.intervalDays,
      lastMissingPoints: lastMissingPoints ?? this.lastMissingPoints,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bankId': bankId,
        'text': text,
        'modelAnswer': modelAnswer,
        'keyElements': keyElements,
        'difficulty': difficulty.name,
        'unitTag': unitTag,
        'simplifiedExplanation': simplifiedExplanation,
        'lastScore': lastScore,
        'masteryLevel': masteryLevel.name,
        'lastReviewedAt': lastReviewedAt?.toIso8601String(),
        'nextReviewAt': nextReviewAt?.toIso8601String(),
        'attemptCount': attemptCount,
        'intervalDays': intervalDays,
        'lastMissingPoints': lastMissingPoints,
      };

  /// Export without personal review stats (for sharing bank with students)
  Map<String, dynamic> toShareJson() => {
        't': text,
        'a': modelAnswer,
        'k': keyElements,
        'd': difficulty.name,
        'u': unitTag,
        if (simplifiedExplanation != null && simplifiedExplanation!.isNotEmpty)
          'e': simplifiedExplanation,
      };

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String? ?? '',
      bankId: json['bankId'] as String? ?? '',
      text: json['text'] as String? ?? '',
      modelAnswer: json['modelAnswer'] as String? ?? '',
      keyElements: (json['keyElements'] as List<dynamic>?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      difficulty: Difficulty.fromString(json['difficulty'] as String?),
      unitTag: (json['unitTag'] as String?)?.trim().isNotEmpty == true
          ? (json['unitTag'] as String).trim()
          : 'عام',
      simplifiedExplanation: json['simplifiedExplanation'] as String?,
      lastScore: (json['lastScore'] as num?)?.toDouble(),
      masteryLevel: MasteryLevel.fromString(json['masteryLevel'] as String?),
      lastReviewedAt: json['lastReviewedAt'] != null
          ? DateTime.tryParse(json['lastReviewedAt'] as String)
          : null,
      nextReviewAt: json['nextReviewAt'] != null
          ? DateTime.tryParse(json['nextReviewAt'] as String)
          : null,
      attemptCount: json['attemptCount'] as int? ?? 0,
      intervalDays: json['intervalDays'] as int? ?? 0,
      lastMissingPoints: (json['lastMissingPoints'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
