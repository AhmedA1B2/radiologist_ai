import 'package:flutter/material.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/core/app_strings.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/main.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppPreferences.revision,
      builder: (context, revision, child) {
        final labels = [
          AppStrings.t('nav_dashboard'),
          AppStrings.t('nav_records'),
          AppStrings.t('nav_settings'),
          AppStrings.t('nav_about'),
        ];
        const images = [
          'assets/imgs/xray.png',
          'assets/imgs/records.png',
          'assets/imgs/settings.png',
          'assets/imgs/i.png',
        ];
        const routes = [
          'main_dashboard',
          'view_dashboard',
          'settings_page',
          'about_page',
        ];

        return Expanded(
          flex: 2,
          child: Directionality(
            textDirection: AppStrings.isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0D1B2A), AppColors.slateGrey],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0B1D30).withOpacity(0.16),
                    blurRadius: 28,
                    offset: const Offset(8, 0),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 22, 15, 18),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.055),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.white.withOpacity(0.09)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 66,
                              height: 66,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [AppColors.cyanAccent, AppColors.cyanAccentDark],
                                ),
                                borderRadius: BorderRadius.circular(21),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.cyanAccent.withOpacity(0.28),
                                    blurRadius: 22,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.biotech_rounded, size: 36, color: Colors.white),
                            ),
                            const SizedBox(height: 15),
                            Text(
                              AppStrings.t('sidebar_brand_title'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.3,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.cyanAccent.withOpacity(0.13),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'AI  •  MEDICAL IMAGING',
                                style: TextStyle(
                                  color: AppColors.cyanAccent,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.05,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 17,
                            decoration: BoxDecoration(
                              color: AppColors.cyanAccent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            AppStrings.t('system_title'),
                            style: TextStyle(
                              color: AppColors.textSecondary.withOpacity(0.8),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: labels.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final selected = thisIndex == index;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              decoration: BoxDecoration(
                                gradient: selected
                                    ? const LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [AppColors.cyanAccent, AppColors.cyanAccentDark],
                                      )
                                    : null,
                                color: selected ? null : Colors.white.withOpacity(0.035),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.cyanAccent.withOpacity(0.75)
                                      : Colors.white.withOpacity(0.045),
                                ),
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: AppColors.cyanAccent.withOpacity(0.17),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ]
                                    : const [],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    thisIndex = index;
                                    Navigator.of(context).pushNamedAndRemoveUntil(
                                      routes[index],
                                      (route) => false,
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? Colors.white.withOpacity(0.18)
                                                : Colors.white.withOpacity(0.07),
                                            borderRadius: BorderRadius.circular(9),
                                          ),
                                          child: Text(
                                            '${index + 1}'.padLeft(2, '0'),
                                            style: TextStyle(
                                              color: selected ? Colors.white : AppColors.textSecondary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          width: 36,
                                          height: 36,
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(selected ? 0.16 : 0.075),
                                            borderRadius: BorderRadius.circular(11),
                                          ),
                                          child: Image.asset(images[index], fit: BoxFit.contain),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            labels[index],
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: selected ? Colors.white : AppColors.textSecondary,
                                              fontSize: 12,
                                              height: 1.25,
                                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (selected)
                                          const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 19),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.055),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withOpacity(0.07)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_user_outlined, color: AppColors.cyanAccent, size: 18),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                AppStrings.t('system_title'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 10,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
