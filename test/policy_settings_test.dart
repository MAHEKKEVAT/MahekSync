import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/firestore_utills/policy_settings_firestore_utils.dart';
import 'package:maheksync/app/modules/policy_settings/controllers/policy_settings_controller.dart';
import 'package:maheksync/app/modules/policy_settings/utils/policy_text_utils.dart';
import 'package:maheksync/app/modules/policy_settings/views/policy_settings_view.dart';
import 'package:maheksync/app/modules/policy_settings/widgets/policy_preview_dialog.dart';

PolicySnapshot _sampleSnapshot({
  bool isTemplate = false,
  bool includeUpdatedAt = true,
}) {
  return PolicySnapshot(
    termsAndConditions:
        'Terms & Conditions\n\nLast updated: 23/12/2026\n\nWelcome.\n\n1. Acceptance of Terms\nBy using MahekSync you accept these terms.',
    privacyPolicy:
        'Privacy Policy\n\nLast updated: 23/12/2026\n\nWe respect your privacy.\n\n1. Information We Collect\n- Account email\n- Devices you add\n\n2. How We Use Information\nWe use it to sync your data.',
    aboutApp: 'About MahekSync\n\nA personal data manager.',
    updatedAt: includeUpdatedAt ? DateTime(2026, 12, 23, 10, 32) : null,
    isDefaultTemplate: isTemplate,
  );
}

