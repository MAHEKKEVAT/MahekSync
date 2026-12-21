import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_table.dart';
import 'package:maheksync/app/utils/dark_theme_provider.dart';
import 'package:provider/provider.dart';

/// Regression test for the RenderFlex overflow in the table header
/// ("Mobile Number" at 16px inside a fixed-width cell).
void main() {
  testWidgets('YouthTable lays out with no overflow at minimum table width',
      (tester) async {
    final controller = YouthManagementController();
    controller.isLoading.value = false;
    controller.groupByAddress.value = true;
    controller.filteredYouths.value = [
      for (int i = 0; i < 6; i++)
        YouthModel(
          id: 'id-$i',
          ownerId: 'owner-1',
          name: 'Stress Test Yuvan $i',
          mobileNumber: '98765432${(10 + i).toString()}',
          address: i.isEven ? 'VR Complex' : 'મોટી વાવ',
          birthDate: DateTime(2005, 1 + i, 1 + i),
          status: YouthStatus.regular,
          isPinned: i == 0,
          pinnedAt:
              i == 0 ? Timestamp.fromDate(DateTime(2026, 1, 1)) : null,
        ),
    ];

    await tester.pumpWidget(
      ChangeNotifierProvider<DarkThemeProvider>(
        create: (_) => DarkThemeProvider(),
        child: MaterialApp(
          home: Scaffold(
            body: YouthTable(
              controller: controller,
              isDark: false,
              onView: (_) {},
              onEdit: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Any RenderFlex overflow is reported through the exception handler.
    expect(tester.takeException(), isNull);
    expect(find.text('Mobile Number'), findsOneWidget);
    expect(find.text('VR Complex'), findsOneWidget);
  });
}
