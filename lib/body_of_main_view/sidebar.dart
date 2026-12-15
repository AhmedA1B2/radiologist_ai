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
              color: AppColors.slateGrey,
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  const Icon(Icons.biotech, size: 64, color: AppColors.cyanAccent),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.t('sidebar_brand_title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 40),
                  const Divider(color: Colors.white24),
                  Expanded(
                    child: ListView.builder(
                      itemCount: labels.length,
                      itemBuilder: (context, index) {
                        final selected = thisIndex == index;
                        return InkWell(
                          onTap: () {
                            thisIndex = index;
                            Navigator.of(context).pushNamedAndRemoveUntil(
                              routes[index],
                              (route) => false,
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.all(8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: selected ? AppColors.cyanAccent : AppColors.slateGrey,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              spacing: 10,
                              children: [
                                Text(
                                  '${index + 1}',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                SizedBox(
                                  width: 36,
                                  child: Image.asset(images[index], fit: BoxFit.contain),
                                ),
                                Expanded(
                                  child: Text(
                                    labels[index],
                                    style: const TextStyle(color: AppColors.textPrimary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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