Future<void> _settleLoad(PolicySettingsController controller) async {
  for (var i = 0; i < 50 && controller.isLoading.value; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<PolicySettingsController> _pumpEditor(
  WidgetTester tester, {
  PolicyLoader? loader,
  PolicySaver? saver,
  PolicySnapshot? snapshot,
  Size size = const Size(1440, 2000),
  ThemeMode themeMode = ThemeMode.light,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final controller = PolicySettingsController(
    loader: loader ?? () async => snapshot ?? _sampleSnapshot(),
    saver:
        saver ??
        ({
          required String termsAndConditions,
          required String privacyPolicy,
          required String aboutApp,
        }) async => true,
  );
  Get.put<PolicySettingsController>(controller);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.light),
      darkTheme: ThemeData(brightness: Brightness.dark),
      themeMode: themeMode,
      home: const PolicySettingsView(),
    ),
  );
  for (var i = 0; i < 20 && controller.isLoading.value; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
  return controller;
}

Future<void> _disposeEditor(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  Get.delete<PolicySettingsController>(force: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Get.testMode = true;

  group('policy text helpers', () {
    test('counts words, characters and reading minutes', () {
      expect(countWords(''), 0);
      expect(countWords('   '), 0);
      expect(countWords('one'), 1);
      expect(countWords(' one  two\nthree '), 3);
      expect(countCharacters('  hello  '), 5);
      expect(readingMinutes(0), 0);
      expect(readingMinutes(1), 1);
      expect(readingMinutes(200), 1);
      expect(readingMinutes(201), 2);
    });

    test('parses titles, metadata, headings, bullets and paragraphs', () {
      const sample =
          'Privacy Policy\n\n'
          'Last updated: 23/12/2026\n\n'
          'We respect your privacy.\n\n'
          '1. Information We Collect\n'
          '- Account email\n'
          '• Devices you add\n'
          '* Usage statistics\n'
          '– Support messages\n\n'
          '2. How We Use Information\n'
          'We use this data to sync your account.';

      final blocks = parsePolicyBlocks(sample);
      expect(blocks.map((block) => block.type).toList(), [
        PolicyBlockType.title,
        PolicyBlockType.meta,
        PolicyBlockType.paragraph,
        PolicyBlockType.heading,
        PolicyBlockType.bullet,
        PolicyBlockType.bullet,
        PolicyBlockType.bullet,
        PolicyBlockType.bullet,
        PolicyBlockType.heading,
        PolicyBlockType.paragraph,
      ]);
      expect(blocks[0].text, 'Privacy Policy');
      expect(blocks[1].text, 'Last updated: 23/12/2026');
      expect(blocks[3].text, 'Information We Collect');
      expect(blocks[3].number, 1);
      expect(blocks[4].text, 'Account email');
      expect(blocks[7].text, 'Support messages');
      expect(blocks[8].text, 'How We Use Information');
      expect(blocks[8].number, 2);
      expect(blocks[9].text, 'We use this data to sync your account.');
    });

    test('returns no blocks for empty text', () {
      expect(parsePolicyBlocks(''), isEmpty);
      expect(parsePolicyBlocks('   \n\n  '), isEmpty);
    });

    test('numbered list items without a blank line stay paragraphs', () {
      const sample = 'Policy\n\nIntro:\n1. First item\n2. Second item';
      final blocks = parsePolicyBlocks(sample);
      expect(blocks.map((block) => block.type).toList(), [
        PolicyBlockType.title,
        PolicyBlockType.paragraph,
        PolicyBlockType.paragraph,
        PolicyBlockType.paragraph,
      ]);
      expect(blocks[2].text, '1. First item');
    });

    test('finds the next free section number', () {
      expect(nextSectionNumber(''), 1);
      expect(nextSectionNumber('1. One\n2. Two\nBody'), 3);
      expect(nextSectionNumber('1. One\n10. Ten'), 11);
    });

    test('toggles a bullet on the current line', () {
      const first = TextEditingValue(
        text: 'Hello world',
        selection: TextSelection.collapsed(offset: 5),
      );
      final withBullet = toggleBulletOnCurrentLine(first);
      expect(withBullet.text, '- Hello world');
      expect(withBullet.selection.baseOffset, 7);

      final withoutBullet = toggleBulletOnCurrentLine(withBullet);
      expect(withoutBullet.text, 'Hello world');
      expect(withoutBullet.selection.baseOffset, 5);
    });

    test('toggles bullets on middle and empty lines', () {
      const middle = TextEditingValue(
        text: 'First\nSecond\nThird',
        selection: TextSelection.collapsed(offset: 12),
      );
      final updated = toggleBulletOnCurrentLine(middle);
      expect(updated.text, 'First\n- Second\nThird');
      expect(updated.selection.baseOffset, 14);

      const empty = TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
      final bulletOnEmpty = toggleBulletOnCurrentLine(empty);
      expect(bulletOnEmpty.text, '- ');
      expect(bulletOnEmpty.selection.baseOffset, 2);

      const unicodeBullet = TextEditingValue(
        text: '• Item',
        selection: TextSelection.collapsed(offset: 6),
      );
      expect(toggleBulletOnCurrentLine(unicodeBullet).text, 'Item');
    });

    test('turns the current line into the next numbered heading', () {
      const value = TextEditingValue(
        text: 'Policy\n\n1. One\nBody\n\n',
        selection: TextSelection.collapsed(offset: 21),
      );
      final updated = makeNumberedHeading(value);
      expect(updated.text, 'Policy\n\n1. One\nBody\n\n2. ');
      expect(updated.selection.baseOffset, updated.text.length);

      const bullet = TextEditingValue(
        text: '- New section',
        selection: TextSelection.collapsed(offset: 13),
      );
      final heading = makeNumberedHeading(bullet);
      expect(heading.text, '1. New section');
      expect(heading.selection.baseOffset, heading.text.length);
    });

    test('leaves an existing numbered line untouched', () {
      const value = TextEditingValue(
        text: '1. Existing heading',
        selection: TextSelection.collapsed(offset: 19),
      );
      expect(makeNumberedHeading(value), value);
    });

    test('formats publish timestamps', () {
      expect(formatPolicyDate(null), 'Not yet');
      expect(formatPolicyTimestamp(null), 'Not yet');
      expect(formatPolicyDate(DateTime(2026, 12, 23, 10, 32)), 'Dec 23, 2026');
      expect(
        formatPolicyTimestamp(DateTime(2026, 12, 23, 10, 32)),
        'Dec 23, 2026 · 10:32 AM',
      );
      expect(
        formatPolicyTimestamp(DateTime(2026, 1, 5, 0, 5)),
        'Jan 5, 2026 · 12:05 AM',
      );
      expect(
        formatPolicyTimestamp(DateTime(2026, 7, 4, 13, 7)),
        'Jul 4, 2026 · 1:07 PM',
      );
    });
  });

  group('PolicySettingsController', () {
    test('loads policies and starts clean', () async {
      final controller = PolicySettingsController(
        loader: () async => _sampleSnapshot(),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) async => true,
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);

      expect(controller.isLoading.value, isFalse);
      expect(controller.loadFailed.value, isFalse);
      expect(controller.isTemplate.value, isFalse);
      expect(controller.termsController.text, startsWith('Terms & Conditions'));
      expect(controller.privacyController.text, startsWith('Privacy Policy'));
      expect(controller.aboutController.text, startsWith('About MahekSync'));
      expect(controller.lastSavedAt.value, DateTime(2026, 12, 23, 10, 32));
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.isValid, isTrue);
      expect(controller.canSave, isFalse);
    });

    test('tracks dirty state, validation and discards edits', () async {
      final controller = PolicySettingsController(
        loader: () async => _sampleSnapshot(),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) async => true,
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);
      final original = controller.privacyController.text;

      controller.openSection(1);
      expect(controller.isExpanded.toList(), [false, true, false]);
      expect(controller.isSectionDirty(1), isFalse);

      controller.privacyController.text = '  Written by the admin  ';
      expect(controller.hasUnsavedChanges, isTrue);
      expect(controller.isSectionDirty(1), isTrue);
      expect(controller.isSectionDirty(0), isFalse);
      expect(controller.canSave, isTrue);

      controller.discardChanges();
      expect(controller.privacyController.text, original);
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.canSave, isFalse);

      controller.privacyController.text = '   ';
      expect(controller.isValid, isFalse);
      expect(controller.errorFor(1), "Privacy Policy can't be empty.");
      expect(controller.errorFor(0), isNull);
      expect(controller.canSave, isFalse);
    });

    test('toggles sections and opens one at a time', () async {
      final controller = PolicySettingsController(
        loader: () async => _sampleSnapshot(),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) async => true,
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);

      expect(controller.isExpanded.toList(), [true, false, false]);
      controller.toggleSection(1);
      expect(controller.isExpanded.toList(), [false, true, false]);
      controller.toggleSection(1);
      expect(controller.isExpanded.toList(), [false, false, false]);
      controller.openSection(2);
      expect(controller.isExpanded.toList(), [false, false, true]);
    });

    test('saves trimmed content and clears dirty state', () async {
      String? savedTerms;
      String? savedPrivacy;
      String? savedAbout;
      var saverCalls = 0;
      final controller = PolicySettingsController(
        loader: () async => _sampleSnapshot(),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) async {
              saverCalls++;
              savedTerms = termsAndConditions;
              savedPrivacy = privacyPolicy;
              savedAbout = aboutApp;
              return true;
            },
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);

      controller.privacyController.text = '  Privacy Policy\n\nNew body.  ';
      await controller.savePolicies();

      expect(saverCalls, 1);
      expect(savedPrivacy, 'Privacy Policy\n\nNew body.');
      expect(savedTerms, controller.termsController.text);
      expect(savedAbout, controller.aboutController.text);
      expect(controller.privacyController.text, 'Privacy Policy\n\nNew body.');
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.canSave, isFalse);
      expect(controller.isSaving.value, isFalse);
      expect(controller.lastSavedAt.value, isNotNull);

      // Nothing changed, so a second press does not write again.
      await controller.savePolicies();
      expect(saverCalls, 1);
    });

    test('keeps edits when saving fails', () async {
      final controller = PolicySettingsController(
        loader: () async => _sampleSnapshot(),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) async => false,
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);
      final originalSavedAt = controller.lastSavedAt.value;

      controller.privacyController.text = 'Unsaved privacy text';
      await controller.savePolicies();

      expect(controller.hasUnsavedChanges, isTrue);
      expect(controller.canSave, isTrue);
      expect(controller.isSaving.value, isFalse);
      expect(controller.lastSavedAt.value, originalSavedAt);
    });

    test('keeps newer edits typed while a save is in flight', () async {
      final completer = Completer<bool>();
      final savedPrivacy = <String>[];
      final controller = PolicySettingsController(
        loader: () async => _sampleSnapshot(),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) {
              savedPrivacy.add(privacyPolicy);
              return completer.future;
            },
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);

      controller.privacyController.text = '  First version  ';
      final save = controller.savePolicies();
      expect(controller.isSaving.value, isTrue);
      expect(savedPrivacy, ['First version']);

      controller.privacyController.text = 'Second version typed while saving';
      expect(controller.hasUnsavedChanges, isTrue);

      completer.complete(true);
      await save;

      expect(
        controller.privacyController.text,
        'Second version typed while saving',
      );
      expect(controller.hasUnsavedChanges, isTrue);
      expect(controller.isSaving.value, isFalse);
      expect(controller.lastSavedAt.value, isNotNull);
    });

    test('does not call the saver when a required policy is empty', () async {
      var saverCalls = 0;
      final controller = PolicySettingsController(
        loader: () async => _sampleSnapshot(),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) async {
              saverCalls++;
              return true;
            },
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);

      controller.privacyController.text = '';
      await controller.savePolicies();

      expect(saverCalls, 0);
      expect(controller.hasUnsavedChanges, isTrue);
      expect(controller.isValid, isFalse);
    });

    test('can publish the starter template without edits', () async {
      String? savedPrivacy;
      final controller = PolicySettingsController(
        loader: () async =>
            _sampleSnapshot(isTemplate: true, includeUpdatedAt: false),
        saver:
            ({
              required String termsAndConditions,
              required String privacyPolicy,
              required String aboutApp,
            }) async {
              savedPrivacy = privacyPolicy;
              return true;
            },
      );
      addTearDown(controller.onClose);
      controller.onInit();
      await _settleLoad(controller);

      expect(controller.isTemplate.value, isTrue);
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.lastSavedAt.value, isNull);
      expect(controller.canSave, isTrue);

      await controller.savePolicies();

      expect(savedPrivacy, startsWith('Privacy Policy'));
      expect(controller.isTemplate.value, isFalse);
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.canSave, isFalse);
      expect(controller.lastSavedAt.value, isNotNull);
    });

    test(
      'shows a load error instead of defaults, then recovers on retry',
      () async {
        var attempts = 0;
        final controller = PolicySettingsController(
          loader: () async {
            attempts++;
            if (attempts == 1) throw StateError('offline');
            return _sampleSnapshot();
          },
          saver:
              ({
                required String termsAndConditions,
                required String privacyPolicy,
                required String aboutApp,
              }) async => true,
        );
        addTearDown(controller.onClose);
        controller.onInit();
        await _settleLoad(controller);

        expect(controller.loadFailed.value, isTrue);
        expect(controller.isLoading.value, isFalse);
        // No starter text is shown on a failed load, so nothing can overwrite
        // the published policy by accident.
        expect(controller.termsController.text, isEmpty);
        expect(controller.privacyController.text, isEmpty);

        await controller.loadPolicies();

        expect(attempts, 2);
        expect(controller.loadFailed.value, isFalse);
        expect(controller.isLoading.value, isFalse);
        expect(
          controller.termsController.text,
          startsWith('Terms & Conditions'),
        );
        expect(controller.hasUnsavedChanges, isFalse);
      },
    );
  });

  group('PolicySettingsView', () {
    testWidgets('shows saved policy state and disables publish until edited', (
      tester,
    ) async {
      final controller = await _pumpEditor(tester);
      try {
        expect(find.text('Policies, made clear.'), findsOneWidget);
        expect(find.text('Your documents'), findsOneWidget);
        expect(find.text('All changes saved'), findsOneWidget);
        expect(
          find.text('Last published Dec 23, 2026 · 10:32 AM'),
          findsOneWidget,
        );
        expect(find.textContaining('Starter content loaded.'), findsNothing);
        final button = tester.widget<ElevatedButton>(
          find.byKey(const ValueKey('policy_publish_button')),
        );
        expect(button.onPressed, isNull);
        expect(
          controller.termsController.text,
          startsWith('Terms & Conditions'),
        );
      } finally {
        await _disposeEditor(tester);
      }
    });

    testWidgets(
      'opens Privacy from the rail, previews drafts and publishes edits',
      (tester) async {
        String? savedPrivacy;
        final controller = await _pumpEditor(
          tester,
          saver:
              ({
                required String termsAndConditions,
                required String privacyPolicy,
                required String aboutApp,
              }) async {
                savedPrivacy = privacyPolicy;
                return true;
              },
        );
        try {
          await tester.tap(find.text('Privacy'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 260));
          await tester.pumpAndSettle();

          expect(controller.isExpanded.toList(), [false, true, false]);
          final privacyField = find.byKey(const ValueKey('policy_editor_1'));
          expect(privacyField, findsOneWidget);

          await tester.enterText(
            privacyField,
            'Privacy Policy\n\nLast updated: 23/12/2026\n\n'
            'We respect your privacy.\n\n'
            '1. Information We Collect\n- Email address',
          );
          await tester.pump();

          expect(controller.hasUnsavedChanges, isTrue);
          expect(find.text('Unsaved changes'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('policy_discard_button')),
            findsOneWidget,
          );
          expect(
            tester
                .widget<ElevatedButton>(
                  find.byKey(const ValueKey('policy_publish_button')),
                )
                .onPressed,
            isNotNull,
          );

          final previewButton = find.byKey(const ValueKey('policy_preview_1'));
          await tester.ensureVisible(previewButton);
          await tester.pumpAndSettle();
          await tester.tap(previewButton);
          await tester.pumpAndSettle();

          expect(find.byType(PolicyPreview), findsOneWidget);
          expect(find.text('Information We Collect'), findsOneWidget);

          await tester.tap(find.byTooltip('Close preview'));
          await tester.pumpAndSettle();
          expect(find.byType(PolicyPreview), findsNothing);

          final publishButton = find.byKey(
            const ValueKey('policy_publish_button'),
          );
          await tester.ensureVisible(publishButton);
          await tester.pumpAndSettle();
          await tester.tap(publishButton);
          await tester.pumpAndSettle();

          expect(savedPrivacy, isNotNull);
          expect(savedPrivacy, startsWith('Privacy Policy'));
          expect(savedPrivacy, contains('Email address'));
          expect(controller.hasUnsavedChanges, isFalse);
          expect(find.text('All changes saved'), findsOneWidget);
        } finally {
          await _disposeEditor(tester);
        }
      },
    );

    testWidgets('asks before discarding edits and restores saved content', (
      tester,
    ) async {
      final controller = await _pumpEditor(tester);
      try {
        final original = controller.privacyController.text;
        controller.openSection(1);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('policy_editor_1')),
          'Temporary privacy text',
        );
        await tester.pump();
        expect(controller.hasUnsavedChanges, isTrue);

        await tester.tap(find.byKey(const ValueKey('policy_discard_button')));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);

        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(controller.hasUnsavedChanges, isTrue);

        await tester.tap(find.byKey(const ValueKey('policy_discard_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        expect(controller.privacyController.text, original);
        expect(controller.hasUnsavedChanges, isFalse);
        expect(find.text('Unsaved changes'), findsNothing);
      } finally {
        await _disposeEditor(tester);
      }
    });

    testWidgets(
      'shows a validation error and blocks publishing empty privacy',
      (tester) async {
        var saverCalls = 0;
        final controller = await _pumpEditor(
          tester,
          saver:
              ({
                required String termsAndConditions,
                required String privacyPolicy,
                required String aboutApp,
              }) async {
                saverCalls++;
                return true;
              },
        );
        try {
          controller.openSection(1);
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('policy_editor_1')),
            '   ',
          );
          await tester.pump();

          expect(controller.isValid, isFalse);
          expect(find.text("Privacy Policy can't be empty."), findsOneWidget);
          expect(
            find.text('Fix the highlighted fields to publish'),
            findsOneWidget,
          );
          expect(
            tester
                .widget<ElevatedButton>(
                  find.byKey(const ValueKey('policy_publish_button')),
                )
                .onPressed,
            isNull,
          );

          await controller.savePolicies();
          expect(saverCalls, 0);
        } finally {
          await _disposeEditor(tester);
        }
      },
    );

    testWidgets(
      'loads starter content, allows publishing it and hides notice',
      (tester) async {
        String? savedTerms;
        final controller = await _pumpEditor(
          tester,
          snapshot: _sampleSnapshot(isTemplate: true, includeUpdatedAt: false),
          saver:
              ({
                required String termsAndConditions,
                required String privacyPolicy,
                required String aboutApp,
              }) async {
                savedTerms = termsAndConditions;
                return true;
              },
        );
        try {
          expect(
            find.textContaining('Starter content loaded.'),
            findsOneWidget,
          );
          expect(find.text('Not yet'), findsOneWidget);
          expect(controller.hasUnsavedChanges, isFalse);

          final publishButton = find.byKey(
            const ValueKey('policy_publish_button'),
          );
          expect(
            tester.widget<ElevatedButton>(publishButton).onPressed,
            isNotNull,
          );

          await tester.tap(publishButton);
          await tester.pumpAndSettle();

          expect(savedTerms, startsWith('Terms & Conditions'));
          expect(controller.isTemplate.value, isFalse);
          expect(find.textContaining('Starter content loaded.'), findsNothing);
          expect(find.text('All changes saved'), findsOneWidget);
        } finally {
          await _disposeEditor(tester);
        }
      },
    );

    testWidgets('shows a retry state when loading fails', (tester) async {
      var attempts = 0;
      final controller = await _pumpEditor(
        tester,
        loader: () async {
          attempts++;
          if (attempts == 1) throw StateError('offline');
          return _sampleSnapshot();
        },
      );
      try {
        expect(find.text("We couldn't load your policies"), findsOneWidget);
        expect(find.text('Policies, made clear.'), findsNothing);
        expect(controller.termsController.text, isEmpty);

        await tester.tap(find.byKey(const ValueKey('policy_retry_button')));
        await tester.pump();
        for (var i = 0; i < 20 && controller.isLoading.value; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        await tester.pumpAndSettle();

        expect(attempts, 2);
        expect(controller.loadFailed.value, isFalse);
        expect(find.text('Policies, made clear.'), findsOneWidget);
      } finally {
        await _disposeEditor(tester);
      }
    });

    testWidgets('lays out the dark mobile editor without overflow', (
      tester,
    ) async {
      final controller = await _pumpEditor(
        tester,
        size: const Size(390, 844),
        themeMode: ThemeMode.dark,
      );
      try {
        expect(find.text('Publish'), findsOneWidget);
        expect(tester.takeException(), isNull);

        controller.openSection(1);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('policy_editor_1')), findsOneWidget);
        expect(tester.takeException(), isNull);

        final previewButton = find.byKey(const ValueKey('policy_preview_1'));
        await tester.ensureVisible(previewButton);
        await tester.pumpAndSettle();
        await tester.tap(previewButton);
        await tester.pumpAndSettle();

        expect(find.byType(PolicyPreview), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Close preview'));
        await tester.pumpAndSettle();
        expect(find.byType(PolicyPreview), findsNothing);
      } finally {
        await _disposeEditor(tester);
      }
    });
  });
}
