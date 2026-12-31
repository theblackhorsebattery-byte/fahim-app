import 'package:flutter/material.dart';
import '../../data/app_store.dart';
import '../../models/question.dart';
import '../../services/spaced_repetition.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mastery_badge.dart';
import '../assessment/quiz_session_screen.dart';

class ReviewPlanScreen extends StatefulWidget {
  final AppStore store;

  const ReviewPlanScreen({super.key, required this.store});

  @override
  State<ReviewPlanScreen> createState() => _ReviewPlanScreenState();
}

class _ReviewPlanScreenState extends State<ReviewPlanScreen> {
  MasteryLevel _selectedTab = MasteryLevel.urgent;

  @override
  Widget build(BuildContext context) {
    final urgent = widget.store.urgentQuestions;
    final partial = widget.store.partialQuestions;
    final mastered = widget.store.masteredQuestions;

    final list = switch (_selectedTab) {
      MasteryLevel.urgent => urgent,
      MasteryLevel.partial => partial,
      MasteryLevel.mastered => mastered,
      MasteryLevel.unseen => widget.store.unseenQuestions,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('خطة المراجعة الذكية'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _TierChip(
                    label: 'عاجلة (<50%)',
                    count: urgent.length,
                    color: AppColors.urgent,
                    selected: _selectedTab == MasteryLevel.urgent,
                    onTap: () =>
                        setState(() => _selectedTab = MasteryLevel.urgent),
                  ),
                  const SizedBox(width: 8),
                  _TierChip(
                    label: 'فهم جزئي (50-84%)',
                    count: partial.length,
                    color: AppColors.partial,
                    selected: _selectedTab == MasteryLevel.partial,
                    onTap: () =>
                        setState(() => _selectedTab = MasteryLevel.partial),
                  ),
                  const SizedBox(width: 8),
                  _TierChip(
                    label: 'متقن (85-100%)',
                    count: mastered.length,
                    color: AppColors.mastered,
                    selected: _selectedTab == MasteryLevel.mastered,
                    onTap: () =>
                        setState(() => _selectedTab = MasteryLevel.mastered),
                  ),
                ],
              ),
            ),
          ),
          if (list.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QuizSessionScreen(
                          store: widget.store,
                          bankId: list.first.bankId,
                          bankTitle: 'جلسة مراجعة — ${_selectedTab.arabicLabel}',
                          subject: 'مراجعة ذكية',
                          questions: list,
                          isWeakRetry: _selectedTab != MasteryLevel.mastered,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forMastery(_selectedTab),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    'إعادة اختبار أسئلة «${_selectedTab.shortLabel}» (${list.length})',
                  ),
                ),
              ),
            ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _selectedTab == MasteryLevel.urgent
                                ? Icons.celebration_rounded
                                : Icons.inbox_outlined,
                            size: 58,
                            color: AppColors.forMastery(_selectedTab)
                                .withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _selectedTab == MasteryLevel.urgent
                                ? 'رائع! لا توجد أسئلة تحتاج مراجعة عاجلة حالياً.'
                                : 'لا توجد أسئلة ضمن هذه الفئة بعد.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final q = list[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ReviewQuestionCard(
                          question: q,
                          bankTitle: widget.store.bankById(q.bankId)?.title ?? '',
                          onRetry: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => QuizSessionScreen(
                                  store: widget.store,
                                  bankId: q.bankId,
                                  bankTitle: 'مراجعة سؤال',
                                  subject: q.unitTag,
                                  questions: [q],
                                  isWeakRetry: true,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _TierChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TierChip({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? color
              : (isDark ? AppColors.surfaceDark : Colors.white),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected
                ? color
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : null,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.25)
                    : color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewQuestionCard extends StatelessWidget {
  final Question question;
  final String bankTitle;
  final VoidCallback onRetry;

  const _ReviewQuestionCard({
    required this.question,
    required this.bankTitle,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showFullGuide = question.masteryLevel == MasteryLevel.urgent;
    final accent = AppColors.forMastery(question.masteryLevel);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MasteryBadge(level: question.masteryLevel, compact: true),
                const SizedBox(width: 8),
                if (question.lastScore != null)
                  Text(
                    '${question.lastScore!.round()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: accent,
                    ),
                  ),
                const Spacer(),
                Text(
                  SpacedRepetitionService.describeNextReview(question),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark
                        ? Colors.white60
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              question.text,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
            if (bankTitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${question.unitTag} • $bankTitle',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : AppColors.textSecondaryLight,
                ),
              ),
            ],
            if (question.lastMissingPoints.isNotEmpty &&
                question.masteryLevel != MasteryLevel.mastered) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.bgForMastery(
                    question.masteryLevel,
                    dark: isDark,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'نقاط تحتاج لتركيز:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...question.lastMissingPoints.map(
                      (p) => Text(
                        '• $p',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (showFullGuide) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primaryLight.withValues(alpha: 0.12)
                      : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الإجابة النموذجية والشرح المبسط:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      question.modelAnswer,
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                    if (question.simplifiedExplanation?.isNotEmpty == true) ...[
                      const SizedBox(height: 6),
                      Text(
                        '💡 ببساطة: ${question.simplifiedExplanation}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.tealAccent : AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.replay_rounded, size: 17),
                label: const Text('أعد الإجابة'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
