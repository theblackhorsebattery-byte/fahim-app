import 'package:flutter/material.dart';
import '../../data/app_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/score_ring.dart';
import '../banks/bank_detail_screen.dart';
import '../banks/banks_list_screen.dart';

class TeacherHomeScreen extends StatelessWidget {
  final AppStore store;
  final VoidCallback onOpenBanks;
  final VoidCallback onOpenReports;

  const TeacherHomeScreen({
    super.key,
    required this.store,
    required this.onOpenBanks,
    required this.onOpenReports,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sessions = store.sessions;
    final avgClassScore = sessions.isEmpty
        ? 0.0
        : sessions.fold<double>(0, (acc, s) => acc + s.overallScore) /
            sessions.length;
    final studentNames = sessions.map((s) => s.studentName).toSet().length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'مرحباً ${store.profile.name}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              'لوحة المعلم • إدارة البنوك والتقارير',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF312E81), AppColors.secondary, Color(0xFF0F766E)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ملخص أداء الطلاب',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${store.banks.length} بنوك • ${store.questions.length} سؤالاً',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$studentNames طلاب • ${sessions.length} تقارير مسجلة',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () =>
                            BanksListScreen.showCreateBankDialog(context, store),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.secondary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('إنشاء بنك جديد'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: ScoreRing(
                    score: avgClassScore,
                    size: 92,
                    strokeWidth: 9,
                    subtitle: 'متوسط',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick stats row
          Row(
            children: [
              Expanded(
                child: _TeacherStatCard(
                  icon: Icons.library_books_rounded,
                  label: 'بنوك الأسئلة',
                  value: '${store.banks.length}',
                  color: AppColors.primary,
                  onTap: onOpenBanks,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TeacherStatCard(
                  icon: Icons.groups_rounded,
                  label: 'التقارير الواردة',
                  value: '${sessions.length}',
                  color: AppColors.secondary,
                  onTap: onOpenReports,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              const Text(
                'بنوكك ورموز المشاركة',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton(onPressed: onOpenBanks, child: const Text('إدارة')),
            ],
          ),
          const SizedBox(height: 8),
          ...store.banks.take(4).map((bank) {
            final qs = store.questionsForBank(bank.id);
            final color = Color(bank.colorValue);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          BankDetailScreen(store: store, bankId: bank.id),
                    ),
                  ),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.folder_copy_rounded, color: color),
                  ),
                  title: Text(
                    bank.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  subtitle: Text(
                    '${qs.length} أسئلة • رمز المشاركة: ${bank.shareCode}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.share_rounded, size: 20),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),

          Row(
            children: [
              const Text(
                'أحدث نتائج الطلاب',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton(onPressed: onOpenReports, child: const Text('التفاصيل')),
            ],
          ),
          const SizedBox(height: 8),
          ...sessions.take(3).map((ses) {
            final color = ses.overallScore >= 85
                ? AppColors.mastered
                : ses.overallScore >= 50
                    ? AppColors.partial
                    : AppColors.urgent;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  onTap: onOpenReports,
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.14),
                    child: Text(
                      '${ses.overallScore.round()}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                  title: Text(
                    ses.studentName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${ses.bankTitle} • ${ses.formattedDuration}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_left_rounded),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _TeacherStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _TeacherStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
