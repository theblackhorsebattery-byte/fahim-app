import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'data/app_store.dart';
import 'screens/home_shell.dart';
import 'screens/role_selection_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.init();
  runApp(FahimApp(store: store));
}

class FahimApp extends StatelessWidget {
  final AppStore store;

  const FahimApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'فَهيم — تقييم الاستيعاب الذكي',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar', 'EG'),
          supportedLocales: const [
            Locale('ar', 'EG'),
            Locale('ar'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode:
              store.profile.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: store.profile.hasCompletedOnboarding
              ? HomeShell(store: store)
              : RoleSelectionScreen(store: store),
        );
      },
    );
  }
}
