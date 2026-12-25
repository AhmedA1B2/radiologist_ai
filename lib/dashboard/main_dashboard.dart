
import 'dart:async';
import 'dart:io';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:radiologist_ai/ai_processing/diagnostic_result.dart';
import 'package:radiologist_ai/ai_processing/clinical_symptom_info.dart';
import 'package:radiologist_ai/ai_processing/explainability_service.dart';
import 'package:radiologist_ai/widgets/medical_heatmap_view.dart';
import 'package:radiologist_ai/ai_processing/image_pre_processor.dart';
import 'package:file_picker/file_picker.dart';
import 'package:radiologist_ai/api/send_diagnosis.dart';
import 'package:radiologist_ai/body_of_main_view/header.dart';
import 'package:radiologist_ai/body_of_main_view/models/process_step.dart';
import 'package:radiologist_ai/body_of_main_view/sidebar.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/core/app_strings.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:radiologist_ai/customs/custom_dialogue/custom_dialogue.dart';

class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  final AIPipelineService _aiService = AIPipelineService();
  final ExplainabilityService _explainabilityService = ExplainabilityService();

  final TextEditingController numController = TextEditingController();

  File? _selectedImage;

  ProcessStep _currentStep = ProcessStep.idle;

  String _statusMessage = AppStrings.t('waiting_for_image');

  DiagnosticResult? _routerResult;

  List<DiagnosticResult>? _finalResults;

  List<List<List<List<double>>>>? _lastInputTensor;
  bool _isGeneratingGradCam = false;
  String? _gradCamError;
  GradCamResult? _gradCamResult;

  bool showCustomDialogue = false;

  // التحقق من كون الصورة غير مدعومة
  bool get _isUnsupportedImage {
    return _routerResult?.label.trim().toLowerCase() == 'other';
  }

  /// تسجيل الأخطاء
  void _logDiagnosticError(
    String stage,
    Object error,
    StackTrace stackTrace,
  ) {
    final message = '[$stage] $error';

    print(message);
    debugPrint(message);
    debugPrintStack(stackTrace: stackTrace);

    developer.log(
      message,
      name: 'RadiologistAI.MainDashboard',
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }

  @override
  void initState() {
    super.initState();
    _initializeSystem();
  }

  // ============================================================
  // PDF REPORT
  // ============================================================

  Future<String?> _saveDiagnosticAsPdf() async {
    if (_finalResults == null || _finalResults!.isEmpty) {
      return null;
    }

    try {
      final pdf = pw.Document();

      // Generate the explanation only when the user enabled the PDF option.
      GradCamResult? pdfGradCamResult;
      pw.MemoryImage? gradCamInputImage;
      pw.MemoryImage? gradCamOverlayImage;

      if (AppPreferences.includeGradCamInPdf) {
        // A failed verification aborts PDF creation instead of attaching an
        // unrelated or unverified heatmap.
        pdfGradCamResult = await _ensureGradCam();
        final inputFile = File(pdfGradCamResult.modelInputPath);
        final overlayFile = File(pdfGradCamResult.overlayPath);

        if (!await inputFile.exists() || !await overlayFile.exists()) {
          throw const FileSystemException(
            'Grad-CAM images are no longer available. Generate the explanation again.',
          );
        }

        gradCamInputImage = pw.MemoryImage(await inputFile.readAsBytes());
        gradCamOverlayImage = pw.MemoryImage(await overlayFile.readAsBytes());
      }

      // Attach the original X-ray only when its corresponding setting is on.
      pw.MemoryImage? xrayImage;
      if (AppPreferences.includeXrayImageInPdf &&
          _selectedImage != null &&
          await _selectedImage!.exists()) {
        final imageBytes = await _selectedImage!.readAsBytes();
        xrayImage = pw.MemoryImage(imageBytes);
      }

      final now = DateTime.now();

      final date =
          '${now.day.toString().padLeft(2, '0')}/'
          '${now.month.toString().padLeft(2, '0')}/'
          '${now.year}';

      final time =
          '${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}';

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(35),

          header: (context) {
            return pw.Column(
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'X-RAY AI',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.cyan800,
                      ),
                    ),
                    pw.Text(
                      'MEDICAL DIAGNOSTIC REPORT',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColors.grey500),
                pw.SizedBox(height: 15),
              ],
            );
          },

          footer: (context) {
            return pw.Column(
              children: [
                pw.Divider(color: PdfColors.grey400),
                pw.SizedBox(height: 5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'AI-Assisted Diagnostic Report',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      'Page ${context.pageNumber} of ${context.pagesCount}',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },

          build: (context) => [
            pw.Text(
              'Diagnostic Report',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),

            pw.SizedBox(height: 5),

            pw.Text(
              'Artificial Intelligence X-Ray Analysis',
              style: const pw.TextStyle(
                fontSize: 11,
                color: PdfColors.grey700,
              ),
            ),

            pw.SizedBox(height: 20),

            // معلومات التقرير
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'REPORT INFORMATION',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.cyan800,
                    ),
                  ),

                  pw.SizedBox(height: 12),

                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          'Date: $date',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          'Time: $time',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 20),

            // صورة الأشعة
            if (xrayImage != null) ...[
              pw.Text(
                'X-RAY IMAGE',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.cyan800,
                ),
              ),

              pw.SizedBox(height: 10),

              pw.Container(
                height: 280,
                width: double.infinity,
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Image(
                  xrayImage,
                  fit: pw.BoxFit.contain,
                ),
              ),

              pw.SizedBox(height: 20),
            ],

            // Model explanation: original model input and Grad-CAM overlay.
            if (gradCamInputImage != null &&
                gradCamOverlayImage != null &&
                pdfGradCamResult != null) ...[
              pw.Text(
                'MODEL EXPLANATION — GRAD-CAM',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.cyan800,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Specialist model: ${pdfGradCamResult.specialistModelName}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'MODEL INPUT',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Image(
                          gradCamInputImage,
                          height: 190,
                          fit: pw.BoxFit.contain,
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'GRAD-CAM OVERLAY',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Image(
                          gradCamOverlayImage,
                          height: 190,
                          fit: pw.BoxFit.contain,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Explained class: ${pdfGradCamResult.label} '
                '(${(pdfGradCamResult.confidence * 100).toStringAsFixed(2)}%)',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Target feature layer: ${pdfGradCamResult.layerName}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Feature map shape: ${pdfGradCamResult.featureMapShape.join(' × ')}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                pdfGradCamResult.warning,
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
              pw.SizedBox(height: 20),
            ],

            // تصنيف الصورة
            if (_routerResult != null) ...[
              pw.Text(
                'IMAGE CLASSIFICATION',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.cyan800,
                ),
              ),

              pw.SizedBox(height: 10),

              pw.Container(
                padding: const pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      _routerResult!.label,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),

                    pw.Text(
                      '${(_routerResult!.confidence * 100).toStringAsFixed(1)}%',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.cyan800,
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 25),
            ],

            // النتائج
            pw.Text(
              'DIAGNOSTIC RESULTS',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.cyan800,
              ),
            ),

            pw.SizedBox(height: 12),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400),
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(5),
                2: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.grey200,
                  ),
                  children: [
                    _pdfCell('#', bold: true),
                    _pdfCell('Possible Diagnosis', bold: true),
                    _pdfCell('Confidence', bold: true),
                  ],
                ),

                ..._finalResults!.asMap().entries.map((entry) {
                  final index = entry.key;
                  final result = entry.value;

                  return pw.TableRow(
                    children: [
                      _pdfCell('${index + 1}'),
                      _pdfCell(result.label),
                      _pdfCell(
                        '${(result.confidence * 100).toStringAsFixed(1)}%',
                      ),
                    ],
                  );
                }),
              ],
            ),

            pw.SizedBox(height: 20),

            pw.Text(
              'POSSIBLE ASSOCIATED SYMPTOMS',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.cyan800,
              ),
            ),
            pw.SizedBox(height: 7),
            pw.Text(
              'The following are general symptoms that may be associated with each model class. They are not symptoms detected from this image, and their presence or absence does not confirm or exclude a diagnosis.',
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 10),

            ..._finalResults!.asMap().entries.map((entry) {
              final index = entry.key;
              final result = entry.value;
              final symptomInfo = ClinicalSymptomInfo.forResult(
                specialistModelName: _aiService.currentSpecialistName ?? '',
                label: result.label,
              );

              return pw.Container(
                width: double.infinity,
                margin: const pw.EdgeInsets.only(bottom: 9),
                padding: const pw.EdgeInsets.all(11),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(7),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${index + 1}. ${result.label} — ${symptomInfo.titleEn}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.cyan900,
                      ),
                    ),
                    if (symptomInfo.symptomsEn.isNotEmpty) ...[
                      pw.SizedBox(height: 5),
                      ...symptomInfo.symptomsEn.map(
                        (symptom) => pw.Padding(
                          padding: const pw.EdgeInsets.only(left: 5, top: 2),
                          child: pw.Text(
                            '- $symptom',
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                        ),
                      ),
                    ],
                    pw.SizedBox(height: 5),
                    pw.Text(
                      symptomInfo.noteEn,
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              );
            }),

            pw.SizedBox(height: 25),

            // النتيجة الأعلى
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.cyan800),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'PRIMARY AI FINDING',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.cyan800,
                    ),
                  ),

                  pw.SizedBox(height: 8),

                  pw.Text(
                    _finalResults!.first.label,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),

                  pw.SizedBox(height: 5),

                  pw.Text(
                    'AI confidence: '
                    '${(_finalResults!.first.confidence * 100).toStringAsFixed(1)}%',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 30),

            // التنبيه الطبي
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'IMPORTANT MEDICAL NOTICE',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),

                  pw.SizedBox(height: 8),

                  pw.Text(
                    'This report is generated using an artificial '
                    'intelligence system and is intended for '
                    'decision-support and research purposes. '
                    'The results should not be considered a final '
                    'medical diagnosis. A qualified healthcare '
                    'professional should review the X-ray and '
                    'interpret the findings before making any '
                    'clinical decision.',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      // اختيار مكان حفظ الملف
      String? outputPath = await FilePicker.saveFile(
        dialogTitle: AppStrings.t('save_pdf'),
        fileName: 'diagnostic_report.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (outputPath == null) {
        return null;
      }

      // التأكد من امتداد PDF
      if (!outputPath.toLowerCase().endsWith('.pdf')) {
        outputPath = '$outputPath.pdf';
      }

      final file = File(outputPath);

      final pdfBytes = await pdf.save();

      await file.writeAsBytes(pdfBytes, flush: true);

      if (!mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('pdf_saved', params: {'path': outputPath})),
        ),
      );

      return outputPath;
    } catch (e) {
      if (!mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('pdf_create_failed', params: {'error': e})),
        ),
      );

      return null;
    }
  }

  pw.Widget _pdfCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: bold
              ? pw.FontWeight.bold
              : pw.FontWeight.normal,
        ),
      ),
    );
  }

  // ============================================================
  // INITIALIZE AI SYSTEM
  // ============================================================

  Future<void> _initializeSystem() async {
    try {
      print('[AI INIT] بدء تهيئة نموذج التوجيه...');

      developer.log(
        'بدء تهيئة نموذج التوجيه',
        name: 'RadiologistAI.MainDashboard',
      );

      await _aiService.initRouter();

      if (!mounted) return;

      setState(() {
        _currentStep = ProcessStep.idle;
        _statusMessage = AppStrings.t('system_ready');
      });

      print('[AI INIT] تم تحميل نموذج التوجيه بنجاح.');
    } catch (e, stackTrace) {
      _logDiagnosticError('AI INIT ERROR', e, stackTrace);

      if (!mounted) return;

      setState(() {
        _currentStep = ProcessStep.error;
        _statusMessage =
            AppStrings.t('system_init_failed', params: {'error': e, 'stackTrace': stackTrace});
      });
    }
  }

  // ============================================================
  // PICK AND PROCESS IMAGE
  // ============================================================

  Future<void> _pickAndProcessImage() async {
    // منع اختيار صورة أثناء المعالجة
    if (_currentStep == ProcessStep.routing ||
        _currentStep == ProcessStep.diagnosing ||
        _currentStep == ProcessStep.loadingSpecialist ||
        _isGeneratingGradCam) {
      return;
    }

    try {
      final FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
      );

      if (result == null || result.files.single.path == null) {
        return;
      }

      final selectedFile = File(result.files.single.path!);

      // Remove the previous case's temporary explanation files.
      await _explainabilityService.clearTemporaryFiles();
      _gradCamResult = null;

      if (!mounted) return;

      setState(() {
        _selectedImage = selectedFile;
        _currentStep = ProcessStep.routing;
        _routerResult = null;
        _finalResults = null;
        _lastInputTensor = null;
        _gradCamError = null;
        _statusMessage = AppStrings.t('analysis_processing');
      });

      // 1. معالجة الصورة
      final inputTensor = await ImagePreProcessor.processImageAsTensor(
        selectedFile.path,
        enhance: AppPreferences.enhanceXrayImages,
      );
      _lastInputTensor = inputTensor;

      if (!mounted) return;

      // 2. تشغيل نموذج التوجيه
      final routerResult = _aiService.runRouter(inputTensor);

      // 3. التحقق من نوع الصورة
      if (routerResult.label.trim().toLowerCase() == 'other') {
        setState(() {
          _routerResult = routerResult;

          _finalResults = null;

          // ليست حالة خطأ برمجية
          _currentStep = ProcessStep.complete;

          _statusMessage =
              AppStrings.t('image_unsupported_status');
        });

        // إيقاف المعالجة وعدم تحميل أي نموذج مختص
        return;
      }

      // 4. تحديث حالة التوجيه
      setState(() {
        _routerResult = routerResult;

        _currentStep = ProcessStep.loadingSpecialist;

        _statusMessage =
            AppStrings.t('analysis_routing', params: {'label': AppStrings.modelLabel(routerResult.label)});
      });

      // 5. تحميل النموذج المختص
      await _aiService.loadSpecialist(routerResult.label);

      if (!mounted) return;

      setState(() {
        _currentStep = ProcessStep.diagnosing;

        _statusMessage =
            AppStrings.t('analysis_diagnosing', params: {'label': AppStrings.modelLabel(routerResult.label)});
      });

      // 6. تشغيل نموذج التشخيص
      final finalResults = _aiService.runSpecialist(inputTensor);

      if (!mounted) return;

      // 7. عرض النتائج
      setState(() {
        _finalResults = finalResults;

        _currentStep = ProcessStep.complete;

        _statusMessage = AppStrings.t('analysis_complete');
      });
    } catch (e, stackTrace) {
      _logDiagnosticError('AI ANALYSIS ERROR', e, stackTrace);

      if (!mounted) return;

      setState(() {
        _currentStep = ProcessStep.error;

        _statusMessage =
            AppStrings.t('analysis_failed', params: {'error': e, 'stackTrace': stackTrace});
      });
    }
  }


  // ============================================================
  // SPECIALIST GRAD-CAM (OPTIONAL EXPLANATION)
  // ============================================================

  Future<GradCamResult> _ensureGradCam() async {
    final cached = _gradCamResult;
    if (cached != null) return cached;

    if (_isGeneratingGradCam) {
      throw StateError('Grad-CAM is already being generated.');
    }

    final inputTensor = _lastInputTensor;
    final specialistModelName = _aiService.currentSpecialistName;
    final results = _finalResults;

    if (inputTensor == null ||
        specialistModelName == null ||
        results == null ||
        results.isEmpty) {
      throw StateError(
        'A completed specialist diagnosis is required before Grad-CAM.',
      );
    }

    final classIndex = results.first.classIndex;
    if (classIndex < 0) {
      throw StateError(
        'The original output class index is unavailable. '
        'Rebuild the app with classIndex support.',
      );
    }

    if (mounted) {
      setState(() {
        _isGeneratingGradCam = true;
        _gradCamError = null;
      });
    }

    try {
      final generated = await _explainabilityService.generateSpecialistGradCam(
        specialistModelName: specialistModelName,
        inputTensor: inputTensor,
        classIndex: classIndex,
      );

      _gradCamResult = generated;
      if (mounted) {
        setState(() => _gradCamError = null);
      }
      return generated;
    } catch (error, stackTrace) {
      _logDiagnosticError('SPECIALIST GRAD-CAM ERROR', error, stackTrace);
      if (mounted) {
        setState(() => _gradCamError = error.toString());
      }
      rethrow;
    } finally {
      if (mounted) {
        setState(() => _isGeneratingGradCam = false);
      }
    }
  }

  Future<void> _showGradCam() async {
    try {
      final result = await _ensureGradCam();
      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MedicalHeatmapView(result: result),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('gradcam_create_failed', params: {'error': error})),
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    numController.dispose();
    _aiService.dispose();
    unawaited(_explainabilityService.clearTemporaryFiles());
    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: Stack(
        children: [
          Row(
            children: [
              const Sidebar(),
              Expanded(
                flex: 7,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF7FAFD), AppColors.navyDark],
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(28, 25, 28, 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Header(),
                      const SizedBox(height: 24),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 1,
                              child: Column(
                                children: [
                                  _buildDragDropZone(),
                                  const SizedBox(height: 18),
                                  _buildProgressTracker(),
                                  const SizedBox(height: 18),
                                  _buildFeet(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 22),
                            Expanded(
                              flex: 1,
                              child: _buildResultsPanel(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // نافذة إدخال الرقم الوطني
          if (showCustomDialogue)
            CustomDialogue(
              numController: numController,
              iconOk: Icons.check_circle,
              onPressediconOk: () async {
                if (_selectedImage == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppStrings.t('select_image_first'))),
                  );
                  return;
                }

                if (_finalResults == null ||
                    _finalResults!.isEmpty ||
                    _isUnsupportedImage) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppStrings.t('no_valid_results'))),
                  );
                  return;
                }

                if (numController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AppStrings.t('enter_patient_id'))),
                  );
                  return;
                }

                try {
                  setState(() {
                    showCustomDialogue = false;
                  });

                  final String? pdfPath = await _saveDiagnosticAsPdf();
                  if (pdfPath == null) return;
                  if (!mounted) return;

                  final success = await SendDiagnosis().addDiagnosi(
                    context,
                    numController.text.trim(),
                    DateTime.now().toString(),
                    pdfPath,
                    _selectedImage!.path,
                  );

                  if (success && mounted) {
                    setState(() {
                      showCustomDialogue = false;
                      numController.clear();
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(AppStrings.t('diagnosis_saved'))),
                    );
                  }
                } catch (e) {
                  debugPrint("Save diagnosis error: $e");
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppStrings.t('diagnosis_save_failed', params: {'error': e}),
                      ),
                    ),
                  );
                }
              },
              iconNo: Icons.cancel_sharp,
              onPressediconNo: () {
                setState(() {
                  showCustomDialogue = false;
                });
              },
              text: AppStrings.t('patient_id_prompt'),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // SUPPORTED BODY SECTIONS
  // ============================================================

  Widget _buildFeet() {
    final List<String> sectionstext = [
      'brian',
      'chest',
      'teeth',
      'knee',
      'liver',
      'other',
      'hand',
      'elbow',
      'finger',
      'forearm',
      'humerus',
      'shoulder',
      'wrist',
    ];

    final List<String> sectionsimg = [
      'assets/imgs/brain.png',
      'assets/imgs/chest.png',
      'assets/imgs/tooth.png',
      'assets/imgs/knee.png',
      'assets/imgs/liver.png',
      'assets/imgs/other.png',
      'assets/imgs/hand.png',
      'assets/imgs/elbow.png',
      'assets/imgs/finger.png',
      'assets/imgs/forearm.png',
      'assets/imgs/humerus.png',
      'assets/imgs/shoulder.png',
      'assets/imgs/wrist.png',
    ];

    return Expanded(
      flex: 2,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.slateGrey.withOpacity(0.035),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 31,
                  height: 31,
                  decoration: BoxDecoration(
                    color: AppColors.panelTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.hub_outlined, color: AppColors.cyanAccentDark, size: 18),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    AppStrings.isArabic ? 'النماذج التخصصية المتاحة' : 'SPECIALIST MODEL LIBRARY',
                    style: const TextStyle(
                      color: AppColors.slateGrey,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.55,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.panelSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '${sectionstext.length.toString().padLeft(2, '0')} MODELS',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(sectionstext.length, (index) {
                    final bool isSelected =
                        _routerResult != null &&
                        _routerResult!.label.toLowerCase() ==
                            sectionstext[index].toLowerCase();

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.panelTint : AppColors.panelSoft,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isSelected ? AppColors.cyanAccent.withOpacity(0.6) : AppColors.border,
                          width: isSelected ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${(index + 1).toString().padLeft(2, '0')}',
                            style: TextStyle(
                              color: isSelected ? AppColors.cyanAccentDark : AppColors.textMuted,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 7),
                          SizedBox(
                            width: 25,
                            height: 25,
                            child: Image.asset(sectionsimg[index], fit: BoxFit.contain),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppStrings.modelLabel(sectionstext[index]),
                            style: TextStyle(
                              color: AppColors.slateGrey,
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 5),
                            const Icon(Icons.check_circle_rounded, color: AppColors.cyanAccentDark, size: 13),
                          ],
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // IMAGE PICKER
  // ============================================================

  Widget _buildDragDropZone() {
    final bool isProcessing =
        _currentStep == ProcessStep.routing ||
        _currentStep == ProcessStep.diagnosing ||
        _currentStep == ProcessStep.loadingSpecialist;

    return GestureDetector(
      onTap: isProcessing ? null : _pickAndProcessImage,
      child: Container(
        height: 315,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFF0F8FB)],
          ),
          border: Border.all(
            color: isProcessing ? AppColors.amber : AppColors.cyanAccent.withOpacity(0.55),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.slateGrey.withOpacity(0.045),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: _selectedImage == null
              ? Stack(
                  children: [
                    Positioned(
                      top: -42,
                      right: -30,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.cyanAccent.withOpacity(0.045),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -65,
                      left: -45,
                      child: Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.cyanAccent.withOpacity(0.04),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.input_rounded, size: 16, color: AppColors.cyanAccentDark),
                              const SizedBox(width: 7),
                              Text(
                                AppStrings.isArabic ? 'مصدر بيانات الأشعة' : 'IMAGING INPUT SOURCE',
                                style: const TextStyle(
                                  color: AppColors.cyanAccentDark,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  isProcessing
                                      ? (AppStrings.isArabic ? 'قيد المعالجة' : 'PROCESSING')
                                      : (AppStrings.isArabic ? 'جاهز للاستيراد' : 'READY TO IMPORT'),
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.cyanAccentDark, AppColors.cyanAccent],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.cyanAccent.withOpacity(0.22),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.cloud_upload_rounded, size: 40, color: Colors.white),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            AppStrings.t('choose_xray'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.slateGrey,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AppStrings.t('supported_formats'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                          ),
                          const Spacer(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.touch_app_rounded, size: 15, color: AppColors.cyanAccentDark),
                              const SizedBox(width: 6),
                              Text(
                                AppStrings.isArabic ? 'انقر لاختيار صورة من جهازك' : 'CLICK TO SELECT AN IMAGE',
                                style: const TextStyle(
                                  color: AppColors.cyanAccentDark,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.45,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(_selectedImage!, fit: BoxFit.cover),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(17, 28, 17, 15),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black.withOpacity(0.78)],
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Color(0xFF7DE2C1), size: 19),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selectedImage!.path.split(Platform.pathSeparator).last,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppStrings.isArabic ? 'تم التحميل' : 'IMAGE LOADED',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ============================================================
  // PROGRESS TRACKER
  // ============================================================

  Widget _buildProgressTracker() {
    final progress = _getProgressBarValue();
    final progressColor = _isUnsupportedImage ? AppColors.amber : AppColors.cyanAccentDark;
    final stages = AppStrings.isArabic
        ? ['تحديد النوع', 'تحميل النموذج', 'التحليل']
        : ['ROUTING', 'SPECIALIST', 'ANALYSIS'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 14, 17, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.035),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: AppColors.panelTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.account_tree_outlined, color: AppColors.cyanAccentDark, size: 18),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  AppStrings.t('analysis_status'),
                  style: const TextStyle(
                    color: AppColors.slateGrey,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: progressColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(color: progressColor, fontSize: 10, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _statusMessage,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _isUnsupportedImage ? const Color(0xFFB7791F) : AppColors.textMuted,
              fontSize: 11,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.panelTint,
              color: progressColor,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(stages.length, (index) {
              final reached = progress >= (index + 1) / stages.length ||
                  _currentStep == ProcessStep.complete;
              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: reached ? progressColor : AppColors.panelSoft,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: reached ? progressColor : AppColors.border,
                        ),
                      ),
                      child: Icon(
                        reached ? Icons.check_rounded : Icons.circle,
                        size: reached ? 12 : 5,
                        color: reached ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        stages[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: reached ? AppColors.slateGrey : AppColors.textMuted,
                          fontSize: 8,
                          fontWeight: reached ? FontWeight.w800 : FontWeight.w600,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  double _getProgressBarValue() {
    switch (_currentStep) {
      case ProcessStep.idle:
        return 0.0;

      case ProcessStep.routing:
        return 0.33;

      case ProcessStep.loadingSpecialist:
        return 0.66;

      case ProcessStep.diagnosing:
        return 0.85;

      case ProcessStep.complete:
        return 1.0;

      case ProcessStep.error:
        return 0.0;
    }
  }

  // ============================================================
  // RESULTS PANEL
  // ============================================================

  Widget _buildResultsPanel() {
    return ValueListenableBuilder<int>(
      valueListenable: AppPreferences.revision,
      builder: (context, revision, child) => _buildResultsPanelContent(),
    );
  }

  Widget _buildResultsPanelContent() {
    final isComplete = _currentStep == ProcessStep.complete;
    final hasResults = _finalResults != null;
    final canShowGradCam =
        _aiService.currentSpecialistName != null &&
        _routerResult?.label.trim().toLowerCase() != 'other' &&
        _finalResults != null &&
        _finalResults!.isNotEmpty &&
        isComplete;
    final canSaveReport =
        _finalResults != null &&
        _finalResults!.isNotEmpty &&
        isComplete &&
        !_isUnsupportedImage;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.045),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.cyanAccentDark, AppColors.cyanAccent],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.analytics_outlined, color: Colors.white, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('diagnostic_report'),
                      style: const TextStyle(
                        color: AppColors.slateGrey,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppStrings.isArabic ? 'ملخص مخرجات النماذج' : 'MODEL OUTPUT SUMMARY',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isComplete ? AppColors.green.withOpacity(0.09) : AppColors.panelTint,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isComplete ? AppColors.green.withOpacity(0.2) : AppColors.border,
                  ),
                ),
                child: Text(
                  isComplete
                      ? (AppStrings.isArabic ? 'مكتمل' : 'COMPLETE')
                      : (AppStrings.isArabic ? 'بانتظار التحليل' : 'AWAITING'),
                  style: TextStyle(
                    color: isComplete ? AppColors.green : AppColors.cyanAccentDark,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.35,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 28),
          if (_currentStep == ProcessStep.idle)
            Expanded(
              child: _buildResultsPlaceholder(
                icon: Icons.monitor_heart_outlined,
                title: AppStrings.t('no_results'),
                color: AppColors.textMuted,
              ),
            ),
          if (_currentStep == ProcessStep.error)
            Expanded(
              child: Center(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4F3),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.red.withOpacity(0.18)),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      AppStrings.t('analysis_error_details', params: {'details': _statusMessage}),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFB42318),
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (isComplete && _isUnsupportedImage)
            Expanded(
              child: _buildResultsPlaceholder(
                icon: Icons.image_not_supported_outlined,
                title: AppStrings.t('unsupported_image'),
                description: AppStrings.t('unsupported_image_description'),
                color: AppColors.amber,
              ),
            ),
          if (_routerResult != null && !_isUnsupportedImage)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.panelTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cyanAccent.withOpacity(0.22)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.center_focus_strong_rounded, color: AppColors.cyanAccentDark),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.t('detected_image_type'),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          AppPreferences.showModelScores
                              ? "${AppStrings.modelLabel(_routerResult!.label)}  ·  ${AppStrings.t('confidence_label')}: ${(_routerResult!.confidence * 100).toStringAsFixed(1)}%"
                              : AppStrings.modelLabel(_routerResult!.label),
                          style: const TextStyle(
                            color: AppColors.slateGrey,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.verified_rounded, color: AppColors.green, size: 19),
                ],
              ),
            ),
          if (hasResults)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      Text(
                        AppStrings.t('top_predictions'),
                        style: const TextStyle(
                          color: AppColors.slateGrey,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AppStrings.isArabic ? 'ترتيب الاحتمالات' : 'RANKED OUTPUTS',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _finalResults!.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final result = _finalResults![index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: index == 0 ? AppColors.panelTint : AppColors.panelSoft,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: index == 0
                                  ? AppColors.cyanAccent.withOpacity(0.27)
                                  : AppColors.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 25,
                                    height: 25,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: index == 0 ? AppColors.cyanAccentDark : Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${index + 1}',
                                      style: TextStyle(
                                        color: index == 0 ? Colors.white : AppColors.textMuted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      AppStrings.modelLabel(result.label),
                                      style: const TextStyle(
                                        color: AppColors.slateGrey,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  if (AppPreferences.showModelScores)
                                    Text(
                                      "${(result.confidence * 100).toStringAsFixed(1)}%",
                                      style: TextStyle(
                                        color: index == 0 ? AppColors.cyanAccentDark : AppColors.textMuted,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                              if (AppPreferences.showModelScores) ...[
                                const SizedBox(height: 9),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: LinearProgressIndicator(
                                    value: result.confidence.clamp(0.0, 1.0),
                                    backgroundColor: Colors.white,
                                    color: index == 0 ? AppColors.cyanAccentDark : const Color(0xFF8CA8BA),
                                    minHeight: 7,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 9),
                              _buildClinicalSymptomInfo(
                                ClinicalSymptomInfo.forResult(
                                  specialistModelName:
                                      _aiService.currentSpecialistName ?? '',
                                  label: result.label,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            )
          else if (_currentStep != ProcessStep.idle &&
              _currentStep != ProcessStep.error &&
              !_isUnsupportedImage &&
              _currentStep != ProcessStep.complete)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.cyanAccentDark),
              ),
            ),
          if (canShowGradCam) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: _isGeneratingGradCam || _lastInputTensor == null ? null : _showGradCam,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.cyanAccentDark,
                  side: BorderSide(color: AppColors.cyanAccent.withOpacity(0.5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: _isGeneratingGradCam
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cyanAccentDark),
                      )
                    : const Icon(Icons.center_focus_strong_rounded, size: 19),
                label: Text(
                  _isGeneratingGradCam
                      ? AppStrings.t('generating_gradcam')
                      : AppStrings.t('show_gradcam'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            ),
            if (_gradCamError != null) ...[
              const SizedBox(height: 7),
              SelectableText(
                _gradCamError!,
                style: const TextStyle(color: Color(0xFFB7791F), fontSize: 10),
              ),
            ],
          ],
          if (canSaveReport) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () {
                  setState(() {
                    showCustomDialogue = true;
                  });
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.slateGrey,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 19),
                label: Text(
                  AppStrings.t('save_pdf'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildClinicalSymptomInfo(ClinicalSymptomInfo info) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.medical_information_outlined,
                color: AppColors.cyanAccentDark,
                size: 15,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppStrings.isArabic
                      ? 'أعراض محتملة مرتبطة بهذه الفئة'
                      : 'POSSIBLE ASSOCIATED SYMPTOMS',
                  style: const TextStyle(
                    color: AppColors.cyanAccentDark,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.isArabic
                ? 'معلومات مرجعية عامة؛ النظام لا يستخرج أعراض المريض من صورة الأشعة.'
                : 'General reference only; the AI does not detect patient symptoms from the X-ray.',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 8,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            info.title,
            style: const TextStyle(
              color: AppColors.slateGrey,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (info.symptoms.isNotEmpty) ...[
            const SizedBox(height: 4),
            ...info.symptoms.map(
              (symptom) => Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Icon(
                        Icons.circle,
                        size: 5,
                        color: AppColors.cyanAccentDark,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        symptom,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 9,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            info.note,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 8.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsPlaceholder({
    required IconData icon,
    required String title,
    String? description,
    required Color color,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: color.withOpacity(0.09),
                borderRadius: BorderRadius.circular(23),
                border: Border.all(color: color.withOpacity(0.18)),
              ),
              child: Icon(icon, color: color, size: 38),
            ),
            const SizedBox(height: 17),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.slateGrey,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.6),
              ),
            ],
          ],
        ),
      ),
    );
  }
}