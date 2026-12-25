import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/constant/show_toast.dart';
import 'package:maheksync/app/firestore_utills/policy_settings_firestore_utils.dart';

typedef PolicyLoader = Future<PolicySnapshot> Function();

typedef PolicySaver =
    Future<bool> Function({
      required String termsAndConditions,
      required String privacyPolicy,
      required String aboutApp,
    });

class PolicySettingsController extends GetxController {
  PolicySettingsController({PolicyLoader? loader, PolicySaver? saver})
    : _loader = loader ?? PolicySettingsFirestoreUtils.loadPolicies,
      _saver = saver ?? PolicySettingsFirestoreUtils.savePolicies;

  final PolicyLoader _loader;
  final PolicySaver _saver;

  final termsController = TextEditingController();
  final privacyController = TextEditingController();
  final aboutController = TextEditingController();

  final isLoading = true.obs;
  final isSaving = false.obs;
  final loadFailed = false.obs;

  /// True while the editor shows starter content because nothing has been
  /// published to Firestore yet.
  final isTemplate = false.obs;
  final lastSavedAt = Rxn<DateTime>();
  final isExpanded = [true, false, false].obs;

  /// Bumped on every editor mutation so `Obx` widgets can react to text,
  /// counters and dirty/validation state, which live in plain controllers.
  final revision = 0.obs;

  String _savedTerms = '';
  String _savedPrivacy = '';
  String _savedAbout = '';
  bool _disposed = false;

  List<TextEditingController> get editors => [
    termsController,
    privacyController,
    aboutController,
  ];

  @override
  void onInit() {
    super.onInit();
    for (final editor in editors) {
      editor.addListener(_onTextChanged);
    }
    loadPolicies();
  }

  void _onTextChanged() {
    if (_disposed) return;
    revision.value++;
  }

  Future<void> loadPolicies() async {
    if (isSaving.value) return;
    isLoading.value = true;
    loadFailed.value = false;
    try {
      final snapshot = await _loader();
      if (_disposed) return;
      _applySnapshot(snapshot);
      loadFailed.value = false;
    } catch (_) {
      if (_disposed) return;
      // Never show starter content on a failed load: an admin could publish
      // it and accidentally replace the real policy.
      loadFailed.value = true;
    } finally {
      if (!_disposed) isLoading.value = false;
    }
  }

  void _applySnapshot(PolicySnapshot snapshot) {
    _savedTerms = snapshot.termsAndConditions.trim();
    _savedPrivacy = snapshot.privacyPolicy.trim();
    _savedAbout = snapshot.aboutApp.trim();

    termsController.text = _savedTerms;
    privacyController.text = _savedPrivacy;
    aboutController.text = _savedAbout;

    isTemplate.value = snapshot.isDefaultTemplate;
    lastSavedAt.value = snapshot.updatedAt;
    isExpanded.value = [true, false, false];
  }

  bool get hasUnsavedChanges =>
      termsController.text.trim() != _savedTerms ||
      privacyController.text.trim() != _savedPrivacy ||
      aboutController.text.trim() != _savedAbout;

  bool isSectionDirty(int index) {
    switch (index) {
      case 0:
        return termsController.text.trim() != _savedTerms;
      case 1:
        return privacyController.text.trim() != _savedPrivacy;
      case 2:
        return aboutController.text.trim() != _savedAbout;
    }
    return false;
  }

  /// A short validation message for the required documents, or null.
  String? errorFor(int index) {
    switch (index) {
      case 0:
        if (termsController.text.trim().isEmpty) {
          return "Terms & Conditions can't be empty.";
        }
        return null;
      case 1:
        if (privacyController.text.trim().isEmpty) {
          return "Privacy Policy can't be empty.";
        }
        return null;
    }
    return null;
  }

  bool get isValid => errorFor(0) == null && errorFor(1) == null;

  /// Publishing is possible when there is something new to save, or when the
  /// starter template still needs to be saved for the first time.
  bool get canSave =>
      !isSaving.value && isValid && (hasUnsavedChanges || isTemplate.value);

  void toggleSection(int index) {
    if (isExpanded[index]) {
      isExpanded[index] = false;
    } else {
      isExpanded.value = List<bool>.generate(
        isExpanded.length,
        (i) => i == index,
      );
    }
  }

  /// Opens [index] and closes the others so the editor stays compact.
  void openSection(int index) {
    isExpanded.value = List<bool>.generate(
      isExpanded.length,
      (i) => i == index,
    );
  }

  Future<void> savePolicies() async {
    if (isSaving.value) return;
    if (!hasUnsavedChanges && !isTemplate.value) return;
    if (!isValid) {
      ShowToastDialog.showWarning(
        'Fix the highlighted fields before publishing',
      );
      return;
    }

    final terms = termsController.text.trim();
    final privacy = privacyController.text.trim();
    final about = aboutController.text.trim();

    // Normalise before the async write. If the admin keeps typing while the
    // save is in flight, those newer edits must not be overwritten when the
    // request finishes.
    if (termsController.text != terms) termsController.text = terms;
    if (privacyController.text != privacy) {
      privacyController.text = privacy;
    }
    if (aboutController.text != about) aboutController.text = about;

    isSaving.value = true;
    try {
      final success = await _saver(
        termsAndConditions: terms,
        privacyPolicy: privacy,
        aboutApp: about,
      );
      if (_disposed) return;

      if (success) {
        _savedTerms = terms;
        _savedPrivacy = privacy;
        _savedAbout = about;
        lastSavedAt.value = DateTime.now();
        isTemplate.value = false;
        revision.value++;
        ShowToastDialog.showSuccess(
          'Policy published',
          subtitle: 'Your changes are now live for everyone using MahekSync.',
        );
      } else {
        ShowToastDialog.showError(
          'Could not publish changes',
          subtitle: 'Please check your connection and try again.',
        );
      }
    } catch (_) {
      if (!_disposed) {
        ShowToastDialog.showError(
          'Could not publish changes',
          subtitle: 'Please check your connection and try again.',
        );
      }
    } finally {
      if (!_disposed) isSaving.value = false;
    }
  }

  /// Restores the editors to the last loaded/published content.
  void discardChanges() {
    if (!hasUnsavedChanges) return;
    termsController.text = _savedTerms;
    privacyController.text = _savedPrivacy;
    aboutController.text = _savedAbout;
    revision.value++;
  }

  @override
  void onClose() {
    _disposed = true;
    for (final editor in editors) {
      editor.removeListener(_onTextChanged);
      editor.dispose();
    }
    super.onClose();
  }
}
