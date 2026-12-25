import 'dart:io';

import 'package:flutter/material.dart';
import 'package:radiologist_ai/ai_processing/explainability_service.dart';
import 'package:radiologist_ai/core/app_strings.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';

class MedicalHeatmapView extends StatefulWidget {
  final GradCamResult result;

  const MedicalHeatmapView({super.key, required this.result});

  @override
  State<MedicalHeatmapView> createState() => _MedicalHeatmapViewState();
}

class _MedicalHeatmapViewState extends State<MedicalHeatmapView> {
  double _opacity = 0.62;
  bool _showHeatmap = true;

  @override
  Widget build(BuildContext context) {
    final result = widget.result;

    return Scaffold(
      backgroundColor: AppColors.navyDark,
      appBar: AppBar(
        backgroundColor: AppColors.slateGrey,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          AppStrings.t('heatmap_title') + ' — ' + AppStrings.modelLabel(result.specialistModelName.replaceAll('_model', '')) + ' Grad-CAM',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 18),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.cyanAccent.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.cyanAccent.withOpacity(0.35)),
                ),
                child: Text(
                  AppStrings.modelLabel(result.label),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.slateGrey, AppColors.navyMid],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.cyanAccent.withOpacity(0.18)),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.slateGrey.withOpacity(0.12),
                              blurRadius: 22,
                              offset: const Offset(0, 9),
                            ),
                          ],
                        ),
                        child: Wrap(
                          spacing: 28,
                          runSpacing: 18,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            _InfoValue(title: AppStrings.t('heatmap_class'), value: AppStrings.modelLabel(result.label)),
                            _InfoValue(title: AppStrings.t('heatmap_keras_confidence'), value: '\${(result.confidence * 100).toStringAsFixed(2)}%'),
                            _InfoValue(title: AppStrings.t('heatmap_layer'), value: result.layerName),
                            _InfoValue(title: AppStrings.t('heatmap_difference'), value: result.maxAbsProbabilityDifference.toStringAsFixed(5)),
                            _InfoValue(title: AppStrings.t('heatmap_shape'), value: result.featureMapShape.join(' × ')),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.slateGrey,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.slateGrey.withOpacity(0.055),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: AppColors.cyanAccent.withOpacity(0.13),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.layers_outlined, color: AppColors.cyanAccent),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    AppStrings.t('heatmap_preview_heading'),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                                  ),
                                ),
                                Text(
                                  AppStrings.t('heatmap_show_map'),
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                ),
                                Switch(
                                  value: _showHeatmap,
                                  activeColor: AppColors.cyanAccent,
                                  onChanged: (value) => setState(() => _showHeatmap = value),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF071522),
                                  borderRadius: BorderRadius.circular(17),
                                  border: Border.all(color: Colors.white.withOpacity(0.09)),
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: 760,
                                    maxHeight: constraints.maxHeight * 0.72,
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: InteractiveViewer(
                                      minScale: 1,
                                      maxScale: 5,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.file(
                                            File(result.modelInputPath),
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, error, _) => _ImageError(message: error.toString()),
                                          ),
                                          if (_showHeatmap)
                                            Opacity(
                                              opacity: _opacity,
                                              child: Image.file(
                                                File(result.heatmapPath),
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, error, _) => _ImageError(message: error.toString()),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_showHeatmap) ...[
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  const Icon(Icons.opacity_rounded, color: AppColors.cyanAccent, size: 19),
                                  const SizedBox(width: 9),
                                  Text(AppStrings.t('heatmap_opacity'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                  Expanded(
                                    child: Slider(
                                      value: _opacity,
                                      min: 0,
                                      max: 1,
                                      divisions: 20,
                                      label: '\${(_opacity * 100).round()}%',
                                      activeColor: AppColors.cyanAccent,
                                      onChanged: (value) => setState(() => _opacity = value),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 48,
                                    child: Text(
                                      '\${(_opacity * 100).round()}%',
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppStrings.t(
                          'heatmap_mean_difference',
                          params: {'value': result.meanAbsProbabilityDifference.toStringAsFixed(5)},
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFED7AA)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.health_and_safety_outlined, color: Color(0xFFC2410C), size: 23),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                AppStrings.t('gradcam_warning'),
                                style: const TextStyle(color: Color(0xFF9A3412), fontSize: 12, height: 1.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppStrings.t('heatmap_note'),
                        textAlign: TextAlign.start,
                        style: const TextStyle(color: AppColors.textMuted, height: 1.6, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InfoValue extends StatelessWidget {
  final String title;
  final String value;

  const _InfoValue({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
          textAlign: TextAlign.start,
        ),
      ],
    );
  }
}

class _ImageError extends StatelessWidget {
  final String message;

  const _ImageError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          AppStrings.t('image_display_failed', params: {'message': message}),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
      ),
    );
  }
}