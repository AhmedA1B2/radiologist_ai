
import 'dart:async';
import 'dart:io';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:radiologist_ai/ai_processing/diagnostic_result.dart';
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
      body: Stack(
        children: [
          Row(
            children: [
              Sidebar(),

              Expanded(
                flex: 7,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF8FBFE), Color(0xFFEAF2F8)],
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Header(),

                      const SizedBox(height: 26),

                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // منطقة الصورة والتتبع
                            Expanded(
                              flex: 1,
                              child: Column(
                                children: [
                                  _buildDragDropZone(),

                                  const SizedBox(height: 24),

                                  _buildProgressTracker(),

                                  const SizedBox(height: 24),

                                  _buildFeet(),
                                ],
                              ),
                            ),

                            const SizedBox(width: 24),

                            // منطقة النتائج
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
                // التأكد من وجود صورة
                if (_selectedImage == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppStrings.t('select_image_first'),
                      ),
                    ),
                  );

                  return;
                }

                // التأكد من وجود نتائج تشخيص
                if (_finalResults == null ||
                    _finalResults!.isEmpty ||
                    _isUnsupportedImage) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppStrings.t('no_valid_results'),
                      ),
                    ),
                  );

                  return;
                }

                // التأكد من وجود رقم المريض
                if (numController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppStrings.t('enter_patient_id')),
                    ),
                  );

                  return;
                }

                try {
                  setState(() {
                    showCustomDialogue = false;
                  });

                  // 1. إنشاء وحفظ PDF
                  final String? pdfPath =
                      await _saveDiagnosticAsPdf();

                  if (pdfPath == null) {
                    return;
                  }

                  if (!mounted) return;

                  // 2. إرسال PDF وصورة الأشعة إلى السيرفر
                  final success = await SendDiagnosis().addDiagnosi(
                    // ignore: use_build_context_synchronously
                    context,
                    numController.text.trim(),
                    DateTime.now().toString(),
                    pdfPath,
                    _selectedImage!.path,
                  );

                  // 3. عند نجاح الحفظ
                  if (success && mounted) {
                    setState(() {
                      showCustomDialogue = false;
                      numController.clear();
                    });

                    // ignore: use_build_context_synchronously
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppStrings.t('diagnosis_saved'),
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  // ignore: avoid_print
                  print("Save diagnosis error: $e");

                  if (!mounted) return;

                  // ignore: use_build_context_synchronously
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
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A3852), Color(0xFF10263D)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF142B43).withOpacity(0.11),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: List.generate(sectionstext.length, (index) {
              final bool isSelected =
                  _routerResult != null &&
                  _routerResult!.label.toLowerCase() ==
                      sectionstext[index].toLowerCase();

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.cyanAccent
                      : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Text(
                      "${index + 1}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),

                    SizedBox(
                      width: 30,
                      height: 30,
                      child: Image.asset(
                        sectionsimg[index],
                        fit: BoxFit.contain,
                      ),
                    ),

                    Text(
                      AppStrings.modelLabel(sectionstext[index]),
                      style: const TextStyle(
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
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
        height: 350,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B3B55), Color(0xFF10263D)],
          ),
          border: Border.all(
            color: AppColors.cyanAccent.withOpacity(0.62),
            width: 1.6,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0C263D).withOpacity(0.18),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),

        child: _selectedImage == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      color: AppColors.cyanAccent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppColors.cyanAccent.withOpacity(0.23)),
                    ),
                    child: const Icon(
                      Icons.cloud_upload_rounded,
                      size: 54,
                      color: AppColors.cyanAccent,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    AppStrings.t('choose_xray'),
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                    ),
                  ),

                  SizedBox(height: 8),

                  Text(
                    AppStrings.t('supported_formats'),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  _selectedImage!,
                  fit: BoxFit.cover,
                ),
              ),
      ),
    );
  }

  // ============================================================
  // PROGRESS TRACKER
  // ============================================================

  Widget _buildProgressTracker() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF183550), Color(0xFF10263D)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.09)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142B43).withOpacity(0.12),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.cyanAccent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.radar_rounded, color: AppColors.cyanAccent, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  AppStrings.t('analysis_status'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.cyanAccent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            _statusMessage,
            style: TextStyle(
              color: _isUnsupportedImage
                  ? Colors.orangeAccent
                  : AppColors.cyanAccent,
            ),
          ),

          const SizedBox(height: 16),

          LinearProgressIndicator(
            value: _getProgressBarValue(),
            backgroundColor: const Color(0xFF2B435A),
            color: _isUnsupportedImage
                ? Colors.orangeAccent
                : AppColors.cyanAccent,
            minHeight: 9,
            borderRadius: BorderRadius.circular(8),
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
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF183550), Color(0xFF10263D)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.17)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF132A42).withOpacity(0.18),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.cyanAccent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.analytics_rounded,
                  color: AppColors.cyanAccent,
                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              Text(
                AppStrings.t('diagnostic_report'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),

          const Divider(
            color: Colors.white24,
            height: 32,
          ),

          // الحالة الابتدائية
          if (_currentStep == ProcessStep.idle)
            Expanded(
              child: Center(
                child: Text(
                  AppStrings.t('no_results'),
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),

          // حالة الخطأ الحقيقي فقط
          if (_currentStep == ProcessStep.error)
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: SelectableText(
                    AppStrings.t('analysis_error_details', params: {'details': _statusMessage}),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),

          // حالة الصورة غير المدعومة
          if (_currentStep == ProcessStep.complete &&
              _isUnsupportedImage)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.orangeAccent,
                      size: 75,
                    ),

                    SizedBox(height: 20),

                    Text(
                      AppStrings.t('unsupported_image'),
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    SizedBox(height: 12),

                    Text(
                      AppStrings.t('unsupported_image_description'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // نوع الأشعة المكتشف
          if (_routerResult != null &&
              !_isUnsupportedImage)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t('detected_image_type'),
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 4),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cyanAccent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.cyanAccent,
                    ),
                  ),

                  child: Text(
                    AppPreferences.showModelScores
                        ? "${AppStrings.modelLabel(_routerResult!.label)} "
                            "(${AppStrings.t('confidence_label')}: ${(_routerResult!.confidence * 100).toStringAsFixed(1)}%)"
                        : AppStrings.modelLabel(_routerResult!.label),
                    style: const TextStyle(
                      color: AppColors.cyanAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),

          // النتائج التشخيصية
          if (_finalResults != null)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t('top_predictions'),
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Expanded(
                    child: ListView.builder(
                      itemCount: _finalResults!.length,
                      itemBuilder: (context, index) {
                        final result = _finalResults![index];

                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: 16,
                          ),

                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    AppStrings.modelLabel(result.label),
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  if (AppPreferences.showModelScores)
                                    Text(
                                      "${(result.confidence * 100).toStringAsFixed(1)}%",
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),

                              if (AppPreferences.showModelScores) ...[
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: result.confidence.clamp(0.0, 1.0),
                                  backgroundColor: const Color(0xFF2B435A),
                                  color: index == 0
                                      ? AppColors.cyanAccent
                                      : Colors.white38,
                                  minHeight: 10,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            )

          // مؤشر التحميل
          else if (_currentStep != ProcessStep.idle &&
              _currentStep != ProcessStep.error &&
              !_isUnsupportedImage &&
              _currentStep != ProcessStep.complete)
            Expanded(
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.cyanAccent,
                ),
              ),
            ),


          // Grad-CAM is available for a completed supported specialist diagnosis.
          if (_aiService.currentSpecialistName != null &&
              _routerResult?.label.trim().toLowerCase() != 'other' &&
              _finalResults != null &&
              _finalResults!.isNotEmpty &&
              _currentStep == ProcessStep.complete) ...[
            const Divider(color: Colors.white24, height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isGeneratingGradCam || _lastInputTensor == null
                    ? null
                    : _showGradCam,
                icon: _isGeneratingGradCam
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.local_fire_department_outlined),
                label: Text(
                  _isGeneratingGradCam
                      ? AppStrings.t('generating_gradcam')
                      : AppStrings.t('show_gradcam'),
                ),
              ),
            ),
            if (_gradCamError != null) ...[
              const SizedBox(height: 8),
              SelectableText(
                _gradCamError!,
                style: const TextStyle(
                  color: Colors.orangeAccent,
                  fontSize: 11,
                ),
              ),
            ],
          ],

          // زر الطباعة: يظهر فقط عند وجود نتائج فعلية
          if (_finalResults != null &&
              _finalResults!.isNotEmpty &&
              _currentStep == ProcessStep.complete &&
              !_isUnsupportedImage) ...[
            const Divider(
              color: Colors.white24,
              height: 32,
            ),

            Center(
              child: TextButton(
                onPressed: () {
                  setState(() {
                    showCustomDialogue = true;
                  });
                },

                child: Text(
                  AppStrings.t('save_pdf'),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 28,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
