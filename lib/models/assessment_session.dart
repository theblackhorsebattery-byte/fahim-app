import 'evaluation_result.dart';
import 'question.dart';

class AnswerAttempt {
  final String questionId;
  final String questionText;
  final String unitTag;
  final String modelAnswer;
  final String studentAnswer;
  final bool answeredByVoice;
  final int timeSpentSeconds;
  final EvaluationResult evaluation;

  const AnswerAttempt({
    required this.questionId,
    required this.questionText,
    required this.unitTag,
    required this.modelAnswer,
    required this.studentAnswer,
    this.answeredByVoice = false,
    required this.timeSpentSeconds,
    required this.evaluation,
  });

  Map<String, dynamic> toJson() => {
        'questionId': questionId,
        'questionText': questionText,
        'unitTag': unitTag,
        'modelAnswer': modelAnswer,
        'studentAnswer': studentAnswer,
        'answeredByVoice': answeredByVoice,
        'timeSpentSeconds': timeSpentSeconds,
        'evaluation': evaluation.toJson(),
      };

  factory AnswerAttempt.fromJson(Map<String, dynamic> json) {
    return AnswerAttempt(
      questionId: json['questionId'] as String? ?? '',
      questionText: json['questionText'] as String? ?? '',
      unitTag: json['unitTag'] as String? ?? 'عام',
      modelAnswer: json['modelAnswer'] as String? ?? '',
      studentAnswer: json['studentAnswer'] as String? ?? '',
      answeredByVoice: json['answeredByVoice'] as bool? ?? false,
      timeSpentSeconds: json['timeSpentSeconds'] as int? ?? 0,
      evaluation: EvaluationResult.fromJson(
        (json['evaluation'] as Map<String, dynamic>?) ?? {},
      ),
    );
  }
}

class AssessmentSession {
  final String id;
  final String bankId;
  final String bankTitle;
  final String subject;
  final String studentName;
  final DateTime completedAt;
  final int totalDurationSeconds;
  final List<AnswerAttempt> attempts;
  final double overallScore;
  final int masteredCount;
  final int partialCount;
  final int urgentCount;
  final Map<String, double> unitAverages;
  final bool isWeakRetry;

  const AssessmentSession({
    required this.id,
    required this.bankId,
    required this.bankTitle,
    required this.subject,
    required this.studentName,
    required this.completedAt,
    required this.totalDurationSeconds,
    required this.attempts,
    required this.overallScore,
    required this.masteredCount,
    required this.partialCount,
    required this.urgentCount,
    required this.unitAverages,
    this.isWeakRetry = false,
  });

  MasteryLevel get overallLevel => MasteryLevel.fromScore(overallScore);

  List<MapEntry<String, double>> get weakUnits {
    final sorted = unitAverages.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return sorted.where((e) => e.value < 85).toList();
  }

  List<String> get weakQuestionIds => attempts
      .where((a) => a.evaluation.score < 85)
      .map((a) => a.questionId)
      .toList();

  String get formattedDuration {
    final mins = totalDurationSeconds ~/ 60;
    final secs = totalDurationSeconds % 60;
    if (mins == 0) return '$secs ثانية';
    return '$mins د ${secs.toString().padLeft(2, '0')} ث';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bankId': bankId,
        'bankTitle': bankTitle,
        'subject': subject,
        'studentName': studentName,
        'completedAt': completedAt.toIso8601String(),
        'totalDurationSeconds': totalDurationSeconds,
        'attempts': attempts.map((a) => a.toJson()).toList(),
        'overallScore': overallScore,
        'masteredCount': masteredCount,
        'partialCount': partialCount,
        'urgentCount': urgentCount,
        'unitAverages': unitAverages,
        'isWeakRetry': isWeakRetry,
      };

  factory AssessmentSession.fromJson(Map<String, dynamic> json) {
    final unitMapRaw = json['unitAverages'] as Map<String, dynamic>? ?? {};
    return AssessmentSession(
      id: json['id'] as String? ?? '',
      bankId: json['bankId'] as String? ?? '',
      bankTitle: json['bankTitle'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      studentName: json['studentName'] as String? ?? 'طالب',
      completedAt: json['completedAt'] != null
          ? (DateTime.tryParse(json['completedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      totalDurationSeconds: json['totalDurationSeconds'] as int? ?? 0,
      attempts: (json['attempts'] as List<dynamic>?)
              ?.map((e) => AnswerAttempt.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      overallScore: (json['overallScore'] as num?)?.toDouble() ?? 0,
      masteredCount: json['masteredCount'] as int? ?? 0,
      partialCount: json['partialCount'] as int? ?? 0,
      urgentCount: json['urgentCount'] as int? ?? 0,
      unitAverages:
          unitMapRaw.map((k, v) => MapEntry(k, (v as num).toDouble())),
      isWeakRetry: json['isWeakRetry'] as bool? ?? false,
    );
  }
}
