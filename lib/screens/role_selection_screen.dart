import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models/user_role.dart';
import '../theme/app_theme.dart';

class RoleSelectionScreen extends StatefulWidget {
  final AppStore store;
  final bool isSwitching;

  const RoleSelectionScreen({
    super.key,
    required this.store,
    this.isSwitching = false,
  });

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  late UserRole _selectedRole;
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.store.profile.role;
    _nameController = TextEditingController(
      text: widget.store.profile.hasCompletedOnboarding
          ? widget.store.profile.name
          : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    await widget.store.completeOnboarding(
      name: _nameController.text,
      role: _selectedRole,
    );
    if (widget.isSwitching && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF0B1F22), AppColors.bgDark]
                : [const Color(0xFFE6F4F1), AppColors.bgLight],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.isSwitching)
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_forward_rounded),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.secondary],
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
                        child: const Icon(
                          Icons.psychology_alt_rounded,
                          size: 42,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'مرحباً بك في فَهيم',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'منصة التقييم الدلالي الذكي لقياس الفهم الحقيقي بالصوت والكتابة',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: isDark
                            ? Colors.white70
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'اختر دورك في التطبيق:',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RoleCard(
                      role: UserRole.student,
                      selected: _selectedRole == UserRole.student,
                      icon: Icons.school_rounded,
                      accentColor: AppColors.primary,
                      onTap: () =>
                          setState(() => _selectedRole = UserRole.student),
                    ),
                    const SizedBox(height: 12),
                    _RoleCard(
                      role: UserRole.teacher,
                      selected: _selectedRole == UserRole.teacher,
                      icon: Icons.cast_for_education_rounded,
                      accentColor: AppColors.secondary,
                      onTap: () =>
                          setState(() => _selectedRole = UserRole.teacher),
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: _nameController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: _selectedRole == UserRole.teacher
                            ? 'اسم المعلم (اختياري)'
                            : 'اسم الطالب (اختياري)',
                        hintText: _selectedRole == UserRole.teacher
                            ? 'مثال: أ. محمود عبد الرحمن'
                            : 'مثال: يوسف أحمد',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _continue,
                      icon: const Icon(Icons.rocket_launch_rounded),
                      label: Text(
                        widget.isSwitching
                            ? 'حفظ والتبديل الآن'
                            : 'ابدأ رحلة التقييم الذكي',
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: _selectedRole == UserRole.teacher
                            ? AppColors.secondary
                            : AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.offline_bolt_rounded,
                          size: 16,
                          color: isDark ? Colors.white54 : AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'يعمل فوراً بدون إنترنت • يدعم العربية والفصحى والدارجة',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white54
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final UserRole role;
  final bool selected;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _RoleCard({
    required this.role,
    required this.selected,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: isDark ? 0.2 : 0.08)
              : (isDark ? AppColors.surfaceDark : Colors.white),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? accentColor
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: selected
                    ? accentColor
                    : accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : accentColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'دور ال${role.arabicLabel}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: selected ? accentColor : null,
                        ),
                      ),
                      const Spacer(),
                      if (selected)
                        Icon(
                          Icons.check_circle_rounded,
                          color: accentColor,
                          size: 22,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    role.description,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: isDark
                          ? Colors.white70
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
