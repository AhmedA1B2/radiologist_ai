import 'package:flutter/material.dart';
import 'package:radiologist_ai/api/crud.dart';
import 'package:radiologist_ai/api/links.dart';
import 'package:radiologist_ai/body_of_main_view/sidebar.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
import 'package:radiologist_ai/core/app_preferences.dart';
import 'package:radiologist_ai/core/app_strings.dart';
import 'package:radiologist_ai/main.dart';
import 'package:url_launcher/url_launcher.dart';

class DiagnosticRecord {
  final int diagnosisId;
  final int patientId;
  final String date;
  final String file;
  final String image;

  const DiagnosticRecord({
    required this.diagnosisId,
    required this.patientId,
    required this.date,
    required this.file,
    required this.image,
  });
}

class ViewDashboard extends StatefulWidget {
  const ViewDashboard({super.key});

  @override
  State<ViewDashboard> createState() => _ViewDashboardState();
}

class _ViewDashboardState extends State<ViewDashboard> {
  final TextEditingController _searchController = TextEditingController();

  ///////////////////////////////////////////
  //////////////////API//////////////////////
  ///////////////////////////////////////////
  final Crud _crud = Crud();

  bool isLoading = false;

  Future<void> getViewRecords() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    try {
      final response = await _crud.postRequest(linkAiResultView, {});

      if (!mounted) return;

      if (response is Map &&
          response['status']?.toString() == 'success' &&
          response['data'] is List) {
        final List<dynamic> data = response['data'] as List<dynamic>;
        final parsedRecords = data.map((item) {
          if (item is! Map) {
            throw const FormatException(
              'The records response contains an invalid item.',
            );
          }

          return DiagnosticRecord(
            diagnosisId: int.parse(item['diagnosis_id'].toString()),
            patientId: int.parse(item['patient_id'].toString()),
            date: item['date'].toString(),
            file: item['file'].toString(),
            image: item['img'].toString(),
          );
        }).toList();

        setState(() {
          _records
            ..clear()
            ..addAll(parsedRecords);
        });
      } else {
        setState(_records.clear);
      }
    } catch (error) {
      debugPrint('getViewRecords error: $error');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('records_load_failed', params: {'error': error}))),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  final List<DiagnosticRecord> _records = [];
  final Set<int> _deletingRecordIds = {};

  String _searchText = '';

  List<DiagnosticRecord> get _filteredRecords {
    if (_searchText.trim().isEmpty) {
      return _records;
    }

    final query = _searchText.trim().toLowerCase();

    return _records.where((record) {
      return record.patientId.toString().contains(query) ||
          record.file.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();

    _searchController.addListener(() {
      if (!mounted) return;
      setState(() {
        _searchText = _searchController.text;
      });
    });

    getViewRecords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _deleteRecord(DiagnosticRecord record) async {
    final diagnosisId = record.diagnosisId;

    if (_deletingRecordIds.contains(diagnosisId)) return;

    if (AppPreferences.confirmBeforeDelete) {
      final shouldDelete = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Directionality(
          textDirection: AppStrings.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: AppColors.slateGrey,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              AppStrings.t('delete_report'),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              AppStrings.t('delete_confirm_body', params: {'id': record.patientId}),
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(
                  AppStrings.t('cancel'),
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(AppStrings.t('delete')),
              ),
            ],
          ),
        ),
      );

      if (shouldDelete != true || !mounted) return;
    }

    setState(() => _deletingRecordIds.add(diagnosisId));

    try {
      final response = await _crud.postRequest(
        linkAiResultDelete,
        {'diagnosis_id': diagnosisId.toString()},
      );

      if (!mounted) return;

      final succeeded =
          response is Map && response['status']?.toString() == 'success';

      if (!succeeded) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.t('delete_failed')),
          ),
        );
        return;
      }

      setState(() {
        _records.removeWhere((item) => item.diagnosisId == diagnosisId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('delete_success'))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('delete_error', params: {'error': error}))),
      );
    } finally {
      if (mounted) {
        setState(() => _deletingRecordIds.remove(diagnosisId));
      }
    }
  }

  Future<void> _openPdf(DiagnosticRecord record) async {
    try {
      final Uri url = Uri.parse(record.file);

      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Open PDF error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.t('open_report_failed'))));
    }
  }

  void _createNewReport() {
    thisIndex = 0;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil("main_dashboard", (route) => false);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: Row(
        children: [
          Sidebar(),
          Expanded(
            flex: 7,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: _buildMainContent(),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // MAIN CONTENT
  // =========================================================

  Widget _buildMainContent() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(35, 30, 35, 35),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 65),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),

                const SizedBox(height: 30),

                _buildTopSection(),

                const SizedBox(height: 28),

                _buildRecordsHeader(),

                const SizedBox(height: 18),

                _buildRecordsList(),
              ],
            ),
          ),
        );
      },
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.panelTint,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.cyanAccent.withOpacity(0.22)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.folder_special_outlined, size: 15, color: AppColors.cyanAccentDark),
                    const SizedBox(width: 7),
                    Text(
                      AppStrings.isArabic ? 'إدارة السجلات الطبية' : 'CLINICAL RECORD MANAGEMENT',
                      style: const TextStyle(
                        color: AppColors.cyanAccentDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppStrings.t('records_title'),
                style: const TextStyle(
                  color: AppColors.slateGrey,
                  fontSize: 31,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t('records_subtitle'),
                style: const TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.slateGrey.withOpacity(0.035),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.isArabic ? 'السجلات المعروضة' : 'VISIBLE RECORDS',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.folder_copy_outlined, color: AppColors.cyanAccentDark, size: 19),
                  const SizedBox(width: 7),
                  Text(
                    '${_filteredRecords.length}',
                    style: const TextStyle(
                      color: AppColors.slateGrey,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // SEARCH + CREATE
  // =========================================================

  Widget _buildTopSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final searchField = Container(
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.slateGrey.withOpacity(0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: AppColors.slateGrey, fontSize: 14, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              border: InputBorder.none,
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.cyanAccentDark, size: 23),
              suffixIcon: _searchText.isNotEmpty
                  ? IconButton(
                      onPressed: () => _searchController.clear(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    )
                  : null,
              hintText: AppStrings.t('records_search_hint'),
              hintStyle: const TextStyle(color: Color(0xFF91A1B1), fontSize: 13),
              contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 18),
            ),
          ),
        );

        final createButton = SizedBox(
          height: 58,
          child: ElevatedButton.icon(
            onPressed: _createNewReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyanAccentDark,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            icon: const Icon(Icons.add_rounded, size: 22),
            label: Text(
              AppStrings.t('new_report'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
        );

        if (constraints.maxWidth < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 12),
              createButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: searchField),
            const SizedBox(width: 14),
            createButton,
          ],
        );
      },
    );
  }

  // =========================================================
  // LIST HEADER
  // =========================================================

  Widget _buildRecordsHeader() {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.panelTint,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(Icons.view_list_rounded, color: AppColors.cyanAccentDark, size: 19),
        ),
        const SizedBox(width: 10),
        Text(
          AppStrings.t('previous_reports'),
          style: const TextStyle(
            color: AppColors.slateGrey,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 11),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.cyanAccentDark,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${_filteredRecords.length}',
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ),
        const Spacer(),
        if (_searchText.isNotEmpty)
          Flexible(
            child: Text(
              AppStrings.t('search_results_for', params: {'query': _searchText}),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ),
      ],
    );
  }

  // =========================================================
  // RECORDS
  // =========================================================

  Widget _buildRecordsList() {
    final records = _filteredRecords;

    if (records.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: records.map((record) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildRecordCard(record),
        );
      }).toList(),
    );
  }

  // =========================================================
  // RECORD CARD
  // =========================================================

  Widget _buildRecordCard(DiagnosticRecord record) {
    return Container(
      constraints: const BoxConstraints(minHeight: 174),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.045),
            blurRadius: 17,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            _buildImagePreview(record),
            const SizedBox(width: 19),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.panelTint,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: AppColors.cyanAccent.withOpacity(0.2)),
                        ),
                        child: Text(
                          AppStrings.t('diagnosis_number', params: {'id': record.diagnosisId}),
                          style: const TextStyle(
                            color: AppColors.cyanAccentDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF7F1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified_rounded, color: AppColors.green, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              AppStrings.isArabic ? 'محفوظ' : 'ARCHIVED',
                              style: const TextStyle(color: AppColors.green, fontSize: 9, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  _buildInfoRow(
                    icon: Icons.badge_outlined,
                    title: AppStrings.t('patient_id'),
                    value: record.patientId.toString(),
                  ),
                  const SizedBox(height: 9),
                  _buildInfoRow(
                    icon: Icons.calendar_month_outlined,
                    title: AppStrings.t('diagnosis_date'),
                    value: record.date,
                  ),
                  const SizedBox(height: 9),
                  _buildInfoRow(
                    icon: Icons.picture_as_pdf_outlined,
                    title: AppStrings.t('report_file'),
                    value: record.file,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Container(width: 1, height: 112, color: AppColors.border),
            const SizedBox(width: 16),
            _buildActions(record),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // IMAGE PREVIEW
  // =========================================================

  Widget _buildImagePreview(DiagnosticRecord record) {
    return Container(
      width: 172,
      height: 142,
      decoration: BoxDecoration(
        color: const Color(0xFF0D1D2D),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.32)),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.10),
            blurRadius: 13,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              record.image,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.cyanAccent, strokeWidth: 2),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Icon(Icons.image_not_supported_outlined, color: AppColors.textSecondary, size: 39),
                );
              },
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.58),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Text(
                  'X-RAY IMAGE',
                  style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // INFO ROW
  // =========================================================

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 25,
          height: 25,
          decoration: BoxDecoration(
            color: AppColors.panelTint,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.cyanAccentDark, size: 14),
        ),
        const SizedBox(width: 8),
        Text(
          '$title:',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.slateGrey,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // ACTION BUTTONS
  // =========================================================

  Widget _buildActions(DiagnosticRecord record) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 142,
          height: 43,
          child: ElevatedButton.icon(
            onPressed: () => _openPdf(record),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyanAccentDark,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(AppStrings.t('open_report'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
          ),
        ),
        const SizedBox(height: 9),
        SizedBox(
          width: 142,
          height: 43,
          child: OutlinedButton.icon(
            onPressed: () => _deleteRecord(record),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.red,
              side: BorderSide(color: AppColors.red.withOpacity(0.35)),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(AppStrings.t('delete_report'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      height: 310,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slateGrey.withOpacity(0.035),
            blurRadius: 17,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            right: -35,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyanAccent.withOpacity(0.045),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: AppColors.panelTint,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: AppColors.cyanAccent.withOpacity(0.2)),
                  ),
                  child: const Icon(Icons.folder_open_rounded, color: AppColors.cyanAccentDark, size: 39),
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.t('no_reports'),
                  style: const TextStyle(color: AppColors.slateGrey, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 7),
                Text(
                  _searchText.isEmpty
                      ? AppStrings.t('no_reports_yet')
                      : AppStrings.t('no_matching_report'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}