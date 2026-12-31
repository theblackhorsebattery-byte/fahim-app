import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/app_store.dart';
import '../../models/question.dart';
import '../../models/question_bank.dart';
import '../../services/import_export_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mastery_badge.dart';
import '../assessment/quiz_session_screen.dart';
import 'add_edit_question_screen.dart';
import 'import_questions_screen.dart';

class BankDetailScreen extends StatefulWidget {
  final AppStore store;
  final String bankId;

  const BankDetailScreen({
    super.key,
    required this.store,
    required this.bankId,
  });

  @override
  State<BankDetailScreen> createState() => _BankDetailScreenState();
}

class _BankDetailScreenState extends State<BankDetailScreen> {
  String _unitFilter = 'الكل';

  void _showShareDialog(QuestionBank bank, List<Question> qs) {
    final shareString = ImportExportService.encodeBankForShare(bank, qs);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مشاركة بنك الأسئلة مع الطلاب'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Text(
                      'الرمز المختصر للبنك',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      bank.shareCode,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'لمشاركة جميع الأسئلة مع الطلاب عبر واتساب أو تيليجرام (بدون الحاجة لسيرفر): اضغط «مشاركة الكود الكامل»، ثم يضغط الطالب «انضمام» ويلصقه.',
                style: TextStyle(fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 10),
              Text(
                'عدد الأسئلة المضمّنة: ${qs.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: shareString));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم نسخ كود البنك الكامل للحافظة!'),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('نسخ الكود'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(
                  subject: bank.title,
                  text:
                      'انضم إلى بنك أسئلة «${bank.title}» على تطبيق فَهيم (${qs.length} سؤالاً).\nالرمز المختصر: ${bank.shareCode}\n\nانسخ الرمز التالي والصقه داخل خيار «انضمام لبنك المعلم»:\n$shareString',
                ),
              );
            },
            icon: const Icon(Icons.share_rounded, size: 17),
            label: const Text('مشاركة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bank = widget.store.bankById(widget.bankId);
    if (bank == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('تم حذف هذا البنك.')),
      );
    }

    final allQuestions = widget.store.questionsForBank(bank.id);
    final units = {'الكل', ...allQuestions.map((q) => q.unitTag)}.toList();
    final filtered = _unitFilter == 'الكل'
        ? allQuestions
        : allQuestions.where((q) => q.unitTag == _unitFilter).toList();
    final weakQs = allQuestions
        .where((q) =>
            q.masteryLevel == MasteryLevel.urgent ||
            q.masteryLevel == MasteryLevel.partial)
        .toList();
    final color = Color(bank.colorValue);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          bank.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'مشاركة رمز البنك',
            onPressed: () => _showShareDialog(bank, allQuestions),
            icon: const Icon(Icons.share_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'import') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ImportQuestionsScreen(
                      store: widget.store,
                      bank: bank,
                    ),
                  ),
                );
              } else if (value == 'delete') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('حذف البنك؟'),
                    content: const Text(
                        'سيتم حذف البنك وجميع الأسئلة المرتبطة به نهائياً.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('إلغاء'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.urgent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('حذف'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await widget.store.deleteBank(bank.id);
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    Icon(Icons.description_rounded, size: 19),
                    SizedBox(width: 8),
                    Text('استيراد ملف TXT / Excel / CSV / PDF'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded,
                        size: 19, color: AppColors.urgent),
                    SizedBox(width: 8),
                    Text('حذف البنك', style: TextStyle(color: AppColors.urgent)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddEditQuestionScreen(
              store: widget.store,
              bankId: bank.id,
            ),
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('إضافة سؤال'),
      ),
      body: Column(
        children: [
          // Top action banner
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.22 : 0.1),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${bank.subject} • ${allQuestions.length} أسئلة • الرمز: ${bank.shareCode}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : color,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ImportQuestionsScreen(
                              store: widget.store,
                              bank: bank,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.description_rounded, size: 17),
                        label: const Text('استيراد TXT'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: filtered.isEmpty
                              ? null
                              : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => QuizSessionScreen(
                                        store: widget.store,
                                        bankId: bank.id,
                                        bankTitle: bank.title,
                                        subject: bank.subject,
                                        questions: filtered,
                                      ),
                                    ),
                                  ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: color,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('ابدأ التقييم الآن'),
                        ),
                      ),
                      if (weakQs.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuizSessionScreen(
                                store: widget.store,
                                bankId: bank.id,
                                bankTitle: '${bank.title} (الضعيفة)',
                                subject: bank.subject,
                                questions: weakQs,
                                isWeakRetry: true,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.replay_rounded, size: 17),
                          label: Text('الضعيفة (${weakQs.length})'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (units.length > 1)
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: units.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final u = units[i];
                  return ChoiceChip(
                    label: Text(u),
                    selected: u == _unitFilter,
                    onSelected: (_) => setState(() => _unitFilter = u),
                  );
                },
              ),
            ),
          const SizedBox(height: 8),

          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.quiz_outlined,
                              size: 56, color: Colors.grey),
                          const SizedBox(height: 10),
                          const Text(
                            'لا توجد أسئلة في هذا البنك بعد',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'يمكنك الإضافة يدوياً أو استيراد Excel / CSV / PDF أو تحويل ملاحظاتك النصية.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (_, idx) {
                      final q = filtered[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddEditQuestionScreen(
                                  store: widget.store,
                                  bankId: bank.id,
                                  existingQuestion: q,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      MasteryBadge(
                                        level: q.masteryLevel,
                                        compact: true,
                                      ),
                                      const SizedBox(width: 6),
                                      DifficultyBadge(difficulty: q.difficulty),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          q.unitTag,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isDark
                                                ? Colors.white60
                                                : AppColors.textSecondaryLight,
                                          ),
                                        ),
                                      ),
                                      if (q.lastScore != null)
                                        Text(
                                          '${q.lastScore!.round()}%',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.forMastery(
                                                q.masteryLevel),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    q.text,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'الإجابة النموذجية: ${q.modelAnswer}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? Colors.white70
                                          : AppColors.textSecondaryLight,
                                    ),
                                  ),
                                  if (q.keyElements.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: q.keyElements
                                          .take(4)
                                          .map(
                                            (k) => Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? Colors.white10
                                                    : const Color(0xFFF1F5F9),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                k,
                                                style: const TextStyle(
                                                    fontSize: 11),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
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
