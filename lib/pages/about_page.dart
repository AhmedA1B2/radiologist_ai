import 'package:flutter/material.dart';
import 'package:radiologist_ai/body_of_main_view/sidebar.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/core/app_strings.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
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
                padding: const EdgeInsets.fromLTRB(34, 30, 34, 36),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1150),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.panelTint,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppColors.cyanAccent.withOpacity(0.2)),
                          ),
                          child: Text(
                            AppStrings.isArabic ? 'نبذة عن النظام' : 'SYSTEM OVERVIEW',
                            style: const TextStyle(
                              color: AppColors.cyanAccentDark,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          AppStrings.t('about_title'),
                          style: TextStyle(
                            color: AppColors.slateGrey,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.t('about_subtitle'),
                          style: TextStyle(
                            color: Colors.blueGrey.shade500,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 26),
                        _buildHero(context),
                        const SizedBox(height: 26),
                        _buildSectionHeading(AppStrings.t('about_intro_heading'), Icons.info_outline),
                        const SizedBox(height: 12),
                        _buildTextCard(
                          AppStrings.t('about_intro_text'),
                        ),
                        const SizedBox(height: 26),
                        _buildSectionHeading(AppStrings.t('about_features_heading'), Icons.grid_view_rounded),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final cardWidth = constraints.maxWidth >= 850
                                ? (constraints.maxWidth - 36) / 3
                                : constraints.maxWidth >= 540
                                    ? (constraints.maxWidth - 18) / 2
                                    : constraints.maxWidth;
                            return Wrap(
                              spacing: 18,
                              runSpacing: 18,
                              children: [
                                _featureCard(
                                  width: cardWidth,
                                  icon: Icons.image_search_outlined,
                                  title: AppStrings.t('about_upload_title'),
                                  description:
                                      AppStrings.t('about_upload_text'),
                                ),
                                _featureCard(
                                  width: cardWidth,
                                  icon: Icons.hub_outlined,
                                  title: AppStrings.t('about_routing_title'),
                                  description:
                                      AppStrings.t('about_routing_text'),
                                ),
                                _featureCard(
                                  width: cardWidth,
                                  icon: Icons.analytics_outlined,
                                  title: AppStrings.t('about_results_title'),
                                  description:
                                      AppStrings.t('about_results_text'),
                                ),
                                _featureCard(
                                  width: cardWidth,
                                  icon: Icons.picture_as_pdf_outlined,
                                  title: AppStrings.t('about_pdf_title'),
                                  description:
                                      AppStrings.t('about_pdf_text'),
                                ),
                                _featureCard(
                                  width: cardWidth,
                                  icon: Icons.folder_shared_outlined,
                                  title: AppStrings.t('about_records_title'),
                                  description:
                                      AppStrings.t('about_records_text'),
                                ),
                                _featureCard(
                                  width: cardWidth,
                                  icon: Icons.tune_rounded,
                                  title: AppStrings.t('about_settings_title'),
                                  description:
                                      AppStrings.t('about_settings_text'),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 28),
                        _buildSectionHeading(AppStrings.t('about_workflow_heading'), Icons.account_tree_outlined),
                        const SizedBox(height: 12),
                        _buildWorkflow(),
                        const SizedBox(height: 28),
                        _buildSectionHeading(AppStrings.t('about_categories_heading'), Icons.category_outlined),
                        const SizedBox(height: 12),
                        _buildCategoryCard(),
                        const SizedBox(height: 28),
                        _buildSectionHeading(AppStrings.t('about_technology_heading'), Icons.memory_outlined),
                        const SizedBox(height: 12),
                        _buildTechnologyCard(),
                        const SizedBox(height: 26),
                        _buildMedicalNotice(),
                        const SizedBox(height: 18),
                        Center(
                          child: Text(
                            AppStrings.t('about_footer'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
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
  }

  Widget _buildHero(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 900;
    final icon = Container(
      width: 78,
      height: 78,
      decoration: BoxDecoration(
        color: AppColors.cyanAccent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.55)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cyanAccent.withOpacity(0.13),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Icon(Icons.biotech_rounded, color: AppColors.cyanAccent, size: 43),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'RADIOLOGIST AI',
          style: TextStyle(
            color: Colors.white,
            fontSize: 25,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          AppStrings.t('about_hero_subtitle'),
          style: const TextStyle(
            color: Color(0xFFE2E8F0),
            fontSize: 14,
            height: 1.7,
          ),
        ),
        const SizedBox(height: 15),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _HeroTag(text: AppStrings.t('research_tag')),
            const _HeroTag(text: 'Flutter · TensorFlow Lite'),
            _HeroTag(text: AppStrings.isArabic ? 'تحليل محلي' : 'ON-DEVICE AI'),
          ],
        ),
      ],
    );

    final metrics = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.075),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withOpacity(0.13)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroMetric(
            value: '12',
            label: AppStrings.isArabic ? 'فئة طبية' : 'MODEL CATEGORIES',
            icon: Icons.grid_view_rounded,
          ),
          const SizedBox(height: 13),
          Container(height: 1, color: Colors.white.withOpacity(0.12)),
          const SizedBox(height: 13),
          _HeroMetric(
            value: '04',
            label: AppStrings.isArabic ? 'مراحل سير العمل' : 'WORKFLOW STAGES',
            icon: Icons.account_tree_outlined,
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(27),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.slateGrey, AppColors.navyMid, AppColors.cyanAccentDark],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.22)),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.14),
            blurRadius: 25,
            offset: const Offset(0, 11),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -65,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.055), width: 2),
              ),
            ),
          ),
          if (compact)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                icon,
                const SizedBox(height: 20),
                content,
                const SizedBox(height: 20),
                metrics,
              ],
            )
          else
            Row(
              children: [
                icon,
                const SizedBox(width: 22),
                Expanded(child: content),
                const SizedBox(width: 20),
                SizedBox(width: 185, child: metrics),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.cyanAccentDark, AppColors.cyanAccent],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.slateGrey,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Container(
          width: 34,
          height: 2,
          decoration: BoxDecoration(
            color: AppColors.cyanAccent.withOpacity(0.45),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ],
    );
  }

  Widget _buildTextCard(String text) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.blueGrey.shade700,
          fontSize: 15,
          height: 1.9,
        ),
      ),
    );
  }

  Widget _featureCard({
    required double width,
    required IconData icon,
    required String title,
    required String description,
  }) {
    return SizedBox(
      width: width,
      child: Container(
        constraints: const BoxConstraints(minHeight: 172),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.cyanAccent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.cyanAccentDark, size: 26),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.slateGrey,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                color: Colors.blueGrey.shade500,
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkflow() {
    final steps = [
      (
        '01',
        AppStrings.t('workflow_step1_title'),
        AppStrings.t('workflow_step1_text'),
        Icons.file_open_outlined,
      ),
      (
        '02',
        AppStrings.t('workflow_step2_title'),
        AppStrings.t('workflow_step2_text'),
        Icons.center_focus_strong_outlined,
      ),
      (
        '03',
        AppStrings.t('workflow_step3_title'),
        AppStrings.t('workflow_step3_text'),
        Icons.memory_rounded,
      ),
      (
        '04',
        AppStrings.t('workflow_step4_title'),
        AppStrings.t('workflow_step4_text'),
        Icons.description_outlined,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.cyanAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    steps[i].$1,
                    style: const TextStyle(
                      color: AppColors.cyanAccentDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        steps[i].$2,
                        style: const TextStyle(
                          color: AppColors.slateGrey,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        steps[i].$3,
                        style: TextStyle(
                          color: Colors.blueGrey.shade500,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(steps[i].$4, color: AppColors.cyanAccentDark, size: 23),
              ],
            ),
            if (i != steps.length - 1)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 20, top: 13, bottom: 13),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    height: 18,
                    child: VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryCard() {
    const categories = [
      'Brain',
      'Chest',
      'Elbow',
      'Finger',
      'Forearm',
      'Hand',
      'Humerus',
      'Knee',
      'Liver',
      'Shoulder',
      'Teeth',
      'Wrist',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t('about_categories_note'),
            style: TextStyle(
              color: Colors.blueGrey.shade600,
              fontSize: 13,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: categories
                .map(
                  (category) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cyanAccent.withOpacity(0.11),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.cyanAccent.withOpacity(0.25),
                      ),
                    ),
                    child: Text(
                      AppStrings.modelLabel(category),
                      style: const TextStyle(
                        color: AppColors.cyanAccentDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTechnologyCard() {
    final technologies = [
      ('Flutter / Dart', AppStrings.t('tech_flutter')),
      ('TensorFlow Lite', AppStrings.t('tech_tflite')),
      ('PDF', AppStrings.t('tech_pdf')),
      ('PHP / MySQL API', AppStrings.t('tech_api')),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        children: technologies
            .map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      color: AppColors.cyanAccentDark,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$1,
                            style: const TextStyle(
                              color: AppColors.slateGrey,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.$2,
                            style: TextStyle(
                              color: Colors.blueGrey.shade500,
                              height: 1.5,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildMedicalNotice() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.health_and_safety_outlined,
            color: Color(0xFFC2410C),
            size: 30,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('medical_notice_title'),
                  style: TextStyle(
                    color: Color(0xFF9A3412),
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  AppStrings.t('medical_notice_text'),
                  style: TextStyle(
                    color: Color(0xFF9A3412),
                    height: 1.8,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
      boxShadow: [
        BoxShadow(
          color: AppColors.slateGrey.withOpacity(0.035),
          blurRadius: 17,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }
}


class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 33,
          height: 33,
          decoration: BoxDecoration(
            color: AppColors.cyanAccent.withOpacity(0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.cyanAccent, size: 17),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFC3D2DF),
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
