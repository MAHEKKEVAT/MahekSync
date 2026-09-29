// lib/app/modules/youth_management/controllers/youth_management_controller.dart
import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:maheksync/app/constant/constants.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/constant/show_toast.dart';
import 'package:maheksync/app/firestore_utills/youth_firestore_utils.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class YouthManagementController extends GetxController {
  static const String gujaratiTitle = 'બ્રાહ્મણ મહોલ્લો - યુવાકેન્દ્ર';
  static const String reportSubtitle = 'Youth Management Report';

  static const String allStatus = 'All Status';
  static const List<String> sortFields = [
    'Youth Name',
    'Youth Age',
    'Mobile Number',
    'Status',
    'BirthDate',
  ];

  final isLoading = true.obs;
  final youths = <YouthModel>[].obs;
  final filteredYouths = <YouthModel>[].obs;
  final customStatuses = <YouthCustomStatus>[].obs;

  final searchQuery = ''.obs;
  final statusFilter = allStatus.obs;
  final sortField = 'Youth Name'.obs;
  final sortAscending = true.obs;
  final onlyAge16To30 = false.obs;

  final searchController = TextEditingController();

  StreamSubscription? _youthsSub;
  StreamSubscription? _statusesSub;
  StreamSubscription? _authSub;

  /// Default statuses first, then user-created ones (for dropdowns/filters).
  List<String> get allStatusOptions => [
        ...YouthStatus.values,
        ...customStatuses.map((s) => s.name),
      ];

  String? get _ownerId {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) return uid;
    return MahekConstant.ownerModel?.id;
  }

  @override
  void onInit() {
    super.onInit();
    _listenAuthAndStream();
    searchController.addListener(_onSearchChanged);
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _youthsSub?.cancel();
    _statusesSub?.cancel();
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.onClose();
  }

  void _listenAuthAndStream() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _youthsSub?.cancel();
      _statusesSub?.cancel();
      _startYouthsStream();
      _startStatusesStream();
    });
  }

  void _startStatusesStream() {
    final ownerId = _ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      customStatuses.clear();
      YouthStatus.registerCustomStatuses([]);
      return;
    }
    _statusesSub = YouthFirestoreUtils.getUserCustomStatuses(ownerId).listen(
      (data) {
        customStatuses.value = data;
        YouthStatus.registerCustomStatuses(data);
      },
      onError: (error) {
        debugPrint('YOUTH STATUS FIRESTORE ERROR: $error');
      },
    );
  }

  void _startYouthsStream() {
    final ownerId = _ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      isLoading.value = false;
      youths.clear();
      filteredYouths.clear();
      return;
    }
    isLoading.value = true;
    _youthsSub = YouthFirestoreUtils.getUserYouths(ownerId).listen(
      (data) {
        youths.value = data;
        _applyFilterAndSort();
        isLoading.value = false;
      },
      onError: (error) {
        isLoading.value = false;
        debugPrint('YOUTH FIRESTORE ERROR: $error');
      },
    );
  }

  void _onSearchChanged() {
    searchQuery.value = searchController.text.trim();
    _applyFilterAndSort();
  }

  // ── Stats (always derived from actual youth data) ─────────────────

  int get totalYouth => youths.length;
  int get regularCount =>
      youths.where((y) => YouthStatus.isRegular(y.status)).length;
  int get unRegularCount =>
      youths.where((y) => YouthStatus.isUnRegular(y.status)).length;
  int get newCount => youths.where((y) => YouthStatus.isNew(y.status)).length;
  int get notComeCount =>
      youths.where((y) => YouthStatus.isNotCome(y.status)).length;
  int get notAvailableCount =>
      youths.where((y) => YouthStatus.isNotAvailable(y.status)).length;

  // ── Filter / Sort state setters ───────────────────────────────────

  void setStatusFilter(String value) {
    statusFilter.value = value;
    _applyFilterAndSort();
  }

  void setSortField(String value) {
    if (!sortFields.contains(value)) return;
    sortField.value = value;
    _applyFilterAndSort();
  }

  void setSortAscending(bool value) {
    sortAscending.value = value;
    _applyFilterAndSort();
  }

  void toggleSortDirection() {
    sortAscending.value = !sortAscending.value;
    _applyFilterAndSort();
  }

  /// Called when a table header is tapped — keeps header + dropdowns in sync.
  void sortByHeader(String field) {
    if (sortField.value == field) {
      toggleSortDirection();
    } else {
      sortField.value = field;
      sortAscending.value = true;
      _applyFilterAndSort();
    }
  }

  void setOnlyAge16To30(bool value) {
    onlyAge16To30.value = value;
    _applyFilterAndSort();
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    _applyFilterAndSort();
  }

  // ── Unified filter & sort processor ───────────────────────────────

  void _applyFilterAndSort() {
    List<YouthModel> result = youths.toList();

    final q = searchQuery.value.toLowerCase();
    if (q.isNotEmpty) {
      result = result
          .where((y) =>
              (y.name ?? '').toLowerCase().contains(q) ||
              (y.mobileNumber ?? '').contains(q))
          .toList();
    }

    if (statusFilter.value != allStatus) {
      result = result.where((y) => y.status == statusFilter.value).toList();
    }

    if (onlyAge16To30.value) {
      result = result.where((y) => y.isInAge16To30).toList();
    }

    result.sort((a, b) {
      int cmp;
      switch (sortField.value) {
        case 'Youth Age':
          cmp = a.age.compareTo(b.age);
          break;
        case 'Mobile Number':
          cmp = (a.mobileNumber ?? '')
              .compareTo(b.mobileNumber ?? '');
          break;
        case 'Status':
          cmp =
              a.statusLabel.toLowerCase().compareTo(b.statusLabel.toLowerCase());
          break;
        case 'BirthDate':
          cmp = (a.birthDate ?? DateTime(2000))
              .compareTo(b.birthDate ?? DateTime(2000));
          break;
        case 'Youth Name':
        default:
          cmp = (a.name ?? '')
              .toLowerCase()
              .compareTo((b.name ?? '').toLowerCase());
          break;
      }
      return sortAscending.value ? cmp : -cmp;
    });

    filteredYouths.value = result;
  }

  // ── CRUD ──────────────────────────────────────────────────────────

  Future<bool> addYouth({
    required String name,
    required String mobileNumber,
    required DateTime birthDate,
    required String status,
  }) async {
    final ownerId = _ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      ShowToastDialog.showError('Unable to identify current user');
      return false;
    }
    final youth = YouthModel(
      ownerId: ownerId,
      name: name.trim(),
      mobileNumber: mobileNumber.trim(),
      birthDate: birthDate,
      status: status,
    );
    final ok = await YouthFirestoreUtils.addYouth(youth);
    if (ok) {
      ShowToastDialog.showSuccess('Youth added successfully');
    } else {
      ShowToastDialog.showError('Failed to add youth');
    }
    return ok;
  }

  Future<bool> updateYouth(
    YouthModel youth, {
    required String name,
    required String mobileNumber,
    required DateTime birthDate,
    required String status,
  }) async {
    youth.name = name.trim();
    youth.mobileNumber = mobileNumber.trim();
    youth.birthDate = birthDate;
    youth.status = status;
    final ok = await YouthFirestoreUtils.updateYouth(youth);
    if (ok) {
      ShowToastDialog.showSuccess('Youth updated successfully');
    } else {
      ShowToastDialog.showError('Failed to update youth');
    }
    return ok;
  }

  /// Creates a user-defined status. Returns true on success.
  Future<bool> addCustomStatus(String name, Color color) async {
    final ownerId = _ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      ShowToastDialog.showError('Unable to identify current user');
      return false;
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      ShowToastDialog.showError('Enter status name');
      return false;
    }
    final exists = allStatusOptions.any(
      (s) => s.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      ShowToastDialog.showError('Status already exists');
      return false;
    }
    final status = YouthCustomStatus(
      ownerId: ownerId,
      name: trimmed,
      color: color.toARGB32(),
    );
    final ok = await YouthFirestoreUtils.addCustomStatus(status);
    if (ok) {
      ShowToastDialog.showSuccess('Status added successfully');
    } else {
      ShowToastDialog.showError('Failed to add status');
    }
    return ok;
  }

  Future<void> requestDeleteYouth(YouthModel youth) async {
    final isDark = Get.theme.brightness == Brightness.dark;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor:
            isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
        title: const TextCustom(
          title: 'Delete Youth?',
          fontSize: 18,
          fontFamily: FontFamily.bold,
        ),
        content: TextCustom(
          title: 'Are you sure you want to delete this youth?',
          fontSize: 14,
          fontFamily: FontFamily.regular,
          color: isDark ? AppThemeData.grey4 : AppThemeData.grey7,
        ),
        actions: [
          RoundShapeButton(
            title: 'Cancel',
            buttonColor: Colors.transparent,
            buttonTextColor: AppThemeData.primary50,
            borderColor: AppThemeData.primary50,
            onTap: () => Get.back(result: false),
            borderRadius: 12,
            height: 44,
          ),
          RoundShapeButton(
            title: 'Delete',
            buttonColor: AppThemeData.danger300,
            buttonTextColor: AppThemeData.primaryWhite,
            onTap: () => Get.back(result: true),
            borderRadius: 12,
            height: 44,
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (youth.id == null || youth.id!.isEmpty) return;

    final ok = await YouthFirestoreUtils.deleteYouth(youth.id!);
    if (ok) {
      ShowToastDialog.showSuccess('Youth deleted successfully');
    } else {
      ShowToastDialog.showError('Failed to delete youth');
    }
  }

  // ── PDF Export ────────────────────────────────────────────────────

  static const Map<String, String> pdfColumnLabels = {
    'no': 'No',
    'name': 'Youth Name',
    'age': 'Youth Age',
    'mobile': 'Mobile Number',
    'status': 'Status',
    'birthDate': 'BirthDate',
  };

  Future<void> exportPdf({
    required Map<String, bool> selectedColumns,
    required bool onlyAge16To30,
  }) async {
    if (!selectedColumns.values.any((v) => v)) {
      ShowToastDialog.showError('Select at least one column to export');
      return;
    }
    try {
      final source = filteredYouths.toList();
      final rows =
          onlyAge16To30 ? source.where((y) => y.isInAge16To30).toList() : source;

      final pdfBytes =
          await _buildYouthPdfBytes(rows, selectedColumns: selectedColumns);

      if (kIsWeb) {
        await Printing.sharePdf(
          bytes: pdfBytes,
          filename: 'youth_management_report.pdf',
        );
      } else {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/youth_management_report.pdf');
        await file.writeAsBytes(pdfBytes);
        await Share.shareXFiles(
          [XFile(file.path)],
          text: reportSubtitle,
        );
      }
      ShowToastDialog.showSuccess('PDF exported successfully');
    } catch (e) {
      debugPrint('Youth PDF export error: $e');
      ShowToastDialog.showError('Failed to export PDF');
    }
  }

  Future<Uint8List> _buildYouthPdfBytes(
    List<YouthModel> rows, {
    required Map<String, bool> selectedColumns,
  }) async {
    final regular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'));
    final bold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
    final medium =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSans-Medium.ttf'));
    final gujaratiBold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSansGujarati-Bold.ttf'));

    // PDF background is always white — keep text dark in both app themes.
    final darkText = PdfColor.fromInt(AppThemeData.grey10.toARGB32());
    final greyText = PdfColor.fromInt(AppThemeData.grey6.toARGB32());
    final border = PdfColor.fromInt(AppThemeData.grey3.toARGB32());
    final primary = PdfColor.fromInt(AppThemeData.primary50.toARGB32());
    final headerText = PdfColor.fromInt(AppThemeData.primaryWhite.toARGB32());

    final activeCols = pdfColumnLabels.entries
        .where((e) => selectedColumns[e.key] == true)
        .toList();

    final pageFormat = PdfPageFormat.a4.landscape;
    const marginH = 28.0;
    final usableWidth = pageFormat.availableWidth - marginH * 2;

    double fixed = 0;
    for (final col in activeCols) {
      if (col.key != 'name') fixed += _colWidth(col.key);
    }
    final nameWidth = activeCols.any((c) => c.key == 'name')
        ? (usableWidth - fixed).clamp(160.0, double.infinity).toDouble()
        : 0.0;

    final generatedOn = DateFormat('dd/MM/yyyy').format(DateTime.now());

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin:
            pw.EdgeInsets.symmetric(horizontal: marginH, vertical: 24),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                reportSubtitle,
                style: pw.TextStyle(font: regular, fontSize: 9, color: greyText),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(font: medium, fontSize: 9, color: greyText),
              ),
            ],
          ),
        ),
        build: (context) => [
          _buildPdfHeader(
            gujaratiBold: gujaratiBold,
            bold: bold,
            medium: medium,
            regular: regular,
            darkText: darkText,
            greyText: greyText,
            generatedOn: generatedOn,
            totalRecords: rows.length,
          ),
          pw.SizedBox(height: 14),
          _buildPdfTable(
            rows: rows,
            activeCols: activeCols,
            nameWidth: nameWidth,
            primary: primary,
            headerText: headerText,
            darkText: darkText,
            greyText: greyText,
            border: border,
            regular: regular,
            bold: bold,
            medium: medium,
          ),
        ],
      ),
    );

    return pdf.save();
  }

  double _colWidth(String key) {
    switch (key) {
      case 'no':
        return 56;
      case 'age':
        return 110;
      case 'mobile':
        return 130;
      case 'status':
        return 150;
      case 'birthDate':
        return 130;
      default:
        return 100;
    }
  }

  pw.Widget _buildPdfHeader({
    required pw.Font gujaratiBold,
    required pw.Font bold,
    required pw.Font medium,
    required pw.Font regular,
    required PdfColor darkText,
    required PdfColor greyText,
    required String generatedOn,
    required int totalRecords,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          gujaratiTitle,
          style: pw.TextStyle(font: gujaratiBold, fontSize: 20, color: darkText),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          reportSubtitle,
          style: pw.TextStyle(font: bold, fontSize: 13, color: darkText),
        ),
        pw.SizedBox(height: 6),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated: $generatedOn',
              style: pw.TextStyle(font: regular, fontSize: 10, color: greyText),
            ),
            pw.Text(
              'Total Records: $totalRecords',
              style: pw.TextStyle(font: medium, fontSize: 10, color: greyText),
            ),
          ],
        ),
        pw.Divider(
          height: 14,
          color: PdfColor(greyText.red, greyText.green, greyText.blue, 0.5),
        ),
      ],
    );
  }

  pw.Widget _buildPdfTable({
    required List<YouthModel> rows,
    required List<MapEntry<String, String>> activeCols,
    required double nameWidth,
    required PdfColor primary,
    required PdfColor headerText,
    required PdfColor darkText,
    required PdfColor greyText,
    required PdfColor border,
    required pw.Font regular,
    required pw.Font bold,
    required pw.Font medium,
  }) {
    double widthOf(String key) => key == 'name' ? nameWidth : _colWidth(key);

    bool isLastKey(String key) => key == activeCols.last.key;

    /// Right-hand vertical grid line (every column except the last).
    pw.Widget withDivider(String key, pw.Widget child) {
      if (isLastKey(key)) return child;
      return pw.DecoratedBox(
        decoration: pw.BoxDecoration(
          border: pw.Border(
            right: pw.BorderSide(color: border, width: 0.5),
          ),
        ),
        child: child,
      );
    }

    pw.Widget headerCell(String key) {
      final width = widthOf(key);
      return withDivider(
        key,
        pw.Container(
          width: width,
          alignment: (key == 'name')
              ? pw.Alignment.centerLeft
              : pw.Alignment.center,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: pw.Text(
            pdfColumnLabels[key] ?? key,
            style: pw.TextStyle(font: bold, fontSize: 10, color: headerText),
          ),
        ),
      );
    }

    pw.Widget dataCell(String key, YouthModel youth) {
      final width = widthOf(key);

      if (key == 'status') {
        final statusColor =
            PdfColor.fromInt(YouthStatus.colorOf(youth.status).toARGB32());
        return withDivider(
          key,
          pw.Container(
            width: width,
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: pw.BoxDecoration(
                color: PdfColor(
                    statusColor.red, statusColor.green, statusColor.blue, 0.14),
                borderRadius: pw.BorderRadius.circular(20),
              ),
              child: pw.Text(
                youth.statusLabel,
                style:
                    pw.TextStyle(font: medium, fontSize: 9, color: statusColor),
              ),
            ),
          ),
        );
      }

      if (key == 'no') {
        return withDivider(
          key,
          pw.Container(
            width: width,
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: pw.Text(
              '',
              style: pw.TextStyle(font: regular, fontSize: 10, color: darkText),
            ),
          ),
        );
      }

      String text;
      pw.Font font;
      pw.Alignment alignment;
      switch (key) {
        case 'name':
          text = youth.name ?? '';
          font = medium;
          alignment = pw.Alignment.centerLeft;
          break;
        case 'age':
          text = youth.formattedAge;
          font = regular;
          alignment = pw.Alignment.center;
          break;
        case 'mobile':
          text = youth.formattedMobileNumber;
          font = regular;
          alignment = pw.Alignment.center;
          break;
        case 'birthDate':
          text = youth.formattedBirthDate;
          font = regular;
          alignment = pw.Alignment.center;
          break;
        default:
          text = '';
          font = regular;
          alignment = pw.Alignment.center;
      }

      return withDivider(
        key,
        pw.Container(
          width: width,
          alignment: alignment,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: pw.Text(
            text,
            style: pw.TextStyle(font: font, fontSize: 10, color: darkText),
          ),
        ),
      );
    }

    final children = <pw.Widget>[
      pw.Container(
        decoration: pw.BoxDecoration(
          color: primary,
          borderRadius: const pw.BorderRadius.only(
            topLeft: pw.Radius.circular(8),
            topRight: pw.Radius.circular(8),
          ),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [for (final col in activeCols) headerCell(col.key)],
        ),
      ),
      pw.Container(
        height: 0.6,
        width: double.infinity,
        color: border,
      ),
    ];

    for (int i = 0; i < rows.length; i++) {
      final youth = rows[i];
      children.add(
        pw.Container(
          decoration: pw.BoxDecoration(
            color: _ageBandPdfColor(youth.ageBand),
            border:
                pw.Border(bottom: pw.BorderSide(color: border, width: 0.4)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              for (final col in activeCols)
                if (col.key == 'no')
                  withDivider(
                    'no',
                    pw.Container(
                      width: widthOf('no'),
                      alignment: pw.Alignment.center,
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      child: pw.Text(
                        '${i + 1}',
                        style: pw.TextStyle(
                            font: regular, fontSize: 10, color: greyText),
                      ),
                    ),
                  )
                else
                  dataCell(col.key, youth),
            ],
          ),
        ),
      );
    }

    if (rows.isEmpty) {
      children.add(
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(24),
          child: pw.Text(
            'No records to export',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(font: regular, fontSize: 11, color: greyText),
          ),
        ),
      );
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: border, width: 0.6),
        borderRadius: const pw.BorderRadius.only(
          topLeft: pw.Radius.circular(8),
          topRight: pw.Radius.circular(8),
        ),
      ),
      child: pw.Column(children: children),
    );
  }

  PdfColor _ageBandPdfColor(YouthAgeBand band) {
    switch (band) {
      case YouthAgeBand.below16:
        return const PdfColor.fromInt(0xFFF3F4F6);
      case YouthAgeBand.between16And30:
        return const PdfColor.fromInt(0xFFECFDF3);
      case YouthAgeBand.above30:
        return const PdfColor.fromInt(0xFFFDF0F0);
    }
  }
}
