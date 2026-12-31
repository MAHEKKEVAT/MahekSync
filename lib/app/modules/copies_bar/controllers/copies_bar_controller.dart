import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/constant/constants.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/constant/show_toast.dart';
import 'package:maheksync/app/firestore_utills/copy_firestore_utils.dart';
import 'package:maheksync/app/models/copy_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class CopiesBarController extends GetxController {
  final copies = <CopyModel>[].obs;
  final categories = <CopyCategoryModel>[].obs;
  final selectedCategoryId = 'all'.obs;
  final searchQuery = ''.obs;
  final isLoading = true.obs;
  final isSaving = false.obs;
  final isEditing = false.obs;

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final linkController = TextEditingController();
  final searchController = TextEditingController();
  final categoryNameController = TextEditingController();
  final linksScrollController = ScrollController();
  final selectedCategory = Rxn<CopyCategoryModel>();
  final editingCopy = Rxn<CopyModel>();
  final _subscriptions = <StreamSubscription>[];
  bool _defaultCategoriesSeeded = false;
  bool _ignoreLinkNotice = false;
  String _lastNotifiedLink = '';

  List<CopyModel> get filteredCopies {
    final query = searchQuery.value.trim().toLowerCase();
    return copies.where((copy) {
      final categoryMatch =
          selectedCategoryId.value == 'all' ||
          copy.categoryId == selectedCategoryId.value;
      final queryMatch =
          query.isEmpty ||
          copy.title.toLowerCase().contains(query) ||
          (copy.description ?? '').toLowerCase().contains(query) ||
          copy.link.toLowerCase().contains(query);
      return categoryMatch && queryMatch;
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    searchController.addListener(() => setSearch(searchController.text));
    linkController.addListener(_showLinkDetectedNotice);
    _subscriptions.add(
      CopyFirestoreUtils.streamCopies().listen((value) {
        copies.value = value;
        isLoading.value = false;
      }),
    );
    _subscriptions.add(
      CopyFirestoreUtils.streamCategories().listen((value) {
        categories.value = value;
        if (selectedCategory.value == null && value.isNotEmpty) {
          selectedCategory.value = value.first;
        }
        if (value.isEmpty && !_defaultCategoriesSeeded) {
          _defaultCategoriesSeeded = true;
          _seedDefaultCategories();
        }
      }),
    );
  }

  Future<void> _seedDefaultCategories() async {
    for (final name in ['Movies', 'Research', 'Important', 'Download']) {
      await CopyFirestoreUtils.saveCategory(CopyCategoryModel(name: name));
    }
  }

  @override
  void onClose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    titleController.dispose();
    descriptionController.dispose();
    linkController.dispose();
    searchController.dispose();
    categoryNameController.dispose();
    linksScrollController.dispose();
    super.onClose();
  }

  void setSearch(String value) => searchQuery.value = value;

  void beginCreate() {
    _ignoreLinkNotice = true;
    isEditing.value = false;
    editingCopy.value = null;
    titleController.clear();
    descriptionController.clear();
    linkController.clear();
    _lastNotifiedLink = '';
    selectedCategory.value = categories.isEmpty ? null : categories.first;
    _ignoreLinkNotice = false;
  }

  void beginEdit(CopyModel copy) {
    _ignoreLinkNotice = true;
    isEditing.value = true;
    editingCopy.value = copy;
    titleController.text = copy.title;
    descriptionController.text = copy.description ?? '';
    linkController.text = copy.link;
    _lastNotifiedLink = copy.link;
    selectedCategory.value = categories.firstWhereOrNull(
      (item) => item.id == copy.categoryId,
    );
    _ignoreLinkNotice = false;
  }

  void _showLinkDetectedNotice() {
    if (_ignoreLinkNotice) return;
    final value = linkController.text.trim();
    final uri = Uri.tryParse(value);
    final valid =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    if (!valid) {
      _lastNotifiedLink = '';
      return;
    }
    if (_lastNotifiedLink == value) return;
    _lastNotifiedLink = value;
    ShowToastDialog.showInfo(
      'URL detected',
      subtitle: 'Your link is ready to save.',
    );
  }

  Future<void> saveCopy() async {
    final title = titleController.text.trim();
    final link = linkController.text.trim();
    if (title.isEmpty) {
      ShowToastDialog.showError('Title is required');
      return;
    }
    final uri = Uri.tryParse(link);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      ShowToastDialog.showError('Enter a valid http or https link');
      return;
    }
    if (selectedCategory.value == null) {
      ShowToastDialog.showError('Select a category first');
      return;
    }
    isSaving.value = true;
    final existing = editingCopy.value;
    final result = await CopyFirestoreUtils.saveCopy(
      CopyModel(
        id: existing?.id,
        ownerId: existing?.ownerId ?? MahekConstant.ownerModel?.id,
        title: title,
        description: descriptionController.text.trim().isEmpty
            ? null
            : descriptionController.text.trim(),
        link: link,
        categoryId: selectedCategory.value!.id!,
        categoryName: selectedCategory.value!.name,
        createdAt: existing?.createdAt,
      ),
    );
    isSaving.value = false;
    if (result) {
      ShowToastDialog.showSuccess(
        isEditing.value
            ? 'Copy updated successfully'
            : 'Copy saved successfully',
      );
      beginCreate();
    } else {
      ShowToastDialog.showError('Could not save the link');
    }
  }

  Future<void> deleteCopy(CopyModel copy) async {
    final confirmed = await _confirm(
      'Delete copy?',
      'This saved link will be permanently removed.',
    );
    if (!confirmed || copy.id == null) return;
    final result = await CopyFirestoreUtils.deleteCopy(copy.id!);
    if (result) {
      ShowToastDialog.showSuccess('Copy deleted');
    } else {
      ShowToastDialog.showError('Could not delete the copy');
    }
  }

  Future<void> addCategory() async {
    final name = categoryNameController.text.trim();
    if (name.isEmpty) {
      ShowToastDialog.showError('Category name is required');
      return;
    }
    if (categories.any(
      (item) => item.name.toLowerCase() == name.toLowerCase(),
    )) {
      ShowToastDialog.showError('This category already exists');
      return;
    }
    final result = await CopyFirestoreUtils.saveCategory(
      CopyCategoryModel(name: name),
    );
    if (result) {
      categoryNameController.clear();
      ShowToastDialog.showSuccess('Category added');
    } else {
      ShowToastDialog.showError('Could not add category');
    }
  }

  Future<void> renameCategory(CopyCategoryModel category) async {
    final name = categoryNameController.text.trim();
    if (name.isEmpty) return;
    final result = category.id == null
        ? false
        : await CopyFirestoreUtils.updateCategoryName(category.id!, name);
    if (result) {
      categoryNameController.clear();
      selectedCategory.value = null;
      ShowToastDialog.showSuccess('Category updated');
    } else {
      ShowToastDialog.showError('Could not update category');
    }
  }

  Future<void> deleteCategory(CopyCategoryModel category) async {
    if (category.id == null) return;
    final linkedCount = await CopyFirestoreUtils.countCopiesInCategory(
      category.id!,
    );
    if (linkedCount > 0) {
      ShowToastDialog.showWarning(
        'Category cannot be deleted',
        subtitle:
            '$linkedCount saved link${linkedCount == 1 ? '' : 's'} still use this category.',
      );
      return;
    }
    final confirmed = await _confirm(
      'Delete category?',
      'The empty category will be removed permanently.',
    );
    if (!confirmed) return;
    final result = await CopyFirestoreUtils.deleteCategory(category.id!);
    if (result) {
      ShowToastDialog.showSuccess('Category deleted');
    } else {
      ShowToastDialog.showError('Could not delete category');
    }
  }

  Future<bool> _confirm(String title, String message) async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title),
        content: Text(message),
        actions: [
          RoundShapeButton(
            title: 'Cancel',
            buttonColor: Colors.transparent,
            buttonTextColor: AppThemeData.primary50,
            onTap: () => Get.back(result: false),
            height: 42,
            borderRadius: 12,
          ),
          RoundShapeButton(
            title: 'Delete',
            buttonColor: AppThemeData.danger300,
            buttonTextColor: Colors.white,
            onTap: () => Get.back(result: true),
            height: 42,
            borderRadius: 12,
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> openCopy(CopyModel copy) async {
    final uri = Uri.parse(copy.link);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ShowToastDialog.showError('Could not open this link');
    }
  }
}
