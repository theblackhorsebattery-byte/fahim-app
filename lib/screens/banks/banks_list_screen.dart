import 'package:flutter/material.dart';
import '../../data/app_store.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_chart.dart';
import 'bank_detail_screen.dart';

class BanksListScreen extends StatefulWidget {
  final AppStore store;

  const BanksListScreen({super.key, required this.store});

  static Future<void> showCreateBankDialog(
    BuildContext context,
    AppStore store,
  ) async {
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController(text: 'العلوم');
    final descCtrl = TextEditingController();
    int selectedColor = AppColors.bankPalette.first;

    const subjects = [
      'العلوم',
      'الفيزياء',
      'الكيمياء',
      'الرياضيات',
      'التاريخ',
      'الجغرافيا',
      'اللغة العربية',
      'اللغة الإنجليزية',
      'عام',
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('إنشاء بنك أسئلة جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان البنك *',
                    hintText: 'مثال: مراجعة الفصل الثاني - الفيزياء',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: subjects.contains(subjectCtrl.text)
                      ? subjectCtrl.text
                      : 'عام',
                  decoration: const InputDecoration(labelText: 'المادة الدراسية'),
                  items: subjects
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) subjectCtrl.text = v;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'وصف مختصر (اختياري)',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'لون البطاقة:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppColors.bankPalette.map((c) {
                    final selected = c == selectedColor;
                    return InkWell(
                      onTap: () => setModalState(() => selectedColor = c),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: Colors.black87, width: 2.5)
                              : null,
                        ),
                        child: selected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 16)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final bank = await store.createBank(
                  title: titleCtrl.text,
                  subject: subjectCtrl.text,
                  description: descCtrl.text,
                  colorValue: selectedColor,
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        BankDetailScreen(store: store, bankId: bank.id),
                  ),
                );
              },
              child: const Text('إنشاء'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  State<BanksListScreen> createState() => _BanksListScreenState();
}

class _BanksListScreenState extends State<BanksListScreen> {
  String _query = '';
  String _subjectFilter = 'الكل';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final allSubjects = {
      'الكل',
      ...widget.store.banks.map((b) => b.subject),
    }.toList();

    final filtered = widget.store.banks.where((b) {
      final matchesSubject =
          _subjectFilter == 'الكل' || b.subject == _subjectFilter;
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          b.title.toLowerCase().contains(q) ||
          b.subject.toLowerCase().contains(q) ||
          b.shareCode.toLowerCase().contains(q);
      return matchesSubject && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('بنوك الأسئلة'),
        actions: [
          if (widget.store.profile.role == UserRole.student)
            TextButton.icon(
              onPressed: () => _showJoinDialog(context),
              icon: const Icon(Icons.link_rounded, size: 18),
              label: const Text('انضمام'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            BanksListScreen.showCreateBankDialog(context, widget.store),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('بنك جديد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'ابحث باسم البنك أو المادة أو الرمز...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: allSubjects.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final sub = allSubjects[idx];
                final selected = sub == _subjectFilter;
                return ChoiceChip(
                  label: Text(sub),
                  selected: selected,
                  onSelected: (_) => setState(() => _subjectFilter = sub),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('لا توجد بنوك أسئلة مطابقة لبحثك.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final bank = filtered[idx];
                      final qs = widget.store.questionsForBank(bank.id);
                      final color = Color(bank.colorValue);
                      final mastered = qs
                          .where((q) => q.masteryLevel.name == 'mastered')
                          .length;
                      final partial = qs
                          .where((q) => q.masteryLevel.name == 'partial')
                          .length;
                      final urgent = qs
                          .where((q) => q.masteryLevel.name == 'urgent')
                          .length;
                      final unseen = qs
                          .where((q) => q.masteryLevel.name == 'unseen')
                          .length;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BankDetailScreen(
                                  store: widget.store,
                                  bankId: bank.id,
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
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          bank.isTeacherBank
                                              ? Icons.school_rounded
                                              : Icons.auto_stories_rounded,
                                          color: color,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              bank.title,
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              '${bank.subject} • ${bank.teacherName}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: isDark
                                                    ? Colors.white60
                                                    : AppColors
                                                        .textSecondaryLight,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          bank.shareCode,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (bank.description.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      bank.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: isDark
                                            ? Colors.white70
                                            : AppColors.textSecondaryLight,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  if (qs.isNotEmpty)
                                    CategoryBreakdownBar(
                                      mastered: mastered,
                                      partial: partial,
                                      urgent: urgent,
                                      unseen: unseen,
                                    )
                                  else
                                    Text(
                                      'لا توجد أسئلة بعد — اضغط للإضافة أو الاستيراد.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: color,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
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

  Future<void> _showJoinDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('انضمام لبنك المعلم'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          minLines: 1,
          decoration: const InputDecoration(
            hintText: 'أدخل رمز BIO-402 أو الصق FAHIM-BANK:...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('انضمام'),
          ),
        ],
      ),
    );
    if (res == null || !context.mounted) return;
    final out = await widget.store.joinBankByCode(res);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(out.message)));
    if (out.bank != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              BankDetailScreen(store: widget.store, bankId: out.bank!.id),
        ),
      );
    }
  }
}
