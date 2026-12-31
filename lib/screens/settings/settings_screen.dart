import 'package:flutter/material.dart';
import '../../data/app_store.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../role_selection_screen.dart';

class SettingsScreen extends StatefulWidget {
  final AppStore store;

  const SettingsScreen({super.key, required this.store});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiKeyController;
  bool _hideKey = true;

  @override
  void initState() {
    super.initState();
    _apiKeyController =
        TextEditingController(text: widget.store.profile.geminiApiKey);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveApiKey() async {
    await widget.store.updateProfile(
      widget.store.profile.copyWith(geminiApiKey: _apiKeyController.text.trim()),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_apiKeyController.text.trim().isEmpty
            ? 'تم التحويل إلى محرك التقييم الدلالي المحلي (بدون إنترنت).'
            : 'تم حفظ مفتاح Gemini API لتفعيل التقييم بالذكاء الاصطناعي السحابي!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.store.profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Profile card
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: profile.role == UserRole.teacher
                    ? AppColors.secondary.withValues(alpha: 0.14)
                    : AppColors.primary.withValues(alpha: 0.14),
                child: Icon(
                  profile.role == UserRole.teacher
                      ? Icons.cast_for_education_rounded
                      : Icons.school_rounded,
                  color: profile.role == UserRole.teacher
                      ? AppColors.secondary
                      : AppColors.primary,
                ),
              ),
              title: Text(
                profile.name,
                style:
                    const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
              ),
              subtitle: Text('الدور الحالي: ${profile.role.arabicLabel}'),
              trailing: OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RoleSelectionScreen(
                      store: widget.store,
                      isSwitching: true,
                    ),
                  ),
                ),
                child: const Text('تبديل الدور'),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Voice dialect
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.mic_rounded, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'لهجة الإجابة الصوتية الافتراضية',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: kArabicDialects
                            .any((d) => d.localeId == profile.defaultDialect)
                        ? profile.defaultDialect
                        : 'ar_EG',
                    items: kArabicDialects
                        .map((d) => DropdownMenuItem(
                              value: d.localeId,
                              child: Text('${d.label} (${d.subtitle})'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        widget.store.updateProfile(
                          profile.copyWith(defaultDialect: val),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // AI Evaluation Engine
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          color: AppColors.secondary),
                      SizedBox(width: 8),
                      Text(
                        'محرك التقييم الدلالي بالذكاء الاصطناعي',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    profile.geminiApiKey.isEmpty
                        ? 'الوضع الحالي: محرك التقييم الدلالي المحلي (يعمل 100% بدون إنترنت ومجاني بالكامل).'
                        : 'الوضع الحالي: Gemini 2.5 Flash السحابي مع احتياطي تلقائي للمحرك المحلي.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? Colors.white70
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _hideKey,
                    decoration: InputDecoration(
                      labelText: 'مفتاح Gemini API (اختياري)',
                      hintText: 'AIza...',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _hideKey = !_hideKey),
                        icon: Icon(_hideKey
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ElevatedButton.icon(
                      onPressed: _saveApiKey,
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text('حفظ الإعداد'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Appearance & data
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_rounded),
                  title: const Text('الوضع الليلي'),
                  value: profile.isDarkMode,
                  onChanged: (v) => widget.store.updateProfile(
                    profile.copyWith(isDarkMode: v),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded,
                      color: AppColors.urgent),
                  title: const Text('استعادة البيانات التجريبية'),
                  subtitle:
                      const Text('إعادة تحميل بنوك الأسئلة والتقارير الافتراضية'),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('استعادة البيانات التجريبية؟'),
                        content: const Text(
                          'سيتم استبدال البنوك والأسئلة الحالية بالمحتوى التجريبي الابتدائي.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('إلغاء'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.urgent,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('استعادة'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await widget.store.resetDemoData();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تمت استعادة البيانات التجريبية بنجاح.'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'تطبيق فَهيم — الإصدار 1.0.0\nالتقييم الدلالي والاستيعاب الذكي',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
