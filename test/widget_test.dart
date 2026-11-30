import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/main.dart';
import 'package:radiologist_ai/pages/settings_page.dart';

void main() {
  testWidgets('login screen supports Arabic and English on launch', (
    WidgetTester tester,
  ) async {
    AppPreferences.languageCode = 'ar';
    await tester.pumpWidget(const MedicalXRayApp());
    await tester.pumpAndSettle();

    expect(find.text('مرحباً بعودتك'), findsOneWidget);
    expect(find.text('اسم المستخدم'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);

    // Recreate the app as it would be after loading a saved English preference.
    await tester.pumpWidget(const SizedBox.shrink());
    AppPreferences.languageCode = 'en';
    await tester.pumpWidget(const MedicalXRayApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('settings language selector switches the page and sidebar', (
    WidgetTester tester,
  ) async {
    AppPreferences.languageCode = 'ar';
    await tester.pumpWidget(
      const MaterialApp(home: SettingsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('لغة التطبيق'), findsOneWidget);
    expect(find.text('إعدادات التطبيق'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);

    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(AppPreferences.languageCode, 'en');
    expect(find.text('Application settings'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Records'), findsOneWidget);

    await AppPreferences.reset();
  });
}
