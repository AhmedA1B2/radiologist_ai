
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
              const Sidebar(),
              Expanded(
                child: Directionality(
                  textDirection: AppStrings.isArabic
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: SafeArea(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = constraints.maxWidth < 1000;
                        final analysisColumn = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDragDropZone(),
                            const SizedBox(height: 20),
                            _buildProgressTracker(),
                            const SizedBox(height: 20),
                            _buildFeet(),
                          ],
                        );

                        return Container(
                          color: const Color(0xFFF3F7FB),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(26),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 1500),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const Header(),
                                    const SizedBox(height: 26),
                                    if (compact) ...[
                                      analysisColumn,
                                      const SizedBox(height: 20),
                                      _buildResultsPanel(),
                                    ] else
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(flex: 6, child: analysisColumn),
                                          const SizedBox(width: 22),
                                          Expanded(flex: 5, child: _buildResultsPanel()),
                                        ],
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
    const sectionstext = [
      'brain', 'chest', 'teeth', 'knee', 'liver', 'other',
      'hand', 'elbow', 'finger', 'forearm', 'humerus', 'shoulder', 'wrist',
    ];
    const sectionsimg = [
      'assets/imgs/brain.png', 'assets/imgs/chest.png', 'assets/imgs/tooth.png',
      'assets/imgs/knee.png', 'assets/imgs/liver.png', 'assets/imgs/other.png',
      'assets/imgs/hand.png', 'assets/imgs/elbow.png', 'assets/imgs/finger.png',
      'assets/imgs/forearm.png', 'assets/imgs/humerus.png',
      'assets/imgs/shoulder.png', 'assets/imgs/wrist.png',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2EAF0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF18364D).withOpacity(0.045),
            blurRadius: 18,
            offset: const Offset(0, 7),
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
                  color: const Color(0xFFE8F7F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.grid_view_rounded,
                    color: Color(0xFF087F91), size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('about_categories_heading'),
                      style: const TextStyle(
                        color: Color(0xFF17324A),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppStrings.t('about_categories_note'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF8295A5),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F5F8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  sectionstext.length.toString(),
                  style: const TextStyle(
                    color: Color(0xFF60788A),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: List.generate(sectionstext.length, (index) {
              final isSelected = _routerResult != null &&
                  _routerResult!.label.toLowerCase() ==
                      sectionstext[index].toLowerCase();

              return AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFE1F6F7)
                      : const Color(0xFFF6F9FB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF6BCBD2)
                        : const Color(0xFFE8EEF2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 25,
                      height: 25,
                      child: Image.asset(sectionsimg[index], fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppStrings.modelLabel(sectionstext[index]),
                      style: TextStyle(
                        color: isSelected
                            ? const Color(0xFF087F91)
                            : const Color(0xFF50697D),
                        fontSize: 11,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.check_circle_rounded,
                          color: Color(0xFF0A9BA8), size: 14),
                    ],
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // IMAGE PICKER
  // ============================================================

  Widget _buildDragDropZone() {
    final isProcessing = _currentStep == ProcessStep.routing ||
        _currentStep == ProcessStep.diagnosing ||
        _currentStep == ProcessStep.loadingSpecialist;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 3, bottom: 11),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.t('choose_xray'),
                  style: const TextStyle(
                    color: Color(0xFF17324A),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF6F8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'JPG  ·  JPEG  ·  PNG',
                  style: const TextStyle(
                    color: Color(0xFF087F91),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isProcessing ? null : _pickAndProcessImage,
            borderRadius: BorderRadius.circular(22),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 310,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white, Color(0xFFF0F9FA)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isProcessing
                      ? const Color(0xFFB7D6DE)
                      : const Color(0xFF91CDD4),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1B5669).withOpacity(0.055),
                    blurRadius: 22,
                    offset: const Offset(0, 9),
                  ),
                ],
              ),
              child: _selectedImage == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFDDF5F5), Color(0xFFEAF1FA)],
                            ),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Icon(
                            isProcessing
                                ? Icons.hourglass_top_rounded
                                : Icons.cloud_upload_rounded,
                            size: 43,
                            color: const Color(0xFF087F91),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          isProcessing
                              ? AppStrings.t('analysis_processing')
                              : AppStrings.t('choose_xray'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF17324A),
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          AppStrings.t('supported_formats'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF8195A5),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Wrap(
                          spacing: 8,
                          children: [
                            _UploadFormatTag(label: 'JPG'),
                            _UploadFormatTag(label: 'JPEG'),
                            _UploadFormatTag(label: 'PNG'),
                          ],
                        ),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(21),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_selectedImage!, fit: BoxFit.contain),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 13),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    const Color(0xFF102B43).withOpacity(0.88),
                                  ],
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle_rounded,
                                      color: Color(0xFF6CE0CF), size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _selectedImage!.path
                                          .split(Platform.pathSeparator)
                                          .last,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.swap_horiz_rounded,
                                      color: Colors.white, size: 19),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PROGRESS TRACKER
  // ============================================================

  Widget _buildProgressTracker() {
    final progress = _getProgressBarValue();
    final stages = [
      AppStrings.t('workflow_step1_title'),
      AppStrings.t('workflow_step2_title'),
      AppStrings.t('workflow_step3_title'),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2EAF0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF18364D).withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.monitor_heart_outlined,
                  color: Color(0xFF087F91), size: 21),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  AppStrings.t('analysis_status'),
                  style: const TextStyle(
                    color: Color(0xFF17324A),
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                (progress * 100).toInt().toString() + '%',
                style: const TextStyle(
                  color: Color(0xFF087F91),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFEDF2F5),
              color: _isUnsupportedImage
                  ? const Color(0xFFE5A23B)
                  : const Color(0xFF0A9BA8),
            ),
          ),
          const SizedBox(height: 15),
          Text(
            _statusMessage,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _isUnsupportedImage
                  ? const Color(0xFFB7791F)
                  : const Color(0xFF61798B),
              fontSize: 12,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 17),
          Row(
            children: List.generate(stages.length, (index) {
              final threshold = (index + 1) / stages.length;
              final complete = progress >= threshold;
              final active = !complete &&
                  progress > index / stages.length &&
                  progress < threshold;

              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 25,
                      height: 25,
                      decoration: BoxDecoration(
                        color: complete || active
                            ? const Color(0xFFE0F5F5)
                            : const Color(0xFFF0F3F6),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: complete || active
                              ? const Color(0xFF8DD5D8)
                              : const Color(0xFFE1E8ED),
                        ),
                      ),
                      child: Icon(
                        complete ? Icons.check_rounded : Icons.circle,
                        size: complete ? 15 : 7,
                        color: complete || active
                            ? const Color(0xFF087F91)
                            : const Color(0xFFB6C4CE),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        stages[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: complete || active
                              ? const Color(0xFF36566C)
                              : const Color(0xFF9AABB7),
                          fontSize: 10,
                          fontWeight: complete || active
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (index != stages.length - 1)
                      Container(
                        width: 13,
                        height: 1,
                        color: const Color(0xFFD9E3E9),
                        margin: const EdgeInsets.symmetric(horizontal: 5),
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
    final hasResults = _finalResults != null && _finalResults!.isNotEmpty;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 620),
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2EAF0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF18364D).withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F7F8),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.analytics_rounded,
                    color: Color(0xFF087F91), size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('diagnostic_report'),
                      style: const TextStyle(
                        color: Color(0xFF17324A),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppStrings.t('top_predictions'),
                      style: const TextStyle(
                        color: Color(0xFF91A2AF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: hasResults
                      ? const Color(0xFFE7F7F2)
                      : const Color(0xFFF0F4F7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hasResults
                      ? AppStrings.t('analysis_complete')
                      : AppStrings.t('analysis_status'),
                  style: TextStyle(
                    color: hasResults
                        ? const Color(0xFF16836D)
                        : const Color(0xFF8093A2),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFEAF0F3), height: 1),
          const SizedBox(height: 19),

          if (_currentStep == ProcessStep.idle)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 55),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEAF0F3)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.document_scanner_outlined,
                      size: 42, color: Color(0xFF9AADB9)),
                  const SizedBox(height: 14),
                  Text(
                    AppStrings.t('no_results'),
                    style: const TextStyle(
                      color: Color(0xFF405D71),
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    AppStrings.t('waiting_for_image'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF91A2AF),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

          if (_currentStep == ProcessStep.error)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF2F0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFD5CE)),
              ),
              child: SelectableText(
                AppStrings.t('analysis_error_details',
                    params: {'details': _statusMessage}),
                style: const TextStyle(
                  color: Color(0xFFB83C32),
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ),

          if (_currentStep == ProcessStep.complete && _isUnsupportedImage)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 48),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8ED),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF5E4C3)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.image_not_supported_outlined,
                      size: 43, color: Color(0xFFD99A3D)),
                  const SizedBox(height: 14),
                  Text(
                    AppStrings.t('unsupported_image'),
                    style: const TextStyle(
                      color: Color(0xFF8C6427),
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.t('unsupported_image_description'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF987B4D),
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),

          if (_routerResult != null && !_isUnsupportedImage)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FAFA),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFCBEDEE)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.center_focus_strong_rounded,
                        color: Color(0xFF087F91)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.t('detected_image_type'),
                          style: const TextStyle(
                            color: Color(0xFF6F8796),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.modelLabel(_routerResult!.label),
                          style: const TextStyle(
                            color: Color(0xFF17324A),
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (AppPreferences.showModelScores)
                    Text(
                      (_routerResult!.confidence * 100).toStringAsFixed(1) + '%',
                      style: const TextStyle(
                        color: Color(0xFF087F91),
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                ],
              ),
            ),

          if (_currentStep != ProcessStep.idle &&
              _currentStep != ProcessStep.error &&
              !_isUnsupportedImage &&
              !hasResults)
            Container(
              height: 220,
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 42,
                    height: 42,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Color(0xFF0A9BA8),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _statusMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF597386),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

          if (hasResults) ...[
            const SizedBox(height: 20),
            Text(
              AppStrings.t('top_predictions'),
              style: const TextStyle(
                color: Color(0xFF405D71),
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            ..._finalResults!.asMap().entries.map((entry) {
              final index = entry.key;
              final result = entry.value;
              final percent = (result.confidence * 100).toStringAsFixed(1);

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: index == 0
                      ? const Color(0xFFF0FAFA)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: index == 0
                        ? const Color(0xFFBDE7E8)
                        : const Color(0xFFEAF0F3),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: index == 0
                                ? const Color(0xFF087F91)
                                : const Color(0xFFE5EDF2),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            (index + 1).toString(),
                            style: TextStyle(
                              color: index == 0
                                  ? Colors.white
                                  : const Color(0xFF647B8C),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.modelLabel(result.label),
                            style: const TextStyle(
                              color: Color(0xFF263F53),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (AppPreferences.showModelScores)
                          Text(
                            percent + '%',
                            style: const TextStyle(
                              color: Color(0xFF087F91),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                    if (AppPreferences.showModelScores) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: LinearProgressIndicator(
                          value: result.confidence.clamp(0.0, 1.0),
                          backgroundColor: const Color(0xFFE4ECF1),
                          color: index == 0
                              ? const Color(0xFF0A9BA8)
                              : const Color(0xFF91B9C4),
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF7E4B7)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: Color(0xFFB27A1A), size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      AppStrings.t('medical_notice_text'),
                      style: const TextStyle(
                        color: Color(0xFF8B681F),
                        fontSize: 11,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_aiService.currentSpecialistName != null &&
              _routerResult?.label.trim().toLowerCase() != 'other' &&
              _finalResults != null &&
              _finalResults!.isNotEmpty &&
              _currentStep == ProcessStep.complete) ...[
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isGeneratingGradCam || _lastInputTensor == null
                    ? null
                    : _showGradCam,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF173F59),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE8EEF2),
                  disabledForegroundColor: const Color(0xFF90A2AE),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            if (_gradCamError != null) ...[
              const SizedBox(height: 8),
              SelectableText(
                _gradCamError!,
                style: const TextStyle(
                  color: Color(0xFFB7791F),
                  fontSize: 11,
                ),
              ),
            ],
          ],

          if (hasResults &&
              _currentStep == ProcessStep.complete &&
              !_isUnsupportedImage) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    showCustomDialogue = true;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF087F91),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                label: Text(
                  AppStrings.t('save_pdf'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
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



class _UploadFormatTag extends StatelessWidget {
  const _UploadFormatTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5F7),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFD5EAED)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF087F91),
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
