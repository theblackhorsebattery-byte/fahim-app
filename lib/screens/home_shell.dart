import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../models/user_role.dart';
import 'banks/banks_list_screen.dart';
import 'settings/settings_screen.dart';
import 'student/review_plan_screen.dart';
import 'student/student_home_screen.dart';
import 'teacher/teacher_home_screen.dart';
import 'teacher/teacher_reports_screen.dart';

class HomeShell extends StatefulWidget {
  final AppStore store;

  const HomeShell({super.key, required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _navigateToTab(int tab) {
    setState(() => _index = tab);
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = widget.store.profile.role == UserRole.teacher;
    final screens = isTeacher
        ? [
            TeacherHomeScreen(
              store: widget.store,
              onOpenBanks: () => _navigateToTab(1),
              onOpenReports: () => _navigateToTab(2),
            ),
            BanksListScreen(store: widget.store),
            TeacherReportsScreen(store: widget.store),
            SettingsScreen(store: widget.store),
          ]
        : [
            StudentHomeScreen(
              store: widget.store,
              onOpenBanks: () => _navigateToTab(1),
              onOpenReview: () => _navigateToTab(2),
            ),
            BanksListScreen(store: widget.store),
            ReviewPlanScreen(store: widget.store),
            SettingsScreen(store: widget.store),
          ];

    final safeIndex = _index.clamp(0, screens.length - 1);

    final destinations = isTeacher
        ? const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.library_books_outlined),
              selectedIcon: Icon(Icons.library_books_rounded),
              label: 'بنوك الأسئلة',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics_rounded),
              label: 'التقارير',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'الإعدادات',
            ),
          ]
        : [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'الرئيسية',
            ),
            const NavigationDestination(
              icon: Icon(Icons.library_books_outlined),
              selectedIcon: Icon(Icons.library_books_rounded),
              label: 'بنوك الأسئلة',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: widget.store.urgentQuestions.isNotEmpty,
                label: Text('${widget.store.urgentQuestions.length}'),
                child: const Icon(Icons.auto_awesome_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: widget.store.urgentQuestions.isNotEmpty,
                label: Text('${widget.store.urgentQuestions.length}'),
                child: const Icon(Icons.auto_awesome_rounded),
              ),
              label: 'المراجعة',
            ),
            const NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'الإعدادات',
            ),
          ];

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}
