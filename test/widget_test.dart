import 'package:flutter_test/flutter_test.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/main.dart';

void main() {
  testWidgets('login screen follows the selected app language', (
    WidgetTester tester,
  ) async {
    AppPreferences.languageCode = 'ar';
    await tester.pumpWidget(const MedicalXRayApp());
    await tester.pumpAndSettle();

    expect(find.text('مرحباً بعودتك'), findsOneWidget);
    expect(find.text('اسم المستخدم'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);

    AppPreferences.languageCode = 'en';
    AppPreferences.notifyChanged();
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
