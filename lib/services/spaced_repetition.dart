import '../models/evaluation_result.dart';
import '../models/question.dart';

/// Smart spaced repetition scheduler implementing the 3-tier review model:
/// - متقن (85-100%): far-future spaced repetition (7 → 14 → 30 → 60 days)
/// - فهم جزئي (50-84%): quick targeted review (1 day)
/// - يحتاج مراجعة عاجلة (<50%): immediate priority queue (now)
class SpacedRepetitionService {
  static Question updateQuestionAfterEvaluation(
    Question question,
    EvaluationResult result,
  ) {
    final now = DateTime.now();
    final level = result.masteryLevel;
    final attempts = question.attemptCount + 1;

    int nextIntervalDays;
    DateTime nextReviewAt;

    switch (level) {
      case MasteryLevel.mastered:
        if (question.intervalDays <= 0) {
          nextIntervalDays = 7;
        } else if (question.intervalDays < 14) {
          nextIntervalDays = 14;
        } else if (question.intervalDays < 30) {
          nextIntervalDays = 30;
        } else {
          nextIntervalDays = 60;
        }
        nextReviewAt = now.add(Duration(days: nextIntervalDays));
        break;
      case MasteryLevel.partial:
        nextIntervalDays = 1;
        nextReviewAt = now.add(const Duration(hours: 20));
        break;
      case MasteryLevel.urgent:
      case MasteryLevel.unseen:
        nextIntervalDays = 0;
        nextReviewAt = now;
        break;
    }

    return question.copyWith(
      lastScore: result.score,
      masteryLevel: level,
      lastReviewedAt: now,
      nextReviewAt: nextReviewAt,
      attemptCount: attempts,
      intervalDays: nextIntervalDays,
      lastMissingPoints: result.missingPoints,
    );
  }

  static String describeNextReview(Question question) {
    if (question.masteryLevel == MasteryLevel.unseen) {
      return 'لم يُختبر بعد';
    }
    if (question.masteryLevel == MasteryLevel.urgent) {
      return 'مراجعة فورية الآن';
    }
    if (question.nextReviewAt == null) {
      return 'متاح للمراجعة';
    }
    final diff = question.nextReviewAt!.difference(DateTime.now());
    if (diff.isNegative || diff.inMinutes < 30) {
      return 'مستحق للمراجعة اليوم';
    }
    if (diff.inHours < 24) {
      return 'بعد ${diff.inHours} ساعة';
    }
    return 'بعد ${diff.inDays} يوم';
  }
}
