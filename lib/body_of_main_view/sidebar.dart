import 'package:flutter/material.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/core/app_strings.dart';
import 'package:radiologist_ai/main.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final sidebarWidth = MediaQuery.of(context).size.width < 1050 ? 205.0 : 246.0;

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

        return Directionality(
          textDirection: AppStrings.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: SizedBox(
            width: sidebarWidth,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF102B43), Color(0xFF0A1C30)],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 34),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFF42D7E8).withOpacity(0.13),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFF42D7E8).withOpacity(0.34),
                        ),
                      ),
                      child: const Icon(
                        Icons.biotech_rounded,
                        size: 39,
                        color: Color(0xFF42D7E8),
                      ),
                    ),
                    const SizedBox(height: 17),
                    const Text(
                      'RADIOLOGIST AI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      AppStrings.t('sidebar_brand_title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF9FB5C8),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Divider(
                        color: Colors.white.withOpacity(0.12),
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 22, end: 12),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          AppStrings.t('about_features_heading'),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.48),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: labels.length,
                        itemBuilder: (context, index) {
                          final selected = thisIndex == index;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  thisIndex = index;
                                  Navigator.of(context).pushNamedAndRemoveUntil(
                                    routes[index],
                                    (route) => false,
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 13,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFF123E55)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected
                                          ? const Color(0xFF42D7E8).withOpacity(0.38)
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? const Color(0xFF42D7E8).withOpacity(0.17)
                                              : Colors.white.withOpacity(0.06),
                                          borderRadius: BorderRadius.circular(11),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: Image.asset(
                                            images[index],
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          labels[index],
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: selected
                                                ? Colors.white
                                                : const Color(0xFFB7C8D6),
                                            fontSize: 13,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      if (selected)
                                        Container(
                                          width: 5,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF42D7E8),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.fromLTRB(14, 10, 14, 20),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.055),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            color: Color(0xFF55D6C2),
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              AppStrings.t('research_tag'),
                              style: const TextStyle(
                                color: Color(0xFFB7C8D6),
                                fontSize: 11,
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
        );
      },
    );
  }
}
