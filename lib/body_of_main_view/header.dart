import 'package:flutter/material.dart';

import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/core/app_strings.dart';

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: const Color(0xFFCBD8E4).withOpacity(0.75)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.cyanAccent, AppColors.cyanAccentDark],
              ),
              borderRadius: BorderRadius.circular(17),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cyanAccent.withOpacity(0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: const Icon(Icons.monitor_heart_outlined, color: Colors.white, size: 29),
          ),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('dashboard_title'),
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.55,
                    color: AppColors.slateGrey,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t('dashboard_subtitle'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF718398),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDCE6EF)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1B3652).withOpacity(0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome_rounded, color: AppColors.cyanAccentDark, size: 17),
                SizedBox(width: 8),
                Text(
                  'AI',
                  style: TextStyle(
                    color: AppColors.slateGrey,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
