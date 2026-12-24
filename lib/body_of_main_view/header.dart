import 'package:flutter/material.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 650;
        final heading = const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'لوحة التحليل الطبي',
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w800,
                color: Color(0xFF142B40),
                letterSpacing: -0.4,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'أدرج صورة الأشعة لبدء مسار التصنيف والتحليل بمساعدة الذكاء الاصطناعي.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Color(0xFF718596),
              ),
            ),
          ],
        );

        final environmentTag = Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFE9F8F8),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFC7ECEB)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.health_and_safety_outlined,
                color: AppColors.cyanAccentDark,
                size: 19,
              ),
              SizedBox(width: 8),
              Text(
                'بيئة تحليل محلية',
                style: TextStyle(
                  color: AppColors.cyanAccentDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );

        return Directionality(
          textDirection: TextDirection.rtl,
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    heading,
                    const SizedBox(height: 13),
                    environmentTag,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: heading),
                    const SizedBox(width: 16),
                    environmentTag,
                  ],
                ),
        );
      },
    );
  }
}