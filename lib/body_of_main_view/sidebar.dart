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
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.slateGrey, Color(0xFF0B1B2B)],
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 28, 18, 22),
                    child: Column(
                      children: [
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            color: AppColors.cyanAccent.withOpacity(0.13),
                            borderRadius: BorderRadius.circular(21),
                            border: Border.all(color: AppColors.cyanAccent.withOpacity(0.42)),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.cyanAccent.withOpacity(0.12),
                                blurRadius: 22,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.biotech_rounded, size: 38, color: AppColors.cyanAccent),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          AppStrings.t('sidebar_brand_title'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppStrings.isArabic ? 'منصة تحليل الصور الطبية' : 'MEDICAL IMAGING SUITE',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.textSecondary,
                            letterSpacing: 1.15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Expanded(child: Container(height: 1, color: Colors.white.withOpacity(0.12))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          child: Text(
                            AppStrings.isArabic ? 'القائمة الرئيسية' : 'WORKSPACE',
                            style: const TextStyle(
                              color: Color(0xFF8196AA),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Expanded(child: Container(height: 1, color: Colors.white.withOpacity(0.12))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 13),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      itemCount: labels.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 7),
                      itemBuilder: (context, index) {
                        final selected = thisIndex == index;
                        return InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: () {
                            thisIndex = index;
                            Navigator.of(context).pushNamedAndRemoveUntil(routes[index], (route) => false);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: selected
                                  ? const LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [AppColors.cyanAccentDark, AppColors.cyanAccent],
                                    )
                                  : null,
                              color: selected ? null : Colors.white.withOpacity(0.035),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: selected
                                    ? AppColors.cyanAccent.withOpacity(0.65)
                                    : Colors.white.withOpacity(0.055),
                              ),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.cyanAccent.withOpacity(0.16),
                                        blurRadius: 16,
                                        offset: const Offset(0, 5),
                                      ),
                                    ]
                                  : const [],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 31,
                                  height: 31,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(selected ? 0.17 : 0.07),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${index + 1}'.padLeft(2, '0'),
                                      style: TextStyle(
                                        color: selected ? Colors.white : const Color(0xFF8FA3B7),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(width: 27, height: 27, child: Image.asset(images[index], fit: BoxFit.contain)),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    labels[index],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(selected ? 1 : 0.82),
                                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 19),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.045),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              AppStrings.isArabic ? 'النظام جاهز للعمل' : 'SYSTEM READY',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const Icon(Icons.shield_outlined, color: Color(0xFF8098AA), size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}