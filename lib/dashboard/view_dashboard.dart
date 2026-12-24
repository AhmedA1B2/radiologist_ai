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
          padding: const EdgeInsets.fromLTRB(30, 26, 30, 32),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.cyanAccent, AppColors.cyanAccentDark],
                ),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.cyanAccent.withOpacity(0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.folder_copy_rounded, color: Colors.white, size: 25),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t('records_title'),
                    style: const TextStyle(
                      color: AppColors.slateGrey,
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    AppStrings.t('records_subtitle'),
                    style: const TextStyle(color: Color(0xFF718398), fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================
  // SEARCH + CREATE
  // =========================================================

  Widget _buildTopSection() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1B3B55), Color(0xFF10263D)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF17324B).withOpacity(0.11),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: InputDecoration(
                border: InputBorder.none,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.cyanAccent,
                  size: 28,
                ),
                suffixIcon: _searchText.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : null,
                hintText: AppStrings.t('records_search_hint'),
                hintStyle: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 18,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 18),

        SizedBox(
          height: 62,
          child: ElevatedButton.icon(
            onPressed: _createNewReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyanAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 25),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 25),
            label: Text(
              AppStrings.t('new_report'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // LIST HEADER
  // =========================================================

  Widget _buildRecordsHeader() {
    return Row(
      children: [
        Text(
          AppStrings.t('previous_reports'),
          style: TextStyle(
            color: Colors.black,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(width: 12),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.cyanAccent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${_filteredRecords.length}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const Spacer(),

        if (_searchText.isNotEmpty)
          Text(
            AppStrings.t('search_results_for', params: {'query': _searchText}),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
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
      constraints: const BoxConstraints(minHeight: 185),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF193750), Color(0xFF10263D)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.13), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142B43).withOpacity(0.12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // الصورة
            _buildImagePreview(record),

            const SizedBox(width: 20),

            // المعلومات
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cyanAccent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          AppStrings.t('diagnosis_number', params: {'id': record.diagnosisId}),
                          style: const TextStyle(
                            color: AppColors.cyanAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),

                  _buildInfoRow(
                    icon: Icons.badge_outlined,
                    title: AppStrings.t('patient_id'),
                    value: record.patientId.toString(),
                  ),

                  const SizedBox(height: 10),

                  _buildInfoRow(
                    icon: Icons.calendar_today_outlined,
                    title: AppStrings.t('diagnosis_date'),
                    value: record.date,
                  ),

                  const SizedBox(height: 10),

                  _buildInfoRow(
                    icon: Icons.picture_as_pdf_outlined,
                    title: AppStrings.t('report_file'),
                    value: record.file,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 20),

            // Actions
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
      width: 185,
      height: 150,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF223F58), Color(0xFF132B43)],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          record.image,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) {
              return child;
            }

            return const Center(
              child: CircularProgressIndicator(color: AppColors.cyanAccent),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                color: AppColors.textSecondary,
                size: 42,
              ),
            );
          },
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
        Icon(icon, color: AppColors.cyanAccent, size: 20),

        const SizedBox(width: 9),

        Text(
          '$title:',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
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
          width: 155,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () => _openPdf(record),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyanAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 21),
            label: Text(
              AppStrings.t('open_report'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),

        const SizedBox(height: 10),

        SizedBox(
          width: 155,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => _deleteRecord(record),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.red,
              side: BorderSide(color: AppColors.red.withOpacity(0.6)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 21),
            label: Text(
              AppStrings.t('delete_report'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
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
      height: 330,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF193750), Color(0xFF10263D)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cyanAccent.withOpacity(0.14)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142B43).withOpacity(0.12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 75,
            height: 75,
            decoration: BoxDecoration(
              color: AppColors.cyanAccent.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.folder_open_outlined,
              color: AppColors.cyanAccent,
              size: 38,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            AppStrings.t('no_reports'),
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _searchText.isEmpty
                ? AppStrings.t('no_reports_yet')
                : AppStrings.t('no_matching_report'),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
