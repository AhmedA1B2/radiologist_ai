import 'package:flutter/material.dart';
import 'package:radiologist_ai/core/app_strings.dart';

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 650;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.t('dashboard_title'),
              style: const TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w800,
                color: Color(0xFF142B40),
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.t('dashboard_subtitle'),
              style: const TextStyle(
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                color: Color(0xFF087F91),
                size: 19,
              ),
              const SizedBox(width: 8),
              Text(
                AppStrings.t('research_tag'),
                style: const TextStyle(
                  color: Color(0xFF087F91),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );

        return Directionality(
          textDirection: AppStrings.isArabic ? TextDirection.rtl : TextDirection.ltr,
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
