
import 'dart:io';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:radiologist_ai/ai_processing/diagnostic_result.dart';
import 'package:radiologist_ai/ai_processing/image_pre_processor.dart';
import 'package:file_picker/file_picker.dart';
import 'package:radiologist_ai/api/send_diagnosis.dart';
import 'package:radiologist_ai/body_of_main_view/header.dart';
import 'package:radiologist_ai/body_of_main_view/models/process_step.dart';
import 'package:radiologist_ai/body_of_main_view/sidebar.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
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

  final TextEditingController numController = TextEditingController();

  File? _selectedImage;

  ProcessStep _currentStep = ProcessStep.idle;

  String _statusMessage = "بانتظار الصورة...";

  DiagnosticResult? _routerResult;

  List<DiagnosticResult>? _finalResults;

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

      // قراءة صورة الأشعة
      pw.MemoryImage? xrayImage;

      if (_selectedImage != null && await _selectedImage!.exists()) {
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
        dialogTitle: 'Save Diagnostic Report',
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
          content: Text('تم حفظ التقرير بنجاح:\n$outputPath'),
        ),
      );

      return outputPath;
    } catch (e) {
      if (!mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ أثناء إنشاء التقرير: $e'),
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
        _statusMessage = "النظام جاهز (الموجه محمل)";
      });

      print('[AI INIT] تم تحميل نموذج التوجيه بنجاح.');
    } catch (e, stackTrace) {
      _logDiagnosticError('AI INIT ERROR', e, stackTrace);

      if (!mounted) return;

      setState(() {
        _currentStep = ProcessStep.error;
        _statusMessage =
            'فشل تهيئة نظام الذكاء الاصطناعي.\n'
            'الخطأ: $e\n\nStackTrace:\n$stackTrace';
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
        _currentStep == ProcessStep.loadingSpecialist) {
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

      if (!mounted) return;

      setState(() {
        _selectedImage = selectedFile;
        _currentStep = ProcessStep.routing;
        _routerResult = null;
        _finalResults = null;
        _statusMessage = "1. جاري معالجة الصورة والتوجيه...";
      });

      // 1. معالجة الصورة
      final inputTensor = await ImagePreProcessor.processImageAsTensor(
        selectedFile.path,
      );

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
              "الصورة غير مدعومة.\n"
              "يرجى اختيار صورة أشعة طبية من الأنواع المدعومة.";
        });

        // إيقاف المعالجة وعدم تحميل أي نموذج مختص
        return;
      }

      // 4. تحديث حالة التوجيه
      setState(() {
        _routerResult = routerResult;

        _currentStep = ProcessStep.loadingSpecialist;

        _statusMessage =
            "2. تم تحديد الأشعة: ${routerResult.label}. "
            "جاري تحميل النموذج المختص...";
      });

      // 5. تحميل النموذج المختص
      await _aiService.loadSpecialist(routerResult.label);

      if (!mounted) return;

      setState(() {
        _currentStep = ProcessStep.diagnosing;

        _statusMessage =
            "3. جاري فحص وتشخيص ${routerResult.label}...";
      });

      // 6. تشغيل نموذج التشخيص
      final finalResults = _aiService.runSpecialist(inputTensor);

      if (!mounted) return;

      // 7. عرض النتائج
      setState(() {
        _finalResults = finalResults;

        _currentStep = ProcessStep.complete;

        _statusMessage = "اكتمل التشخيص بنجاح.";
      });
    } catch (e, stackTrace) {
      _logDiagnosticError('AI ANALYSIS ERROR', e, stackTrace);

      if (!mounted) return;

      setState(() {
        _currentStep = ProcessStep.error;

        _statusMessage =
            'حدث خطأ أثناء تحليل الصورة.\n'
            'الخطأ: $e\n\nStackTrace:\n$stackTrace';
      });
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    numController.dispose();
    _aiService.dispose();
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
                child: Container(
                  color: const Color(0xFFF3F7FB),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: SafeArea(
                      child: LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = constraints.maxWidth < 1080;
                        final leftColumn = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDragDropZone(),
                            const SizedBox(height: 20),
                            _buildProgressTracker(),
                            const SizedBox(height: 20),
                            _buildFeet(),
                          ],
                        );

                        return SingleChildScrollView(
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
                                    leftColumn,
                                    const SizedBox(height: 20),
                                    _buildResultsPanel(),
                                  ] else
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(flex: 6, child: leftColumn),
                                        const SizedBox(width: 22),
                                        Expanded(flex: 5, child: _buildResultsPanel()),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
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
                    const SnackBar(
                      content: Text(
                        'Please select an X-ray image first',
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
                    const SnackBar(
                      content: Text(
                        'لا توجد نتائج تشخيص صالحة لحفظها.',
                      ),
                    ),
                  );

                  return;
                }

                // التأكد من وجود رقم المريض
                if (numController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter patient ID'),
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

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'تم حفظ التقرير والبيانات بنجاح',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  print("Save diagnosis error: $e");

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'حدث خطأ أثناء حفظ التشخيص: $e',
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

              text: "ادخل الرقم الوطني",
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('التخصصات المدعومة',
                        style: TextStyle(
                          color: Color(0xFF17324A),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        )),
                    SizedBox(height: 3),
                    Text('التصنيفات المرتبطة بالنماذج المتاحة داخل التطبيق',
                        style: TextStyle(
                          color: Color(0xFF8295A5),
                          fontSize: 11,
                        )),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F5F8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${sectionstext.length} فئة',
                    style: const TextStyle(
                      color: Color(0xFF60788A),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    )),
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
                      sectionstext[index][0].toUpperCase() +
                          sectionstext[index].substring(1),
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
              const Text('إدخال صورة الأشعة',
                  style: TextStyle(
                    color: Color(0xFF17324A),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  )),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF6F8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('01  /  IMAGE INPUT',
                    style: TextStyle(
                      color: Color(0xFF087F91),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    )),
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
              height: 350,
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
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFDDF5F5), Color(0xFFEAF1FA)],
                            ),
                            borderRadius: BorderRadius.circular(27),
                          ),
                          child: const Icon(Icons.cloud_upload_rounded,
                              size: 48, color: Color(0xFF087F91)),
                        ),
                        const SizedBox(height: 22),
                        const Text('اختر صورة الأشعة للبدء',
                            style: TextStyle(
                              color: Color(0xFF17324A),
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            )),
                        const SizedBox(height: 9),
                        Text(
                          isProcessing
                              ? 'تتم معالجة الصورة حالياً...'
                              : 'اضغط هنا لتصفح الملفات على جهازك',
                          style: const TextStyle(
                            color: Color(0xFF8195A5),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 21),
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
                              child: const Row(
                                children: [
                                  Icon(Icons.check_circle_rounded,
                                      color: Color(0xFF6CE0CF), size: 18),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'تم اختيار صورة — اضغط لاستبدالها',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Icon(Icons.swap_horiz_rounded,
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

  // PROGRESS TRACKER
  // ============================================================

  Widget _buildProgressTracker() {
    final progress = _getProgressBarValue();
    const stages = ['تهيئة الصورة', 'تحديد النوع', 'التحليل التخصصي'];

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
              const Expanded(
                child: Text('مراحل المعالجة',
                    style: TextStyle(
                      color: Color(0xFF17324A),
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    )),
              ),
              Text('${(progress * 100).toInt()}%',
                  style: const TextStyle(
                    color: Color(0xFF087F91),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  )),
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
                  progress > (index / stages.length) &&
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
    final hasResults = _finalResults != null && _finalResults!.isNotEmpty;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 650),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('نتائج التحليل',
                        style: TextStyle(
                          color: Color(0xFF17324A),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        )),
                    SizedBox(height: 3),
                    Text('مخرجات النماذج الذكية',
                        style: TextStyle(
                          color: Color(0xFF91A2AF),
                          fontSize: 11,
                        )),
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
                  hasResults ? 'مكتمل' : 'بانتظار البيانات',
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
            _buildResultPlaceholder(
              icon: Icons.document_scanner_outlined,
              title: 'لا توجد نتائج حتى الآن',
              subtitle: 'اختر صورة أشعة من القسم المقابل لبدء التحليل.',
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
                'تعذر إكمال التحليل. التفاصيل:\n\n$_statusMessage',
                style: const TextStyle(
                  color: Color(0xFFB83C32),
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ),

          if (_currentStep == ProcessStep.complete && _isUnsupportedImage)
            _buildResultPlaceholder(
              icon: Icons.image_not_supported_outlined,
              title: 'الصورة غير مدعومة',
              subtitle: 'يرجى اختيار صورة أشعة طبية من الأنواع المرتبطة بالنماذج المتاحة.',
              warning: true,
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
                        const Text('التصنيف الأولي للصورة',
                            style: TextStyle(
                              color: Color(0xFF6F8796),
                              fontSize: 11,
                            )),
                        const SizedBox(height: 4),
                        Text(_routerResult!.label,
                            style: const TextStyle(
                              color: Color(0xFF17324A),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            )),
                      ],
                    ),
                  ),
                  Text(
                    '${(_routerResult!.confidence * 100).toStringAsFixed(1)}%',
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
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 42,
                    height: 42,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Color(0xFF0A9BA8),
                    ),
                  ),
                  SizedBox(height: 16),
                  Text('جارٍ تحليل الصورة...',
                      style: TextStyle(
                        color: Color(0xFF597386),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      )),
                ],
              ),
            ),

          if (hasResults) ...[
            const SizedBox(height: 20),
            const Text('أبرز النتائج المرشحة',
                style: TextStyle(
                  color: Color(0xFF405D71),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                )),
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
                          child: Text('${index + 1}',
                              style: TextStyle(
                                color: index == 0
                                    ? Colors.white
                                    : const Color(0xFF647B8C),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              )),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(result.label,
                              style: const TextStyle(
                                color: Color(0xFF263F53),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              )),
                        ),
                        Text('$percent%',
                            style: const TextStyle(
                              color: Color(0xFF087F91),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            )),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: LinearProgressIndicator(
                        value: result.confidence,
                        backgroundColor: const Color(0xFFE4ECF1),
                        color: index == 0
                            ? const Color(0xFF0A9BA8)
                            : const Color(0xFF91B9C4),
                        minHeight: 8,
                      ),
                    ),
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
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded,
                      color: Color(0xFFB27A1A), size: 19),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'النتائج مؤشرات صادرة عن النموذج وليست تشخيصاً طبياً نهائياً.',
                      style: TextStyle(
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

          if (_finalResults != null &&
              _finalResults!.isNotEmpty &&
              _currentStep == ProcessStep.complete &&
              !_isUnsupportedImage) ...[
            const SizedBox(height: 21),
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
                label: const Text('إنشاء وحفظ التقرير',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    )),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultPlaceholder({
    required IconData icon,
    required String title,
    required String subtitle,
    bool warning = false,
  }) {
    final color = warning
        ? const Color(0xFFB7791F)
        : const Color(0xFF087F91);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 45),
      decoration: BoxDecoration(
        color: warning ? const Color(0xFFFFFAF0) : const Color(0xFFF6FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: warning ? const Color(0xFFF5E2B8) : const Color(0xFFE5EEF3),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: color.withOpacity(0.09),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(height: 17),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF2C485D),
                fontWeight: FontWeight.w800,
                fontSize: 15,
              )),
          const SizedBox(height: 7),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF8295A5),
                fontSize: 12,
                height: 1.6,
              )),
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
        color: const Color(0xFFEAF4F7),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFD7E8ED)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF607D8B),
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
