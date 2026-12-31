import 'package:flutter/material.dart';
import '../../data/app_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_chart.dart';
import '../../widgets/score_ring.dart';
import '../assessment/quiz_session_screen.dart';
import '../banks/bank_detail_screen.dart';

class StudentHomeScreen extends StatelessWidget {
  final AppStore store;
  final VoidCallback onOpenBanks;
  final VoidCallback onOpenReview;

  const StudentHomeScreen({
    super.key,
    required this.store,
    required this.onOpenBanks,
    required this.onOpenReview,
  });

  Future<void> _showJoinDialog(BuildContext context) async {
    final controller = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('انضمام لبنك أسئلة المعلم'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'أدخل رمز البنك القصير (مثال: BIO-402) أو الصق رمز المشاركة الكامل القادم من المعلم (FAHIM-BANK:...).',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(
                hintText: 'BIO-402 أو FAHIM-BANK:...',
                prefixIcon: Icon(Icons.qr_code_rounded),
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
            child: const Text('انضمام'),
          ),
        ],
      ),
    );
    if (res == null || !context.mounted) return;
    final result = await store.joinBankByCode(res);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
    if (result.bank != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BankDetailScreen(store: store, bankId: result.bank!.id),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final urgent = store.urgentQuestions;
    final partial = store.partialQuestions;
    final mastered = store.masteredQuestions;
    final unseen = store.unseenQuestions;
    final overall = store.overallMasteryPercent;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'أهلاً ${store.profile.name} 👋',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              'وضع الطالب • التقييم الدلالي الذكي',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: IconButton.filledTonal(
              onPressed: () => _showJoinDialog(context),
              tooltip: 'الانضمام برمز المعلم',
              icon: const Icon(Icons.link_rounded),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Hero Mastery Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary, Color(0xFF0D9488)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'مؤشر الاستيعاب العام',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        overall >= 85
                            ? 'أداء ممتاز ومتقن!'
                            : overall >= 50
                                ? 'تقدّم جيد جداً، واصل!'
                                : urgent.isNotEmpty
                                    ? 'لديك نقاط تحتاج مراجعة عاجلة'
                                    : 'ابدأ أول جلسة تقييم الآن',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _HeroMiniChip(
                            label: '${store.questions.length} سؤال',
                            icon: Icons.help_outline_rounded,
                          ),
                          _HeroMiniChip(
                            label: '${store.banks.length} بنوك',
                            icon: Icons.folder_outlined,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: ScoreRing(
                    score: overall,
                    size: 98,
                    strokeWidth: 9,
                    subtitle: 'استيعاب',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick actions row
          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  title: 'انضم لبنك المعلم',
                  subtitle: 'أدخل رمز الاختبار',
                  icon: Icons.qr_code_scanner_rounded,
                  color: AppColors.secondary,
                  onTap: () => _showJoinDialog(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionCard(
                  title: 'مراجعة العاجلة',
                  subtitle: urgent.isEmpty
                      ? 'لا توجد أسئلة عاجلة'
                      : '${urgent.length} أسئلة الآن',
                  icon: Icons.bolt_rounded,
                  color: urgent.isNotEmpty ? AppColors.urgent : AppColors.mastered,
                  onTap: () {
                    if (urgent.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizSessionScreen(
                            store: store,
                            bankTitle: 'مراجعة الأسئلة العاجلة',
                            bankId: urgent.first.bankId,
                            subject: 'مراجعة ذكية',
                            questions: urgent,
                            isWeakRetry: true,
                          ),
                        ),
                      );
                    } else {
                      onOpenReview();
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Mastery breakdown card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pie_chart_outline_rounded,
                          size: 20, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Text(
                        'توزيع مستوى الإتقان',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: onOpenReview,
                        child: const Text('خطة المراجعة'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CategoryBreakdownBar(
                    mastered: mastered.length,
                    partial: partial.length,
                    urgent: urgent.length,
                    unseen: unseen.length,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Banks section
          Row(
            children: [
              const Text(
                'بنوك الأسئلة المتاحة',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onOpenBanks,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('عرض الكل'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...store.banks.take(4).map((bank) {
            final qs = store.questionsForBank(bank.id);
            final mastery = store.bankMasteryPercent(bank.id);
            final bankColor = Color(bank.colorValue);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          BankDetailScreen(store: store, bankId: bank.id),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: bankColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            bank.isTeacherBank
                                ? Icons.menu_book_rounded
                                : Icons.auto_stories_rounded,
                            color: bankColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bank.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${bank.subject} • ${qs.length} أسئلة • رمز: ${bank.shareCode}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white60
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              qs.any((q) => q.lastScore != null)
                                  ? '${mastery.round()}%'
                                  : 'جديد',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: qs.any((q) => q.lastScore != null)
                                    ? (mastery >= 85
                                        ? AppColors.mastered
                                        : mastery >= 50
                                            ? AppColors.partial
                                            : AppColors.urgent)
                                    : AppColors.unseen,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Icon(Icons.chevron_left_rounded, size: 18),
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

class _HeroMiniChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _HeroMiniChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark
                            ? Colors.white60
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
