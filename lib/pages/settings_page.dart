import 'package:flutter/material.dart';
import 'package:radiologist_ai/body_of_main_view/sidebar.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/core/app_strings.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _saving = false;

  Future<void> _saveSetting({
    required bool previousValue,
    required bool newValue,
    required ValueChanged<bool> updateValue,
  }) async {
    if (_saving || previousValue == newValue) return;

    setState(() {
      updateValue(newValue);
      _saving = true;
    });

    try {
      await AppPreferences.save();

      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('saved_ok'))),
      );
    } catch (error) {
      // Restore the in-memory value even if the settings page was closed
      // while the asynchronous file write was running.
      updateValue(previousValue);
      AppPreferences.notifyChanged();

      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('save_failed', params: {'error': error})),
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _saveLanguage(String? nextLanguage) async {
    if (_saving || nextLanguage == null ||
        !const ['ar', 'en'].contains(nextLanguage) ||
        nextLanguage == AppPreferences.languageCode) {
      return;
    }

    final previousLanguage = AppPreferences.languageCode;
    setState(() {
      AppPreferences.languageCode = nextLanguage;
      _saving = true;
    });

    try {
      await AppPreferences.save();
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('language_saved'))),
      );
    } catch (error) {
      AppPreferences.languageCode = previousLanguage;
      AppPreferences.notifyChanged();
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('save_failed', params: {'error': error})),
        ),
      );
    }
  }

  Widget _buildLanguageSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.035),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: AppColors.panelTint,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.language_rounded, color: AppColors.cyanAccentDark, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('language_title'),
                  style: const TextStyle(
                    color: AppColors.slateGrey,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  AppStrings.t('language_description'),
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.panelSoft,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButton<String>(
              value: AppPreferences.languageCode,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(12),
              onChanged: _saving ? null : _saveLanguage,
              items: [
                DropdownMenuItem(value: 'ar', child: Text(AppStrings.t('arabic'))),
                DropdownMenuItem(value: 'en', child: Text(AppStrings.t('english'))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset() async {
    if (_saving) return;

    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: AppStrings.isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            AppStrings.t('reset_settings'),
            style: TextStyle(
              color: AppColors.slateGrey,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            AppStrings.t('reset_prompt'),
            style: TextStyle(color: AppColors.slateGrey, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppStrings.t('cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.cyanAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(AppStrings.t('reset_button')),
            ),
          ],
        ),
      ),
    );

    if (shouldReset != true || !mounted) return;

    final previousLanguageCode = AppPreferences.languageCode;

    final previousValues = <String, bool>{
      'includeXrayImageInPdf': AppPreferences.includeXrayImageInPdf,
      'includeGradCamInPdf': AppPreferences.includeGradCamInPdf,
      'showModelScores': AppPreferences.showModelScores,
      'confirmBeforeDelete': AppPreferences.confirmBeforeDelete,
    };

    setState(() => _saving = true);
    try {
      await AppPreferences.reset();
      if (!mounted) return;

      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('reset_success')),
        ),
      );
    } catch (error) {
      AppPreferences.includeXrayImageInPdf =
          previousValues['includeXrayImageInPdf']!;
      AppPreferences.includeGradCamInPdf =
          previousValues['includeGradCamInPdf']!;
      AppPreferences.showModelScores = previousValues['showModelScores']!;
      AppPreferences.confirmBeforeDelete =
          previousValues['confirmBeforeDelete']!;
      AppPreferences.languageCode = previousLanguageCode;
      AppPreferences.notifyChanged();

      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('reset_failed', params: {'error': error})),
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppPreferences.revision,
      builder: (context, revision, child) {
        return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: Row(
        children: [
          const Sidebar(),
          Expanded(
            flex: 7,
            child: Directionality(
              textDirection: AppStrings.isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(34, 30, 34, 34),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1150),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.panelTint,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      AppStrings.isArabic ? 'تخصيص النظام' : 'SYSTEM CONFIGURATION',
                                      style: const TextStyle(
                                        color: AppColors.cyanAccentDark,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 9),
                                  Text(
                                    AppStrings.t('settings_title'),
                                    style: TextStyle(
                                      color: AppColors.slateGrey,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    AppStrings.t('settings_subtitle'),
                                    style: TextStyle(
                                      color: Colors.blueGrey.shade500,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_saving)
                              Tooltip(
                                message: AppStrings.t('saving_settings'),
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppColors.cyanAccent,
                                  ),
                                ),
                              )
                            else
                              IconButton(
                                tooltip: AppStrings.t('reset_settings'),
                                onPressed: _saving ? null : _confirmReset,
                                icon: const Icon(
                                  Icons.restart_alt_rounded,
                                  color: AppColors.cyanAccentDark,
                                  size: 28,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 26),
                        _buildIntroCard(),
                        const SizedBox(height: 18),
                        _buildLanguageSelector(),
                        const SizedBox(height: 24),
                        _buildSectionTitle(
                          icon: Icons.auto_awesome_outlined,
                          title: AppStrings.t('settings_image_enhancement'),
                          subtitle: AppStrings.t('settings_image_enhancement_sub'),
                        ),
                        const SizedBox(height: 12),
                        _buildSettingTile(
                          icon: Icons.high_quality_outlined,
                          title: AppStrings.t('enhance_xray_title'),
                          description: AppStrings.t('enhance_xray_description'),
                          value: AppPreferences.enhanceXrayImages,
                          onChanged: _saving
                              ? null
                              : (value) => _saveSetting(
                                  previousValue: AppPreferences.enhanceXrayImages,
                                  newValue: value,
                                  updateValue: (next) =>
                                      AppPreferences.enhanceXrayImages = next,
                                ),
                        ),
                        const SizedBox(height: 24),
                        _buildSectionTitle(
                          icon: Icons.picture_as_pdf_outlined,
                          title: AppStrings.t('settings_reports'),
                          subtitle: AppStrings.t('settings_reports_sub'),
                        ),
                        const SizedBox(height: 12),
                        _buildSettingTile(
                          icon: Icons.image_outlined,
                          title: AppStrings.t('include_xray_title'),
                          description:
                              AppStrings.t('include_xray_description'),
                          value: AppPreferences.includeXrayImageInPdf,
                          onChanged: _saving
                              ? null
                              : (value) => _saveSetting(
                                  previousValue:
                                      AppPreferences.includeXrayImageInPdf,
                                  newValue: value,
                                  updateValue: (next) =>
                                      AppPreferences.includeXrayImageInPdf = next,
                                ),
                        ),
                        const SizedBox(height: 12),
                        _buildSettingTile(
                          icon: Icons.center_focus_strong_rounded,
                          title: AppStrings.t('include_gradcam_title'),
                          description:
                              AppStrings.t('include_gradcam_description'),
                          value: AppPreferences.includeGradCamInPdf,
                          onChanged: _saving
                              ? null
                              : (value) => _saveSetting(
                                  previousValue:
                                      AppPreferences.includeGradCamInPdf,
                                  newValue: value,
                                  updateValue: (next) =>
                                      AppPreferences.includeGradCamInPdf = next,
                                ),
                        ),
                        const SizedBox(height: 24),
                        _buildSectionTitle(
                          icon: Icons.analytics_outlined,
                          title: AppStrings.t('settings_ai'),
                          subtitle: AppStrings.t('settings_ai_sub'),
                        ),
                        const SizedBox(height: 12),
                        _buildSettingTile(
                          icon: Icons.percent_rounded,
                          title: AppStrings.t('show_scores_title'),
                          description:
                              AppStrings.t('show_scores_description'),
                          value: AppPreferences.showModelScores,
                          onChanged: _saving
                              ? null
                              : (value) => _saveSetting(
                                  previousValue: AppPreferences.showModelScores,
                                  newValue: value,
                                  updateValue: (next) =>
                                      AppPreferences.showModelScores = next,
                                ),
                        ),
                        const SizedBox(height: 24),
                        _buildSectionTitle(
                          icon: Icons.security_outlined,
                          title: AppStrings.t('settings_records'),
                          subtitle: AppStrings.t('settings_records_sub'),
                        ),
                        const SizedBox(height: 12),
                        _buildSettingTile(
                          icon: Icons.delete_outline_rounded,
                          title: AppStrings.t('confirm_delete_title'),
                          description:
                              AppStrings.t('confirm_delete_description'),
                          value: AppPreferences.confirmBeforeDelete,
                          onChanged: _saving
                              ? null
                              : (value) => _saveSetting(
                                  previousValue:
                                      AppPreferences.confirmBeforeDelete,
                                  newValue: value,
                                  updateValue: (next) =>
                                      AppPreferences.confirmBeforeDelete = next,
                                ),
                          warning: !AppPreferences.confirmBeforeDelete,
                        ),
                        const SizedBox(height: 24),
                        _buildNotice(),
                        const SizedBox(height: 22),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _saving ? null : _confirmReset,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(AppStrings.t('restore_defaults')),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.cyanAccentDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
        );
      },
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.slateGrey, AppColors.navyMid],
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.12),
            blurRadius: 21,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.cyanAccent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cyanAccent.withOpacity(0.35)),
            ),
            child: const Icon(Icons.tune_rounded, color: AppColors.cyanAccent, size: 29),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('settings_intro_title'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  AppStrings.t('settings_intro_description'),
                  style: const TextStyle(color: AppColors.textSecondary, height: 1.6, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _SettingsTag(
                      icon: Icons.translate_rounded,
                      label: AppStrings.isArabic ? 'عربي / English' : 'ARABIC / ENGLISH',
                    ),
                    _SettingsTag(
                      icon: Icons.picture_as_pdf_outlined,
                      label: AppStrings.isArabic ? 'تخصيص التقارير' : 'REPORT CONTROLS',
                    ),
                    _SettingsTag(
                      icon: Icons.memory_rounded,
                      label: AppStrings.isArabic ? 'إعدادات النماذج' : 'MODEL OPTIONS',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.cyanAccentDark, AppColors.cyanAccent],
            ),
            borderRadius: BorderRadius.circular(13),
            boxShadow: [
              BoxShadow(
                color: AppColors.cyanAccent.withOpacity(0.16),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.slateGrey,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.textMuted, height: 1.4, fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          width: 34,
          height: 1,
          color: AppColors.cyanAccent.withOpacity(0.45),
        ),
      ],
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool>? onChanged,
    bool warning = false,
  }) {
    final accent = warning ? AppColors.red : AppColors.cyanAccentDark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.025),
            blurRadius: 13,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: accent.withOpacity(0.13)),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.slateGrey,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Transform.scale(
            scale: 0.92,
            child: Switch.adaptive(
              value: value,
              activeColor: AppColors.cyanAccentDark,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1C2),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.t('settings_notice'),
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontSize: 12,
                height: 1.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTag extends StatelessWidget {
  const _SettingsTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.cyanAccent, size: 12),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
