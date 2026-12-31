import 'package:flutter/material.dart';
import '../../models/evaluation_result.dart';
import '../../models/question.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mastery_badge.dart';
import '../../widgets/score_ring.dart';

class EvaluationFeedbackSheet extends StatelessWidget {
  final Question question;
  final EvaluationResult result;
  final bool isLastQuestion;
  final VoidCallback onNext;

  const EvaluationFeedbackSheet({
    super.key,
    required this.question,
    required this.result,
    required this.isLastQuestion,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppColors.forMastery(result.masteryLevel);
    final showModelAnswer = result.masteryLevel != MasteryLevel.mastered;

    return DraggableScrollableSheet(
      initialChildSize: 0.76,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: [
                    // Score Header
                    Row(
                      children: [
                        ScoreRing(
                          score: result.score,
                          size: 92,
                          strokeWidth: 9,
                          subtitle: 'فهم',
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MasteryBadge(level: result.masteryLevel),
                              const SizedBox(height: 8),
                              Text(
                                result.feedback,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'بواسطة: ${result.engineArabicLabel}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white54
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Next review scheduling note
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.bgForMastery(
                          result.masteryLevel,
                          dark: isDark,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            result.masteryLevel == MasteryLevel.mastered
                                ? Icons.event_available_rounded
                                : result.masteryLevel == MasteryLevel.partial
                                    ? Icons.update_rounded
                                    : Icons.priority_high_rounded,
                            color: accent,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              result.masteryLevel == MasteryLevel.mastered
                                  ? 'أُدرج هذا السؤال في المراجعة المتباعدة البعيدة (بعد 7 أيام أو أكثر).'
                                  : result.masteryLevel == MasteryLevel.partial
                                      ? 'أُدرج في قائمة المراجعة السريعة للتركيز على النقاط المفقودة.'
                                      : 'أُعيد إدراج السؤال فوراً في قائمة المراجعة العاجلة!',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Matched Points
                    if (result.matchedPoints.isNotEmpty) ...[
                      const _SectionTitle(
                        icon: Icons.check_circle_rounded,
                        color: AppColors.mastered,
                        title: 'النقاط التي أصبتها بشكل صحيح:',
                      ),
                      const SizedBox(height: 6),
                      ...result.matchedPoints.map(
                        (p) => _PointTile(
                          text: p,
                          icon: Icons.check_rounded,
                          color: AppColors.mastered,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Missing Points
                    if (result.missingPoints.isNotEmpty) ...[
                      const _SectionTitle(
                        icon: Icons.error_outline_rounded,
                        color: AppColors.urgent,
                        title: 'نقاط مفقودة أو غير دقيقة:',
                      ),
                      const SizedBox(height: 6),
                      ...result.missingPoints.map(
                        (p) => _PointTile(
                          text: p,
                          icon: Icons.remove_circle_outline_rounded,
                          color: AppColors.urgent,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Model Answer & Simplified Explanation
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: showModelAnswer
                              ? accent.withValues(alpha: 0.4)
                              : (isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'الإجابة النموذجية:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            question.modelAnswer,
                            style: const TextStyle(fontSize: 13.5, height: 1.45),
                          ),
                          if (result.simplifiedExplanation.isNotEmpty &&
                              result.masteryLevel == MasteryLevel.urgent) ...[
                            const Divider(height: 18),
                            const Text(
                              '💡 شرح مبسط لتثبيت الفهم:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              result.simplifiedExplanation,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onNext,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: Icon(isLastQuestion
                          ? Icons.assessment_rounded
                          : Icons.arrow_back_rounded),
                      label: Text(
                        isLastQuestion
                            ? 'عرض التقييم النهائي والتقرير'
                            : 'السؤال التالي',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;

  const _SectionTitle({
    required this.icon,
    required this.color,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _PointTile extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;

  const _PointTile({
    required this.text,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
