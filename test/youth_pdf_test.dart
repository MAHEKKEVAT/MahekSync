import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';

/// Generates sample Yuvan PDFs into `build/pdf_preview/` so the output can
/// be opened and visually verified (grouping, numbering, fonts, pagination).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const allColumns = {
    'no': true,
    'name': true,
    'age': true,
    'mobile': true,
    'status': true,
    'birthDate': true,
    'address': true,
  };

  const smallColumns = {
    'no': true,
    'name': true,
    'mobile': true,
    'status': true,
    'age': false,
    'birthDate': false,
    'address': false,
  };

  YouthModel yuvan({
    required int index,
    required String name,
    required String address,
    required int ageYears,
    bool pinned = false,
    String status = YouthStatus.regular,
  }) {
    final now = DateTime.now();
    final birthDate = DateTime(now.year - ageYears, 1 + (index % 12), 1 + (index % 27));
    return YouthModel(
      id: 'yuvan-$index',
      ownerId: 'owner-1',
      name: name,
      mobileNumber: '98765432${(10 + index).toString().padLeft(2, '0')}',
      address: address,
      birthDate: birthDate,
      status: status,
      isPinned: pinned,
      pinnedAt: pinned ? Timestamp.fromDate(DateTime(2026, 1, 1)) : null,
    );
  }

  final gujaratiNames = [
    'મહેક જ કેવट',
    'યુવરાજ ઠાકોર',
    'રાહુલ શાહ',
    'ધવલ પટેલ',
    'જયેશ દવે',
  ];
  final gujaratiAddresses = ['મોટી વાવ', 'નાના માળિયા'];
  final englishAddresses = ['VR Complex', 'Shivam Residence', 'Lake View Road'];

  final sampleRows = <YouthModel>[
    for (int i = 0; i < 45; i++)
      yuvan(
        index: i,
        name: i % 5 == 0
            ? gujaratiNames[(i ~/ 5) % gujaratiNames.length]
            : 'Yuvan Person $i',
        address: i % 7 == 0
            ? '' // groups under 'Not Available'
            : gujaratiAddresses[i % gujaratiAddresses.length],
        ageYears: 16 + (i % 15),
        pinned: i % 11 == 0,
        status: i % 4 == 0
            ? YouthStatus.unRegular
            : i % 4 == 1
                ? YouthStatus.fresh
                : YouthStatus.regular,
      ),
    ...List.generate(
      6,
      (k) => yuvan(
        index: 100 + k,
        name: 'English Yuvan $k',
        address: englishAddresses[k % englishAddresses.length],
        ageYears: 18 + k,
        status: k.isEven ? YouthStatus.notCome : YouthStatus.notAvailable,
      ),
    ),
  ];

  Future<List<int>> build(
    YouthManagementController controller,
    List<YouthModel> rows, {
    required Map<String, bool> columns,
    required bool grouped,
  }) async {
    controller.groupByAddress.value = grouped;
    final bytes =
        await controller.buildYuvanPdfBytes(rows, selectedColumns: columns);
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    return bytes;
  }

  void save(String filename, List<int> bytes) {
    final dir = Directory('build/pdf_preview');
    dir.createSync(recursive: true);
    File('${dir.path}${Platform.pathSeparator}$filename')
        .writeAsBytesSync(bytes, flush: true);
  }

  int countPages(List<int> bytes) {
    final text = String.fromCharCodes(bytes);
    const pagePrefix = '/Type/Page'; // also matches '/Type/Pages'
    const pagesPrefix = '/Type/Pages';
    var total = 0;
    var index = text.indexOf(pagePrefix);
    while (index != -1) {
      total++;
      index = text.indexOf(pagePrefix, index + 1);
    }
    var pagesObjects = 0;
    index = text.indexOf(pagesPrefix);
    while (index != -1) {
      pagesObjects++;
      index = text.indexOf(pagesPrefix, index + 1);
    }
    return total - pagesObjects;
  }

  test('grouped PDF with Gujarati names/addresses spans multiple pages',
      () async {
    final controller = YouthManagementController();
    final bytes = await build(
      controller,
      sampleRows,
      columns: allColumns,
      grouped: true,
    );
    save('01_grouped_gujarati_multipage.pdf', bytes);
    final pages = countPages(bytes);
    expect(pages, greaterThanOrEqualTo(2));
  });

  test('ungrouped flat PDF with subset of columns', () async {
    final controller = YouthManagementController();
    final bytes = await build(
      controller,
      sampleRows.take(10).toList(),
      columns: smallColumns,
      grouped: false,
    );
    save('02_flat_subset_columns.pdf', bytes);
    expect(countPages(bytes), greaterThanOrEqualTo(1));
  });

  test('all columns selected on a small grouped list', () async {
    final controller = YouthManagementController();
    final bytes = await build(
      controller,
      sampleRows.take(5).toList(),
      columns: allColumns,
      grouped: true,
    );
    save('03_grouped_all_columns_small.pdf', bytes);
    expect(countPages(bytes), greaterThanOrEqualTo(1));
  });

  test('filtered subset PDF (matches on-screen filtered export)', () async {
    final controller = YouthManagementController();
    final filtered = sampleRows
        .where((y) => y.status == YouthStatus.unRegular)
        .take(4)
        .toList();
    expect(filtered, isNotEmpty);
    final bytes = await build(
      controller,
      filtered,
      columns: allColumns,
      grouped: true,
    );
    save('04_filtered_subset.pdf', bytes);
    expect(countPages(bytes), greaterThanOrEqualTo(1));
  });

  test('empty rows produce a valid "no records" PDF', () async {
    final controller = YouthManagementController();
    final bytes = await build(
      controller,
      [],
      columns: allColumns,
      grouped: true,
    );
    save('05_empty.pdf', bytes);
  });
}
