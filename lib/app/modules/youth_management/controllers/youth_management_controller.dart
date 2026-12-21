// lib/app/modules/youth_management/controllers/youth_management_controller.dart
import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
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
  static const String reportSubtitle = 'Yuvan Management Report';

  static const String allStatus = 'All Status';
  static const List<String> sortFields = [
    'Yuvan Name',
    'Yuvan Age',
    'Mobile Number',
    'Status',
    'BirthDate',
    'Address',
  ];

  final isLoading = true.obs;
  final youths = <YouthModel>[].obs;
  final filteredYouths = <YouthModel>[].obs;
  final customStatuses = <YouthCustomStatus>[].obs;
  final addresses = <AddressModel>[].obs;

  final searchQuery = ''.obs;

  /// Multi-select status filter; an empty list means no filter (All).
  final statusFilter = <String>[].obs;
  final sortField = 'Yuvan Name'.obs;
  final sortAscending = true.obs;
  final onlyAge16To30 = false.obs;
  final groupByAddress = false.obs;

  final searchController = TextEditingController();

  StreamSubscription? _youthsSub;
  StreamSubscription? _statusesSub;
  StreamSubscription? _addressesSub;
  StreamSubscription? _authSub;

  /// Default statuses first, then user-created ones (for dropdowns/filters).
  List<String> get allStatusOptions => [
        ...YouthStatus.values,
        ...customStatuses.map((s) => s.name),
      ];

  /// Managed addresses plus every address still in use by a yuvan, so
  /// existing documents always stay selectable in the Add/Edit dropdown.
  List<String> get allAddressOptions {
    final names = <String>{};
    for (final address in addresses) {
      final trimmed = address.name.trim();
      if (trimmed.isNotEmpty) names.add(trimmed);
    }
    for (final youth in youths) {
      final trimmed = (youth.address ?? '').trim();
      if (trimmed.isNotEmpty) names.add(trimmed);
    }
    final list = names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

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
    _addressesSub?.cancel();
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.onClose();
  }

  void _listenAuthAndStream() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _youthsSub?.cancel();
      _statusesSub?.cancel();
      _addressesSub?.cancel();
      _startYouthsStream();
      _startStatusesStream();
      _startAddressesStream();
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

  void _startAddressesStream() {
    final ownerId = _ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      addresses.clear();
      return;
    }
    _addressesSub = YouthFirestoreUtils.getUserAddresses(ownerId).listen(
      (data) => addresses.value = data,
      onError: (error) {
        debugPrint('YOUTH ADDRESS FIRESTORE ERROR: $error');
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

  /// True when search/status/age filters narrow the list.
  /// Group-by-address is presentation only and does NOT count.
  bool get hasActiveFilters =>
      searchQuery.value.isNotEmpty ||
      statusFilter.isNotEmpty ||
      onlyAge16To30.value;

  // ── Birthdays (always computed from today, never stored) ───────────

  /// Yuvans whose birthday falls today.
  List<YouthModel> get todayBirthdays {
    final now = DateTime.now();
    return youths
        .where((y) =>
            y.birthDate != null &&
            y.birthDate!.month == now.month &&
            y.birthDate!.day == now.day)
        .toList();
  }

  /// Every birthday in the current month, nearest date first (ascending
  /// day of month), matching the Upcoming Birthdays dialog order.
  List<YouthModel> get monthBirthdays {
    final now = DateTime.now();
    final list = youths
        .where((y) => y.birthDate != null && y.birthDate!.month == now.month)
        .toList();
    list.sort((a, b) => a.birthDate!.day.compareTo(b.birthDate!.day));
    return list;
  }

  // ── Filter / Sort state setters ───────────────────────────────────

  void toggleStatusFilter(String value) {
    if (statusFilter.contains(value)) {
      statusFilter.remove(value);
    } else {
      statusFilter.add(value);
    }
    _applyFilterAndSort();
  }

  void clearStatusFilter() {
    if (statusFilter.isEmpty) return;
    statusFilter.clear();
    _applyFilterAndSort();
  }

  /// Trigger label: 'All Statuses' / single status name / 'N Statuses'.
  String get statusFilterLabel {
    if (statusFilter.isEmpty) return allStatus;
    if (statusFilter.length == 1) return statusFilter.first;
    return '${statusFilter.length} Statuses';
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

  void setGroupByAddress(bool value) {
    groupByAddress.value = value;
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
              (y.mobileNumber ?? '').contains(q) ||
              (y.address ?? '').toLowerCase().contains(q))
          .toList();
    }

    if (statusFilter.isNotEmpty) {
      result =
          result.where((y) => statusFilter.contains(y.status)).toList();
    }

    if (onlyAge16To30.value) {
      result = result.where((y) => y.isInAge16To30).toList();
    }

    result.sort((a, b) {
      int cmp;
      switch (sortField.value) {
        case 'Yuvan Age':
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
        case 'Address':
          cmp = a.addressLabel
              .toLowerCase()
              .compareTo(b.addressLabel.toLowerCase());
          break;
        case 'Yuvan Name':
        default:
          cmp = (a.name ?? '')
              .toLowerCase()
              .compareTo((b.name ?? '').toLowerCase());
          break;
      }
      return sortAscending.value ? cmp : -cmp;
    });

    // Pinned always float above unpinned, ordered by pin recency (newest
    // first). Selected sort applies within each partition.
    final pinned = result.where((y) => y.isPinned).toList()
      ..sort((a, b) {
        final at = a.pinnedAt?.millisecondsSinceEpoch ?? 0;
        final bt = b.pinnedAt?.millisecondsSinceEpoch ?? 0;
        return bt.compareTo(at);
      });
    final unpinned = result.where((y) => !y.isPinned).toList();

    filteredYouths.value = [...pinned, ...unpinned];
  }

  // ── Grouping (presentation only — list order is unchanged) ────────

  /// Buckets [source] by address, alphabetical (case-insensitive), keeping
  /// the incoming order inside each group so pins stay first.
  List<MapEntry<String, List<YouthModel>>> groupYouthsByAddress(
    List<YouthModel> source,
  ) {
    final buckets = <String, List<YouthModel>>{};
    for (final y in source) {
      buckets.putIfAbsent(y.addressLabel, () => []).add(y);
    }
    final keys = buckets.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return [
      for (final key in keys) MapEntry(key, buckets[key]!),
    ];
  }

  // ── CRUD ──────────────────────────────────────────────────────────

  Future<bool> addYouth({
    required String name,
    required String mobileNumber,
    required String address,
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
      address: address.trim(),
      birthDate: birthDate,
      status: status,
    );
    final ok = await YouthFirestoreUtils.addYouth(youth);
    if (ok) {
      ShowToastDialog.showSuccess('Yuvan added successfully');
    } else {
      ShowToastDialog.showError('Failed to add yuvan');
    }
    return ok;
  }

  Future<bool> updateYouth(
    YouthModel youth, {
    required String name,
    required String mobileNumber,
    required String address,
    required DateTime birthDate,
    required String status,
  }) async {
    youth.name = name.trim();
    youth.mobileNumber = mobileNumber.trim();
    youth.address = address.trim();
    youth.birthDate = birthDate;
    youth.status = status;
    final ok = await YouthFirestoreUtils.updateYouth(youth);
    if (ok) {
      ShowToastDialog.showSuccess('Yuvan updated successfully');
    } else {
      ShowToastDialog.showError('Failed to update yuvan');
    }
    return ok;
  }

  /// Toggles pin on/off and persists the pin timestamp for recency ordering.
  Future<void> togglePin(YouthModel youth) async {
    if (youth.id == null || youth.id!.isEmpty) return;
    final originalPinned = youth.isPinned;
    final originalPinnedAt = youth.pinnedAt;
    final pinned = !originalPinned;
    final pinnedAt = pinned ? Timestamp.now() : null;

    // Optimistic local update so the row reorders instantly.
    youth
      ..isPinned = pinned
      ..pinnedAt = pinnedAt;

    final ok = await YouthFirestoreUtils.setPinned(
      youth.id!,
      isPinned: pinned,
      pinnedAt: pinnedAt,
    );
    if (!ok) {
      // Roll back on failure.
      youth
        ..isPinned = originalPinned
        ..pinnedAt = originalPinnedAt;
    }
    _applyFilterAndSort();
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

  /// Creates a managed address entry. Returns true on success.
  Future<bool> addAddress(String name) async {
    final ownerId = _ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      ShowToastDialog.showError('Unable to identify current user');
      return false;
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      ShowToastDialog.showError('Enter address name');
      return false;
    }
    final exists = allAddressOptions.any(
      (a) => a.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      ShowToastDialog.showError('Address already exists');
      return false;
    }
    final ok = await YouthFirestoreUtils.addAddress(
      AddressModel(ownerId: ownerId, name: trimmed),
    );
    if (ok) {
      ShowToastDialog.showSuccess('Address added successfully');
    } else {
      ShowToastDialog.showError('Failed to add address');
    }
    return ok;
  }

  /// Deletes a managed address. Blocked while any yuvan still uses it.
  Future<bool> deleteAddress(AddressModel address) async {
    final name = address.name.trim();
    final inUse = youths.any(
      (y) => (y.address ?? '').trim().toLowerCase() == name.toLowerCase(),
    );
    if (inUse) {
      ShowToastDialog.showError(
        'This address is currently assigned to one or more Yuvans. '
        'You cannot delete it until those Yuvans are assigned to another address.',
      );
      return false;
    }
    if (address.id == null || address.id!.isEmpty) return false;
    final ok = await YouthFirestoreUtils.deleteAddress(address.id!);
    if (ok) {
      ShowToastDialog.showSuccess('Address deleted successfully');
    } else {
      ShowToastDialog.showError('Failed to delete address');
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
          title: 'Delete Yuvan?',
          fontSize: 18,
          fontFamily: FontFamily.bold,
        ),
        content: TextCustom(
          title: 'Are you sure you want to delete this yuvan?',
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
      ShowToastDialog.showSuccess('Yuvan deleted successfully');
    } else {
      ShowToastDialog.showError('Failed to delete yuvan');
    }
  }

  // ── PDF Export ────────────────────────────────────────────────────

  static const Map<String, String> pdfColumnLabels = {
    'no': 'No',
    'name': 'Yuvan Name',
    'age': 'Yuvan Age',
    'mobile': 'Mobile Number',
    'status': 'Status',
    'birthDate': 'BirthDate',
    'address': 'Address',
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
          await buildYuvanPdfBytes(rows, selectedColumns: selectedColumns);

      if (kIsWeb) {
        await Printing.sharePdf(
          bytes: pdfBytes,
          filename: 'yuvan_management_report.pdf',
        );
      } else {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/yuvan_management_report.pdf');
        await file.writeAsBytes(pdfBytes);
        await Share.shareXFiles(
          [XFile(file.path)],
          text: reportSubtitle,
        );
      }
      ShowToastDialog.showSuccess('PDF exported successfully');
    } catch (e) {
      debugPrint('Yuvan PDF export error: $e');
      ShowToastDialog.showError('Failed to export PDF');
    }
  }

  @visibleForTesting
  Future<Uint8List> buildYuvanPdfBytes(
    List<YouthModel> rows, {
    required Map<String, bool> selectedColumns,
  }) async {
    final regular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'));
    final bold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
    final medium =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSans-Medium.ttf'));
    // Noto Sans Gujarati covers both Gujarati and Latin — used for any cell
    // that may contain Gujarati text (names, addresses, group headers).
    final gujaratiRegular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/noto/NotoSansGujarati-Regular.ttf'));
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

    // 'name' and 'address' share whatever width the fixed columns leave
    // over, so selecting every column can never overflow the page.
    const flexKeys = {'name', 'address'};
    const flexWeight = {'name': 1.2, 'address': 1.0};
    final presentFlex = activeCols.where((c) => flexKeys.contains(c.key));

    double fixed = 0;
    for (final col in activeCols) {
      if (!flexKeys.contains(col.key)) fixed += _colWidth(col.key);
    }
    final hasFlex = presentFlex.isNotEmpty;
    // Fixed columns keep at most 75% of the page when a flexible column
    // is present (full page when none is).
    final cap = hasFlex ? usableWidth * 0.75 : usableWidth;
    final fixedScale = (fixed > cap && fixed > 0) ? cap / fixed : 1.0;
    final scaledFixed = fixed * fixedScale;

    final widths = <String, double>{};
    for (final col in activeCols) {
      if (!flexKeys.contains(col.key)) {
        widths[col.key] = _colWidth(col.key) * fixedScale;
      }
    }
    final weightSum = presentFlex.fold<double>(
        0.0, (sum, c) => sum + flexWeight[c.key]!);
    final flexTotal = usableWidth - scaledFixed;
    for (final col in presentFlex) {
      widths[col.key] = flexTotal * flexWeight[col.key]! / weightSum;
    }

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
            widths: widths,
            isGrouped: groupByAddress.value,
            primary: primary,
            headerText: headerText,
            darkText: darkText,
            greyText: greyText,
            border: border,
            regular: regular,
            bold: bold,
            medium: medium,
            gujaratiRegular: gujaratiRegular,
            gujaratiBold: gujaratiBold,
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
        return 130;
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
    required Map<String, double> widths,
    required bool isGrouped,
    required PdfColor primary,
    required PdfColor headerText,
    required PdfColor darkText,
    required PdfColor greyText,
    required PdfColor border,
    required pw.Font regular,
    required pw.Font bold,
    required pw.Font medium,
    required pw.Font gujaratiRegular,
    required pw.Font gujaratiBold,
  }) {
    double widthOf(String key) => widths[key] ?? _colWidth(key);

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
      final leftAligned = key == 'name' || key == 'address';
      return withDivider(
        key,
        pw.Container(
          width: width,
          alignment:
              leftAligned ? pw.Alignment.centerLeft : pw.Alignment.center,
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
      final pinned = youth.isPinned;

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
                style: pw.TextStyle(
                    font: pinned ? bold : medium, fontSize: 9, color: statusColor),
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
          // Gujarati TTF covers Latin too — safe for mixed-script names.
          font = pinned ? gujaratiBold : gujaratiRegular;
          alignment = pw.Alignment.centerLeft;
          break;
        case 'address':
          text = youth.addressLabel;
          font = pinned ? gujaratiBold : gujaratiRegular;
          alignment = pw.Alignment.centerLeft;
          break;
        case 'age':
          text = youth.formattedAge;
          font = pinned ? bold : regular;
          alignment = pw.Alignment.center;
          break;
        case 'mobile':
          text = youth.formattedMobileNumber;
          font = pinned ? bold : regular;
          alignment = pw.Alignment.center;
          break;
        case 'birthDate':
          text = youth.formattedBirthDate;
          font = pinned ? bold : regular;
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

    pw.Widget dataRow(YouthModel youth, int number) {
      return pw.Container(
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
                      '$number',
                      style: pw.TextStyle(
                          font: youth.isPinned ? bold : regular,
                          fontSize: 10,
                          color: greyText),
                    ),
                  ),
                )
              else
                dataCell(col.key, youth),
          ],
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

    if (isGrouped && rows.isNotEmpty) {
      // Section header per address, continuous numbering across groups.
      int counter = 0;
      final pdfGroups = groupYouthsByAddress(rows);
      for (int g = 0; g < pdfGroups.length; g++) {
        final group = pdfGroups[g];
        children.add(
          pw.Container(
            width: double.infinity,
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: pw.BoxDecoration(
              color: PdfColor(
                  primary.red, primary.green, primary.blue, 0.12),
              border:
                  pw.Border(bottom: pw.BorderSide(color: border, width: 0.5)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    group.key,
                    maxLines: 1,
                    overflow: pw.TextOverflow.clip,
                    style: pw.TextStyle(
                        font: gujaratiBold, fontSize: 11, color: darkText),
                  ),
                ),
                pw.Text(
                  '${group.value.length} yuvan',
                  style:
                      pw.TextStyle(font: medium, fontSize: 9, color: greyText),
                ),
              ],
            ),
          ),
        );
        for (final youth in group.value) {
          children.add(dataRow(youth, ++counter));
        }
        // Visible gap between address groups (not after the last one).
        if (g < pdfGroups.length - 1) {
          children.add(pw.SizedBox(height: 10));
        }
      }
    } else {
      for (int i = 0; i < rows.length; i++) {
        children.add(dataRow(rows[i], i + 1));
      }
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
