import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:maheksync/app/utils/dark_theme_provider.dart';
import 'package:maheksync/app/modules/pan_save/views/pan_save_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:maheksync/app/models/pan_save_model.dart';
import 'package:maheksync/app/modules/pan_save/controllers/pan_save_controller.dart';
import 'package:maheksync/app/modules/pan_save/views/pan_save_form_view.dart';
import 'package:maheksync/app/modules/pan_save/widgets/pan_applicant_card.dart';
import 'package:maheksync/app/modules/pan_save/widgets/pan_compressor_dialog.dart';
import 'package:maheksync/app/modules/pan_save/widgets/pan_copy_field.dart';
import 'package:maheksync/app/modules/pan_save/services/pan_compression_service.dart';

class _TestController extends PanSaveController {
  _TestController() : super(sessions: const Stream.empty());
  final saved = <PanSaveModel>[];
  @override
  Future<bool> submit(PanSaveModel model, {bool delete = false}) async {
    if (delete) {
      saved.removeWhere((m) => m.id == model.id);
    } else {
      saved.add(model);
    }
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final record = PanSaveModel(
    id: 'sample',
    ownerId: 'owner',
    firstName: 'Test',
    lastName: 'Sample',
    phoneNumber: '0123456789',
    aadhaarLastFourDigits: '0001',
    pinCode: '001234',
    dateOfBirth: '01/01/2000',
    currentDate: Timestamp(123, 0),
  );
  test(
    'serialization, search and editing preserve identity and leading zeros',
    () {
      final updated = PanSaveModel.fromJson(
        record.toJson(),
      ).copyWith(firstName: 'Example');
      expect(updated.currentDate, record.currentDate);
      expect(updated.id, record.id);
      expect(updated.ownerId, record.ownerId);
      expect(updated.fullName, 'Example Sample');
      expect(updated.aadhaarLastFourDigits, '0001');
      expect(updated.phoneNumber, '0123456789');
      expect(updated.pinCode, '001234');
      expect(updated.toJson().length, 27);
      expect(panDate(DateTime(2000, 1, 2)), '02/01/2000');
      final c = PanSaveController();
      c.applicants.value = [
        record,
        updated.copyWith(
          emailId: 'test@example.org',
          phoneNumber: '9999999999',
        ),
      ];
      for (final term in ['EXAMPLE', '@example', '9999']) {
        c.search.value = term;
        expect(c.results.single.firstName, 'Example');
      }
    },
  );
  test('validates optional and required text fields', () {
    for (final entry in record.toJson().entries) {
      if (entry.value is! String) continue;
      expect(
        validatePanField(entry.key, entry.value),
        isNull,
        reason: entry.key,
      );
    }
    for (final item in [
      ('phoneNumber', '123456789'),
      ('phoneNumber', '+911234567890'),
      ('aadhaarLastFourDigits', '123456789012'),
      ('aadhaarLastFourDigits', 'a123'),
      ('emailId', 'no@bad'),
      ('pinCode', '12345'),
      ('firstName', '123'),
      ('fatherFirstName', 'Bad!'),
      ('motherFirstName', 'Bad#'),
      ('dateOfBirth', '29/02/2001'),
      ('dateOfBirth', '31/12/2999'),
      ('passportNumber', 'A--1'),
      ('taxpayerIdentificationNumber', 'a#b'),
    ]) {
      expect(validatePanField(item.$1, item.$2), isNotNull, reason: item.$1);
    }
    expect(validatePanField('flatDoorBuilding', 'A-101, 12/B'), isNull);
    expect(validatePanField('emailId', 'example+tag@test.org'), isNull);
    expect(validatePanField('passportNumber', 'ABC123'), isNull);
    expect(validatePanField('taxpayerIdentificationNumber', '00X1'), isNull);
    expect(cleanPanText('  One   Two  '), 'One Two');
  });
  for (final type in [PanFile.photo, PanFile.signature]) {
    test(
      '${type.label} has verified RGB, DPI, dimensions and byte budget',
      () async {
        final input = img.Image(width: 640, height: 480, numChannels: 4);
        img.fillRect(
          input,
          x1: 0,
          x2: 639,
          y1: 230,
          y2: 245,
          color: img.ColorRgba8(0, 0, 0, 255),
        );
        final bytes = await compressPanImage(img.encodePng(input), type, (
          x: 0.5,
          y: 0.5,
          zoom: 1.0,
        ));
        expect(bytes.length, lessThanOrEqualTo(type.kb * 1024));
        expect(bytes.sublist(13, 18), [1, 0, 200, 0, 200]);
        final result = img.decodeJpg(bytes)!;
        expect(result.width, type.width);
        expect(result.height, type.height);
        expect(result.numChannels, 3);
        expect(result.getPixel(0, 0).r, greaterThan(240));
        expect(
          result.getPixel(type.width ~/ 2, type.height ~/ 2).r,
          lessThan(80),
        );
      },
    );
  }
  testWidgets('home handles loading, errors, empty search and both layouts', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(Get.reset);
    final c = Get.put<PanSaveController>(_TestController());
    for (final width in [360.0, 600.0, 900.0, 1200.0, 1920.0]) {
      tester.view.physicalSize = Size(width, 760);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => DarkThemeProvider(),
          child: const MaterialApp(home: PanSaveView()),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    c.error.value = 'Unavailable';
    c.loading.value = false;
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    c.error.value = '';
    await tester.pump();
    expect(find.textContaining('No applicants'), findsOneWidget);
    c.applicants.value = [
      record,
      record.copyWith(id: 'other', firstName: 'Another'),
    ];
    await tester.pumpAndSettle();
    expect(find.text(record.fullName), findsOneWidget);
    await tester.tap(find.byTooltip('List view'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Another');
    await tester.pump();
    expect(find.text(record.fullName), findsNothing);
    expect(find.text('Another Sample'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete applicant'));
    await tester.pumpAndSettle();
    expect(find.text('Delete applicant?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(c.applicants.length, 2);
  });
  testWidgets('edit prepopulates, guards dirty close and submits once', (
    tester,
  ) async {
    final c = _TestController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () => showDialog<void>(
                context: ctx,
                builder: (_) => PanSaveFormView(controller: c, record: record),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('0001'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), ' Another  Name ');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(c.saved, isEmpty);
    expect(find.text('Save Applicant?'), findsOneWidget);
    await tester.tap(find.text('Save Anyway'));
    await tester.pumpAndSettle();
    expect(c.saved.single.firstName, 'Another Name');
    expect(c.saved.single.currentDate, record.currentDate);
    expect(c.saved.single.id, record.id);
  });
  testWidgets('copy exact digits only and disable empty copy', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    String? value;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        value = call.arguments['text'];
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      const GetMaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              PanCopyField(label: 'Digits', value: '0001'),
              PanCopyField(label: 'Empty', value: ''),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.widget<IconButton>(find.byType(IconButton).last).onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('Copy Digits'));
    await tester.pump();
    expect(value, '0001');
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
  testWidgets('mobile, tablet and desktop in both themes', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = PanSaveController();
    for (final width in [360.0, 768.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 760);
      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        Future<void> show(Widget widget) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(body: widget),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await show(
          PanApplicantCard(
            record: record,
            grid: false,
            onView: () {},
            onEdit: () {},
            onDelete: () {},
          ),
        );
        await show(
          PanSaveFormView(
            record: record,
            controller: controller,
            viewOnly: true,
          ),
        );
        expect(find.byType(PanCopyField), findsNWidgets(25));
        expect(find.text('0001'), findsOneWidget);
        expect(find.text(panDate(DateTime.now())), findsOneWidget);
        await show(const SizedBox());
        await show(PanSaveFormView(record: record, controller: controller));
        expect(find.byType(TextFormField), findsNWidgets(25));
        await show(const PanCompressorDialog());
        expect(find.text('PAN File Compressor'), findsOneWidget);
      }
    }
  });
}
