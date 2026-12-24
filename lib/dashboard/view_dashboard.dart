import 'package:flutter/material.dart';
import 'package:radiologist_ai/api/crud.dart';
import 'package:radiologist_ai/api/links.dart';
import 'package:radiologist_ai/body_of_main_view/sidebar.dart';
import 'package:radiologist_ai/core/theme/app_colors.dart';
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
    try {
      setState(() {
        isLoading = true;
      });

      var response = await _crud.postRequest(linkAiResultView, {});

      if (response['status'] == 'success') {
        final List data = response['data'];

        setState(() {
          _records.clear();

          for (var item in data) {
            _records.add(
              DiagnosticRecord(
                diagnosisId: int.parse(item['diagnosis_id'].toString()),
                patientId: int.parse(item['patient_id'].toString()),
                date: item['date'].toString(),
                file: item['file'].toString(),
                image: item['img'].toString(),
              ),
            );
          }
        });
      } else {
        setState(() {
          _records.clear();
        });
      }
    } catch (e) {
      debugPrint("getViewRecords error ====> $e");
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> deleteRecord(String diagnosisId) async {
    try {
      //
      var response = await _crud.postRequest(linkAiResultDelete, {
        "diagnosis_id": diagnosisId,
      });
      //

      if (response['status'] == "success") {
        setState(() {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Success')));
        });
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Fail')));
        return;
      }
    } catch (e) {
      print("catch error ====> $e");
    }
  }

  ///////////////////////////////////////////////////////
  ///

  final List<DiagnosticRecord> _records = [];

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

  void _deleteRecord(DiagnosticRecord record) {
    showDialog(
      context: context,
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AppColors.slateGrey,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text(
              'حذف التقرير',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'هل أنت متأكد من أنك تريد حذف تقرير المريض رقم ${record.patientId}؟\n\nلا يمكن التراجع عن هذه العملية.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'إلغاء',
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
                onPressed: () {
                  deleteRecord(record.diagnosisId.toString());
                  Navigator.pop(context);

                  setState(() {
                    _records.remove(record);
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'تم حذف التقرير بنجاح',
                        textAlign: TextAlign.right,
                      ),
                    ),
                  );
                },
                child: const Text('حذف'),
              ),
            ],
          ),
        );
      },
    );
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
      ).showSnackBar(const SnackBar(content: Text('تعذر فتح ملف التقرير')));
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
      backgroundColor: const Color(0xFFF3F7FB),
      body: Row(
        children: [
          const Sidebar(),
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
              const Text(
                'سجلات التشخيص',
                style: TextStyle(
                  color: Color(0xFF17324A),
                  fontSize: 31,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'استعرض التقارير السابقة، وابحث عنها، وافتح ملفاتها أو أزل السجلات غير المطلوبة.',
                style: TextStyle(
                  color: Colors.blueGrey.shade500,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFE9F7F8),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFCBEAED)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.folder_copy_outlined,
                  size: 18, color: Color(0xFF087F91)),
              SizedBox(width: 8),
              Text(
                'مركز التقارير',
                style: TextStyle(
                  color: Color(0xFF087F91),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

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
            border: Border.all(color: const Color(0xFFE2EAF0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF18364D).withOpacity(0.035),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: Color(0xFF263F53),
              fontSize: 14,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF087F91),
                size: 25,
              ),
              suffixIcon: _searchText.isNotEmpty
                  ? IconButton(
                      onPressed: _searchController.clear,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF8EA0AD),
                      ),
                    )
                  : null,
              hintText: 'ابحث بالرقم الوطني أو اسم ملف التقرير...',
              hintStyle: const TextStyle(
                color: Color(0xFF9AABB7),
                fontSize: 13,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 17,
              ),
            ),
          ),
        );

        final createButton = SizedBox(
          height: 58,
          child: ElevatedButton.icon(
            onPressed: _createNewReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF087F91),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 22),
            label: const Text(
              'إنشاء تقرير جديد',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
        );

        if (constraints.maxWidth < 720) {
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

  // LIST HEADER
  // =========================================================

  Widget _buildRecordsHeader() {
    return Row(
      children: [
        const Icon(
          Icons.history_rounded,
          color: Color(0xFF087F91),
          size: 22,
        ),
        const SizedBox(width: 9),
        const Text(
          'التقارير السابقة',
          style: TextStyle(
            color: Color(0xFF17324A),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 11),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFE6F6F7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${_filteredRecords.length}',
            style: const TextStyle(
              color: Color(0xFF087F91),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const Spacer(),
        if (_searchText.isNotEmpty)
          Flexible(
            child: Text(
              'نتائج البحث عن: $_searchText',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF8295A5),
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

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
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 850;
        final veryCompact = constraints.maxWidth < 570;

        final information = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF7F8),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'تقرير رقم  ${record.diagnosisId}',
                style: const TextStyle(
                  color: Color(0xFF087F91),
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(height: 15),
            _buildInfoRow(
              icon: Icons.badge_outlined,
              title: 'الرقم الوطني',
              value: record.patientId.toString(),
            ),
            const SizedBox(height: 11),
            _buildInfoRow(
              icon: Icons.calendar_month_outlined,
              title: 'تاريخ التشخيص',
              value: record.date,
            ),
            const SizedBox(height: 11),
            _buildInfoRow(
              icon: Icons.picture_as_pdf_outlined,
              title: 'ملف التقرير',
              value: record.file,
            ),
          ],
        );

        final actions = _buildActions(record);

        return Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: const Color(0xFFE2EAF0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF18364D).withOpacity(0.045),
                blurRadius: 17,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: veryCompact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _buildImagePreview(record),
                    ),
                    const SizedBox(height: 15),
                    information,
                    const SizedBox(height: 16),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: actions,
                    ),
                  ],
                )
              : compact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildImagePreview(record),
                            const SizedBox(width: 15),
                            Expanded(child: information),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: actions,
                        ),
                      ],
                    )
                  : Row(
                  children: [
                    _buildImagePreview(record),
                    const SizedBox(width: 20),
                    Expanded(child: information),
                    const SizedBox(width: 18),
                    actions,
                  ],
                ),
        );
      },
    );
  }

  // IMAGE PREVIEW
  // =========================================================

  Widget _buildImagePreview(DiagnosticRecord record) {
    return Container(
      width: 150,
      height: 132,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD9E7ED)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Image.network(
          record.image,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF0A9BA8),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                color: Color(0xFF9BACB8),
                size: 35,
              ),
            );
          },
        ),
      ),
    );
  }

  // INFO ROW
  // =========================================================

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF168B99), size: 18),
        const SizedBox(width: 9),
        Text(
          '$title:',
          style: const TextStyle(
            color: Color(0xFF8295A5),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF2D465A),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // ACTION BUTTONS
  // =========================================================

  Widget _buildActions(DiagnosticRecord record) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SizedBox(
          width: 142,
          height: 43,
          child: ElevatedButton.icon(
            onPressed: () => _openPdf(record),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF087F91),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text(
              'فتح التقرير',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ),
        SizedBox(
          width: 142,
          height: 43,
          child: OutlinedButton.icon(
            onPressed: () => _deleteRecord(record),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFCB5151),
              side: const BorderSide(color: Color(0xFFF0CACA)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text(
              'حذف التقرير',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 62),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2EAF0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF18364D).withOpacity(0.035),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF7F8),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.folder_open_rounded,
              color: Color(0xFF087F91),
              size: 38,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'لا توجد تقارير',
            style: TextStyle(
              color: Color(0xFF263F53),
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchText.isEmpty
                ? 'لم يتم إنشاء أي تقرير تشخيصي حتى الآن'
                : 'لم يتم العثور على تقرير مطابق لعملية البحث',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF8799A6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

}
