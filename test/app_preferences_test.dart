import 'package:flutter_test/flutter_test.dart';
import 'package:radiologist_ai/core/app_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    await AppPreferences.reset();
  });

  test('all preferences including language persist and load()', () async {
    AppPreferences.languageCode = 'en';
    AppPreferences.includeXrayImageInPdf = false;
    AppPreferences.includeGradCamInPdf = true;
    AppPreferences.showModelScores = false;
    AppPreferences.confirmBeforeDelete = false;

    await AppPreferences.save();

    AppPreferences.languageCode = 'ar';
    AppPreferences.includeXrayImageInPdf = true;
    AppPreferences.includeGradCamInPdf = false;
    AppPreferences.showModelScores = true;
    AppPreferences.confirmBeforeDelete = true;

    await AppPreferences.load();

    expect(AppPreferences.languageCode, 'en');
    expect(AppPreferences.includeXrayImageInPdf, isFalse);
    expect(AppPreferences.includeGradCamInPdf, isTrue);
    expect(AppPreferences.showModelScores, isFalse);
    expect(AppPreferences.confirmBeforeDelete, isFalse);
  });

  test('reset restores Arabic and all documented defaults', () async {
    AppPreferences.languageCode = 'en';
    AppPreferences.includeXrayImageInPdf = false;
    AppPreferences.includeGradCamInPdf = true;
    AppPreferences.showModelScores = false;
    AppPreferences.confirmBeforeDelete = false;

    await AppPreferences.reset();

    AppPreferences.languageCode = 'en';
    AppPreferences.includeXrayImageInPdf = false;
    AppPreferences.includeGradCamInPdf = true;
    AppPreferences.showModelScores = false;
    AppPreferences.confirmBeforeDelete = false;

    await AppPreferences.load();

    expect(AppPreferences.languageCode, 'ar');
    expect(AppPreferences.includeXrayImageInPdf, isTrue);
    expect(AppPreferences.includeGradCamInPdf, isFalse);
    expect(AppPreferences.showModelScores, isTrue);
    expect(AppPreferences.confirmBeforeDelete, isTrue);
  });
}
