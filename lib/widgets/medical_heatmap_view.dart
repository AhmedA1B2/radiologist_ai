import 'dart:io';

import 'package:flutter/material.dart';
import 'package:radiologist_ai/ai_processing/explainability_service.dart';
import 'package:radiologist_ai/core/app_strings.dart';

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
      backgroundColor: Color(0xFF2A2A2A),
      appBar: AppBar(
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
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Text(AppStrings.t('heatmap_show_map')),
                                  Switch(
                                    value: _showHeatmap,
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
                                    Text(AppStrings.t('heatmap_opacity')),
                                    Expanded(
                                      child: Slider(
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
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Card(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            AppStrings.t('gradcam_warning'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppStrings.t('heatmap_note'),
                        textAlign: TextAlign.start,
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
        Text(title, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold),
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
        ),
      ),
    );
  }
}
