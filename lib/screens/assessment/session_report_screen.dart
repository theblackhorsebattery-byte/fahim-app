import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/app_store.dart';
import '../../models/assessment_session.dart';
import '../../models/question.dart';
import '../../services/import_export_service.dart';
import '../../services/pdf_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_chart.dart';
import '../../widgets/mastery_badge.dart';
import '../../widgets/score_ring.dart';
import 'quiz_session_screen.dart';

class SessionReportScreen extends StatefulWidget {
  final AppStore store;
  final AssessmentSession session;
  final List<Question>? originalQuestions;
  final bool isTeacherView;

  const SessionReportScreen({
    super.key,
    required this.store,
    required this.session,
    this.originalQuestions,
    this.isTeacherView = false,
  });

  @override
  State<SessionReportScreen> createState() => _SessionReportScreenState();
}

class _SessionReportScreenState extends State<SessionReportScreen> {
  bool _exportingPdf = false;

  Future<void> _exportPdf() async {
    setState(() => _exportingPdf = true);
    try {
      await PdfReportService.shareOrPrintSessionPdf(widget.session);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تصدير ملف PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  void _shareWithTeacher() {
    final code = ImportExportService.encodeSessionForTeacher(widget.session);
    SharePlus.instance.share(
      ShareParams(
        subject: 'نتيجة ${widget.session.studentName} — ${widget.session.bankTitle}',
        text:
            'تقرير تقييم الطالب: ${widget.session.studentName}\nالبنك: ${widget.session.bankTitle}\nنسبة الاستيعاب: ${widget.session.overallScore.round()}% (${widget.session.overallLevel.arabicLabel})\nمتقن: ${widget.session.masteredCount} | جزئي: ${widget.session.partialCount} | عاجلة: ${widget.session.urgentCount}\nالوقت: ${widget.session.formattedDuration}\n\nلإضافته لتقارير المعلم انسخ الكود التالي داخل «تقارير الطلاب»:\n$code',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ses = widget.session;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final weakIds = ses.weakQuestionIds.toSet();
    final sourceQuestions = widget.originalQuestions ??
        widget.store.questionsForBank(ses.bankId);
    final weakQuestions =
        sourceQuestions.where((q) => weakIds.contains(q.id)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقييم النهائي والتقرير'),
        actions: [
          IconButton(
            tooltip: 'مشاركة النتيجة مع المعلم',
            onPressed: _shareWithTeacher,
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Overall Result Banner
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ScoreRing(
                    score: ses.overallScore,
                    size: 124,
                    strokeWidth: 11,
                    subtitle: 'الاستيعاب الكلي',
                  ),
                  const SizedBox(height: 12),
                  MasteryBadge(level: ses.overallLevel),
                  const SizedBox(height: 8),
                  Text(
                    ses.bankTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الطالب: ${ses.studentName} • الوقت المستغرق: ${ses.formattedDuration}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? Colors.white60
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CategoryBreakdownBar(
                    mastered: ses.masteredCount,
                    partial: ses.partialCount,
                    urgent: ses.urgentCount,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Primary Action Buttons
          if (!widget.isTeacherView && weakQuestions.isNotEmpty) ...[
            ElevatedButton.icon(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => QuizSessionScreen(
                    store: widget.store,
                    bankId: ses.bankId,
                    bankTitle: '${ses.bankTitle} (إعادة الضعيفة)',
                    subject: ses.subject,
                    questions: weakQuestions,
                    isWeakRetry: true,
                  ),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.urgent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.replay_rounded),
              label: Text(
                'إعادة اختبار الأسئلة الضعيفة فقط (${weakQuestions.length})',
              ),
            ),
            const SizedBox(height: 10),
          ],

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportingPdf ? null : _exportPdf,
                  icon: _exportingPdf
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_rounded, size: 19),
                  label: const Text('تصدير PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _shareWithTeacher,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(widget.isTeacherView
                      ? 'مشاركة التقرير'
                      : 'إرسال للمعلم'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Smart Recommendations
          if (ses.weakUnits.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_rounded,
                            color: AppColors.accent, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'توصيات ذكية وأضعف الموضوعات',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...ses.weakUnits.map((entry) {
                      final col = entry.value >= 50
                          ? AppColors.partial
                          : AppColors.urgent;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '• ${entry.key}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              '${entry.value.round()}% (${MasteryLevel.fromScore(entry.value).shortLabel})',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: col,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Per-question breakdown
          if (ses.attempts.isNotEmpty) ...[
            const Text(
              'تفاصيل إجابات الجلسة',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...ses.attempts.asMap().entries.map((entry) {
              final i = entry.key + 1;
              final att = entry.value;
              final col = AppColors.forMastery(att.evaluation.masteryLevel);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$i. ${att.questionText}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: col.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${att.evaluation.score.round()}%',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: col,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (att.answeredByVoice) ...[
                              const Icon(Icons.mic_rounded,
                                  size: 14, color: AppColors.secondary),
                              const SizedBox(width: 3),
                            ],
                            Expanded(
                              child: Text(
                                'إجابتك: ${att.studentAnswer}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          att.evaluation.feedback,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
