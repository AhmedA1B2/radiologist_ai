import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:radiologist_ai/auth/log_in.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/core/app_strings.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/dashboard/main_dashboard.dart';
import 'package:radiologist_ai/dashboard/view_dashboard.dart';
import 'package:radiologist_ai/pages/about_page.dart';
import 'package:radiologist_ai/pages/settings_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPreferences.load();
  runApp(const MedicalXRayApp());
}

Color inkWellColor = AppColors.slateGrey;
int thisIndex = 0;

class MedicalXRayApp extends StatelessWidget {
  const MedicalXRayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppPreferences.revision,
      builder: (context, revision, child) {
        return MaterialApp(
          title: AppStrings.t('app_title'),
          debugShowCheckedModeBanner: false,
          locale: Locale(AppPreferences.languageCode),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.cyanAccent,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: AppColors.navyDark,
            primaryColor: AppColors.cyanAccent,
            useMaterial3: true,
            fontFamily: 'Segoe UI',
          ),
          home: const LoginPage(),
          routes: {
            'main_dashboard': (context) => const MainDashboard(),
            'view_dashboard': (context) => ViewDashboard(),
            'settings_page': (context) => SettingsPage(),
            'about_page': (context) => AboutPage(),
          },
        );
      },
    );
  }
}
