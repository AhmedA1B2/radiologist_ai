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
        toolbarHeight: 72,
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
        title: Text(
          '${AppStrings.t('heatmap_title')} — ${AppStrings.modelLabel(result.specialistModelName.replaceAll('_model', ''))} Grad-CAM',
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Text(
                AppStrings.modelLabel(result.label),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        color: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: const BorderSide(color: Color(0xFFDCE6EF)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Wrap(
                            alignment: WrapAlignment.spaceAround,
                            spacing: 20,
                            runSpacing: 12,
                            children: [
                              _InfoValue(
                                title: AppStrings.t('heatmap_class'),
                                value: AppStrings.modelLabel(result.label),
                              ),
                              _InfoValue(
                                title: AppStrings.t('heatmap_keras_confidence'),
                                value:
                                    '${(result.confidence * 100).toStringAsFixed(2)}%',
                              ),
                              _InfoValue(
                                title: AppStrings.t('heatmap_layer'),
                                value: result.layerName,
                              ),
                              _InfoValue(
                                title: AppStrings.t('heatmap_difference'),
                                value: result.maxAbsProbabilityDifference
                                    .toStringAsFixed(5),
                              ),
                              _InfoValue(
                                title: AppStrings.t('heatmap_shape'),
                                value: result.featureMapShape.join(' × '),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        color: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                          side: const BorderSide(color: Color(0xFFDCE6EF)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      AppStrings.t('heatmap_preview_heading'),
                                      style: const TextStyle(
                                        color: AppColors.slateGrey,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    AppStrings.t('heatmap_show_map'),
                                    style: const TextStyle(color: AppColors.slateGrey, fontSize: 13),
                                  ),
                                  Switch(
                                    value: _showHeatmap,
                                    activeColor: AppColors.cyanAccent,
                                    onChanged: (value) {
                                      setState(() => _showHeatmap = value);
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: 700,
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
                                            errorBuilder: (_, error, _) =>
                                                _ImageError(
                                                  message: error.toString(),
                                                ),
                                          ),
                                          if (_showHeatmap)
                                            Opacity(
                                              opacity: _opacity,
                                              child: Image.file(
                                                File(result.heatmapPath),
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, error, _) =>
                                                    _ImageError(
                                                      message: error.toString(),
                                                    ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_showHeatmap) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Text(
                                      AppStrings.t('heatmap_opacity'),
                                      style: const TextStyle(color: AppColors.slateGrey, fontSize: 13),
                                    ),
                                    Expanded(
                                      child: Slider(
                                        activeColor: AppColors.cyanAccent,
                                        value: _opacity,
                                        min: 0,
                                        max: 1,
                                        divisions: 20,
                                        label:
                                            '${(_opacity * 100)
                                                .round()}%',
                                        onChanged: (value) {
                                          setState(() => _opacity = value);
                                        },
                                      ),
                                    ),
                                    SizedBox(
                                      width: 48,
                                      child: Text(
                                        '${(_opacity * 100).round()}%',
                                        textAlign: TextAlign.end,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppStrings.t(
                          'heatmap_mean_difference',
                          params: {
                            'value': result.meanAbsProbabilityDifference
                                .toStringAsFixed(5),
                          },
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF718398),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        color: const Color(0xFFFFF8E8),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                          side: const BorderSide(color: Color(0xFFF2DDAA)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            AppStrings.t('gradcam_warning'),
                            style: const TextStyle(
                              color: Color(0xFF805B18),
                              height: 1.6,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppStrings.t('heatmap_note'),
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          color: AppColors.slateGrey,
                          height: 1.6,
                          fontSize: 13,
                        ),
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
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF718398),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.slateGrey,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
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
          style: const TextStyle(color: Color(0xFF718398), fontSize: 12),
        ),
      ),
    );
  }
}
