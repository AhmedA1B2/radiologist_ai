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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7FBFE)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE7F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF193750).withOpacity(0.045),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.language_rounded, color: AppColors.cyanAccentDark, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('language_title'),
                  style: const TextStyle(
                    color: AppColors.slateGrey,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  AppStrings.t('language_description'),
                  style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          DropdownButton<String>(
            value: AppPreferences.languageCode,
            onChanged: _saving ? null : _saveLanguage,
            items: [
              DropdownMenuItem(
                value: 'ar',
                child: Text(AppStrings.t('arabic')),
              ),
              DropdownMenuItem(
                value: 'en',
                child: Text(AppStrings.t('english')),
              ),
            ],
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
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF193750), Color(0xFF0F2A43)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.32)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10263D).withOpacity(0.16),
            blurRadius: 24,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Color(0x2638D9EC),
            child: Icon(
              Icons.tune_rounded,
              color: AppColors.cyanAccent,
              size: 30,
            ),
          ),
          SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('settings_intro_title'),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  AppStrings.t('settings_intro_description'),
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.6,
                    fontSize: 14,
                  ),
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
        Icon(icon, color: AppColors.cyanAccentDark, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.slateGrey,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(color: Colors.blueGrey.shade500, height: 1.4),
              ),
            ],
          ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF8FBFD)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6EF)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF18344D).withOpacity(0.055),
            blurRadius: 19,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: warning
                  ? AppColors.red.withOpacity(0.08)
                  : AppColors.cyanAccent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: warning ? AppColors.red : AppColors.cyanAccentDark,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.slateGrey,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.blueGrey.shade500,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch.adaptive(
            value: value,
            activeColor: AppColors.cyanAccent,
            onChanged: onChanged,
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
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.t('settings_notice'),
              style: TextStyle(
                color: Color(0xFF92400E),
                fontSize: 13,
                height: 1.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
