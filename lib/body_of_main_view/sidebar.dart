import 'package:flutter/material.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/main.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  final List<String> sectionstext = [
    'التحليل الطبي',
    'التقرير',
    'الإعدادات',
    'عن النظام',
    'سجلات التقارير',
  ];

  final List<String> sectionsimg = [
    'assets/imgs/xray.png',
    'assets/imgs/report.png',
    'assets/imgs/settings.png',
    'assets/imgs/i.png',
    'assets/imgs/records.png',
  ];

  @override
  Widget build(BuildContext context) {
    final sidebarWidth = MediaQuery.of(context).size.width < 1050 ? 205.0 : 246.0;

    return SizedBox(
      width: sidebarWidth,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF102B43), Color(0xFF0A1C30)],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 34),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.cyanAccent.withOpacity(0.13),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColors.cyanAccent.withOpacity(0.34),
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
            const Text(
              'منصة تحليل الصور الطبية',
              textAlign: TextAlign.center,
              style: TextStyle(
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
                alignment: Alignment.centerRight,
                child: Text(
                  'مساحة العمل',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.48),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: sectionstext.length,
                itemBuilder: (context, index) {
                  final selected = thisIndex == index;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          setState(() {
                            thisIndex = index;
                            if (thisIndex == 0) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                'main_dashboard',
                                (route) => false,
                              );
                            } else if (thisIndex == 2) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                'settings_page',
                                (route) => false,
                              );
                            } else if (thisIndex == 3) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                'about_page',
                                (route) => false,
                              );
                            } else if (thisIndex == 4) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                'view_dashboard',
                                (route) => false,
                              );
                            }
                          });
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
                                  ? AppColors.cyanAccent.withOpacity(0.38)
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
                                      ? AppColors.cyanAccent.withOpacity(0.17)
                                      : Colors.white.withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Image.asset(
                                    sectionsimg[index],
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  sectionstext[index],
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
                                    color: AppColors.cyanAccent,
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
              child: const Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: Color(0xFF55D6C2),
                    size: 20,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'نموذج بحثي وتجريبي',
                      style: TextStyle(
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
    );
  }
}