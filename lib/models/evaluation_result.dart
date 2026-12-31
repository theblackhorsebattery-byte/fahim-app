import 'question.dart';

class EvaluationResult {
  final double score; // 0 to 100
  final MasteryLevel masteryLevel;
  final List<String> matchedPoints;
  final List<String> missingPoints;
  final String feedback;
  final String simplifiedExplanation;
  final String engineUsed; // 'offline_semantic' | 'gemini_ai'
  final double semanticSimilarity; // 0 to 1
  final double keyElementCoverage; // 0 to 1
  final bool negationWarning;

  const EvaluationResult({
    required this.score,
    required this.masteryLevel,
    required this.matchedPoints,
    required this.missingPoints,
    required this.feedback,
    required this.simplifiedExplanation,
    required this.engineUsed,
    this.semanticSimilarity = 0,
    this.keyElementCoverage = 0,
    this.negationWarning = false,
  });

  String get engineArabicLabel => engineUsed == 'gemini_ai'
      ? 'الذكاء الاصطناعي (Gemini)'
      : 'محرك التقييم الدلالي المحلي';

  Map<String, dynamic> toJson() => {
        'score': score,
        'masteryLevel': masteryLevel.name,
        'matchedPoints': matchedPoints,
        'missingPoints': missingPoints,
        'feedback': feedback,
        'simplifiedExplanation': simplifiedExplanation,
        'engineUsed': engineUsed,
        'semanticSimilarity': semanticSimilarity,
        'keyElementCoverage': keyElementCoverage,
        'negationWarning': negationWarning,
      };

  factory EvaluationResult.fromJson(Map<String, dynamic> json) {
    final score = (json['score'] as num?)?.toDouble() ?? 0;
    return EvaluationResult(
      score: score,
      masteryLevel: json['masteryLevel'] != null
          ? MasteryLevel.fromString(json['masteryLevel'] as String?)
          : MasteryLevel.fromScore(score),
      matchedPoints: (json['matchedPoints'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      missingPoints: (json['missingPoints'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      feedback: json['feedback'] as String? ?? '',
      simplifiedExplanation: json['simplifiedExplanation'] as String? ?? '',
      engineUsed: json['engineUsed'] as String? ?? 'offline_semantic',
      semanticSimilarity:
          (json['semanticSimilarity'] as num?)?.toDouble() ?? 0,
      keyElementCoverage:
          (json['keyElementCoverage'] as num?)?.toDouble() ?? 0,
      negationWarning: json['negationWarning'] as bool? ?? false,
    );
  }
}
