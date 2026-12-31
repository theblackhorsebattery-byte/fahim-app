import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/app_store.dart';
import '../../services/pdf_report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_chart.dart';
import '../../widgets/mastery_badge.dart';
import '../assessment/session_report_screen.dart';

class TeacherReportsScreen extends StatelessWidget {
  final AppStore store;

  const TeacherReportsScreen({super.key, required this.store});

  Future<void> _importStudentCode(BuildContext context) async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استيراد تقرير طالب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'الصق رمز النتيجة الذي أرسله الطالب (يبدأ بـ FAHIM-RES:) لإضافته فوراً إلى لوحة التقارير.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'FAHIM-RES:...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('استيراد التقرير'),
          ),
        ],
      ),
    );
    if (raw == null || raw.trim().isEmpty || !context.mounted) return;
    final ok = await store.importStudentReportCode(raw);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'تم استيراد تقرير الطالب وإضافته للقائمة بنجاح!'
            : 'تعذّر قراءة رمز التقرير. تأكد من نسخه كاملاً.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessions = store.sessions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Aggregate weakest topics across all student sessions
    final topicScores = <String, List<double>>{};
    for (final s in sessions) {
      s.unitAverages.forEach((unit, score) {
        topicScores.putIfAbsent(unit, () => []).add(score);
      });
    }
    final weakTopics = topicScores.entries
        .map((e) => MapEntry(
            e.key, e.value.reduce((a, b) => a + b) / e.value.length))
        .toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقارير الطلاب والتحليلات'),
        actions: [
          IconButton.filledTonal(
            onPressed: () => _importStudentCode(context),
            tooltip: 'استيراد نتيجة طالب',
            icon: const Icon(Icons.download_rounded),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: sessions.isEmpty
          ? const Center(
              child: Text('لا توجد تقارير مسجلة بعد.'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (weakTopics.isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.trending_down_rounded,
                                  color: AppColors.urgent, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'أكثر الموضوعات احتياجاً للشرح',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...weakTopics.take(4).map((entry) {
                            final col = entry.value >= 85
                                ? AppColors.mastered
                                : entry.value >= 50
                                    ? AppColors.partial
                                    : AppColors.urgent;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          entry.key,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${entry.value.round()}%',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: col,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: entry.value / 100.0,
                                      minHeight: 8,
                                      backgroundColor: isDark
                                          ? Colors.white12
                                          : const Color(0xFFE2E8F0),
                                      color: col,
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
                const Text(
                  'سجل جلسات الطلاب',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...sessions.map((ses) {
                  final dateStr =
                      DateFormat('yyyy/MM/dd • HH:mm').format(ses.completedAt);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SessionReportScreen(
                              store: store,
                              session: ses,
                              isTeacherView: true,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ses.studentName,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          ses.bankTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: isDark
                                                ? Colors.white60
                                                : AppColors.textSecondaryLight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  MasteryBadge(
                                    level: ses.overallLevel,
                                    compact: true,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${ses.overallScore.round()}%',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color:
                                          AppColors.forMastery(ses.overallLevel),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              CategoryBreakdownBar(
                                mastered: ses.masteredCount,
                                partial: ses.partialCount,
                                urgent: ses.urgentCount,
                                showLegend: false,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Icon(Icons.schedule_rounded,
                                      size: 14,
                                      color: isDark
                                          ? Colors.white54
                                          : AppColors.textSecondaryLight),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${ses.formattedDuration} • $dateStr',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isDark
                                          ? Colors.white54
                                          : AppColors.textSecondaryLight,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: () => PdfReportService
                                        .shareOrPrintSessionPdf(ses),
                                    icon: const Icon(
                                        Icons.picture_as_pdf_rounded,
                                        size: 16),
                                    label: const Text('PDF'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
