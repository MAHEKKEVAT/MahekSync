import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/copies_bar/controllers/copies_bar_controller.dart';
import 'package:maheksync/app/models/copy_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/utils/mahek_responsive.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/mahek_loader.dart';
import 'package:maheksync/app/widgets/text_field_widget.dart';

class CopiesBarView extends GetView<CopiesBarController> {
  const CopiesBarView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppThemeData.grey10 : AppThemeData.grey2,
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: MahekLoader(message: 'Loading Link Library...'));
        }
        return _buildPage(context, isDark);
      }),
    );
  }

  Widget _buildPage(BuildContext context, bool isDark) {
    final mobile = MahekResponsive.isMobile(context);
    final tablet = MahekResponsive.isTablet(context);
    return SingleChildScrollView(
      padding: MahekResponsive.responsivePadding(context),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 2200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, isDark, mobile),
              spaceH(height: 18),
              if (mobile || tablet) ...[
                _buildEditor(isDark, mobile),
                spaceH(height: 16),
                _buildCategories(isDark),
                spaceH(height: 16),
                _buildSavedLinks(isDark, mobile),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          _buildCategories(isDark),
                          spaceH(height: 16),
                          _buildSavedLinks(isDark, mobile),
                        ],
                      ),
                    ),
                    spaceW(width: 18),
                    SizedBox(
                      width: MediaQuery.sizeOf(context).width >= 1800 ? 580 : 430,
                      child: _buildEditor(isDark, mobile),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark, bool mobile) {
    final titleColor = isDark ? AppThemeData.grey1 : AppThemeData.grey10;
    final muted = isDark ? AppThemeData.grey5 : AppThemeData.grey6;
    return Container(
      padding: EdgeInsets.all(mobile ? 16 : 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [AppThemeData.primary6, AppThemeData.neonPurpleDim]
              : [AppThemeData.primary1, AppThemeData.grey1],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppThemeData.primary50.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: mobile ? 44 : 54,
            height: mobile ? 44 : 54,
            decoration: BoxDecoration(
              gradient: AppThemeData.geminiGradient,
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(Icons.link_rounded, color: Colors.white, size: 26),
          ),
          spaceW(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Link Library', style: TextStyle(fontFamily: FontFamily.bold, fontSize: mobile ? 20 : 26, color: titleColor)),
                const SizedBox(height: 4),
                Text('Save useful links with a title, description and category.', style: TextStyle(fontFamily: FontFamily.regular, fontSize: 12, color: muted)),
              ],
            ),
          ),
          if (!mobile) ...[
            const SizedBox(width: 14),
            _statPill(Icons.bookmark_outline_rounded, '${controller.copies.length}', 'Saved', isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildEditor(bool isDark, bool mobile) {
    final textColor = isDark ? AppThemeData.grey1 : AppThemeData.grey10;
    return _panel(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Add a Copy', 'Save a URL to your personal library.', Icons.add_link_rounded, AppThemeData.neonPurple, isDark),
          spaceH(height: 18),
          _input('TITLE', controller.titleController, 'Google', Icons.title_rounded, isDark),
          spaceH(height: 12),
          _input('DESCRIPTION (OPTIONAL)', controller.descriptionController, 'This is a Google link.', Icons.notes_rounded, isDark, maxLines: 2),
          spaceH(height: 12),
          _input('LINK', controller.linkController, 'https://www.google.com', Icons.link_rounded, isDark),
          spaceH(height: 12),
          Obx(() => _categoryDropdown(isDark, textColor)),
          spaceH(height: 18),
          Obx(() => Row(
                children: [
                  if (controller.isEditing.value)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: controller.beginCreate,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          side: BorderSide(color: isDark ? AppThemeData.grey7 : AppThemeData.grey4),
                        ),
                        child: Text('Cancel', style: TextStyle(fontFamily: FontFamily.semiBold, color: isDark ? AppThemeData.grey2 : AppThemeData.grey7)),
                      ),
                    ),
                  if (controller.isEditing.value) const SizedBox(width: 10),
                  Expanded(
                    flex: controller.isEditing.value ? 2 : 1,
                    child: RoundShapeButton(
                      title: controller.isEditing.value ? 'Update Copy' : 'Save Copy',
                      buttonColor: AppThemeData.primary50,
                      buttonTextColor: Colors.white,
                      onTap: controller.isSaving.value ? () {} : controller.saveCopy,
                      borderRadius: 12,
                      height: 46,
                      titleWidget: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(controller.isEditing.value ? Icons.save_rounded : Icons.add_rounded, color: Colors.white, size: 19),
                          const SizedBox(width: 7),
                          Text(controller.isSaving.value ? 'Saving...' : controller.isEditing.value ? 'Update Copy' : 'Save Copy', style: const TextStyle(fontFamily: FontFamily.semiBold, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ],
              )),
          if (mobile) ...[
            const SizedBox(height: 8),
            Text('Only the save time is recorded. No pending or completed status is used.', style: TextStyle(fontFamily: FontFamily.regular, fontSize: 10, color: isDark ? AppThemeData.grey6 : AppThemeData.grey5)),
          ],
        ],
      ),
    );
  }

  Widget _buildCategories(bool isDark) {
    final muted = isDark ? AppThemeData.grey5 : AppThemeData.grey6;
    return _panel(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Categories', 'Add, rename or remove your link sections.', Icons.folder_open_rounded, AppThemeData.neonOrange, isDark),
          spaceH(height: 12),
          Row(
            children: [
              Expanded(child: _input('NEW CATEGORY', controller.categoryNameController, 'Movies, Research...', Icons.create_new_folder_outlined, isDark)),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                width: 46,
                child: IconButton(
                  tooltip: 'Add category',
                  onPressed: controller.addCategory,
                  style: IconButton.styleFrom(backgroundColor: AppThemeData.neonOrange.withValues(alpha: 0.14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  icon: Icon(Icons.add_rounded, color: AppThemeData.neonOrange),
                ),
              ),
            ],
          ),
          spaceH(height: 12),
          Obx(() {
            if (controller.categories.isEmpty) return Text('Add your first category above.', style: TextStyle(fontFamily: FontFamily.regular, fontSize: 12, color: muted));
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: controller.categories.map((category) {
                return _categoryChip(category, isDark);
              }).toList(),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSavedLinks(bool isDark, bool mobile) {
    final muted = isDark ? AppThemeData.grey5 : AppThemeData.grey6;
    return _panel(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _sectionTitle('Saved Links', 'Open, edit or remove your saved URLs.', Icons.collections_bookmark_rounded, AppThemeData.neonBlue, isDark)),
              Text('${controller.filteredCopies.length}', style: TextStyle(fontFamily: FontFamily.bold, fontSize: 15, color: AppThemeData.primary50)),
            ],
          ),
          spaceH(height: 14),
          _input('SEARCH', controller.searchController, 'Search title, description or URL...', Icons.search_rounded, isDark, onChanged: controller.setSearch),
          spaceH(height: 12),
          Obx(() {
            final values = controller.filteredCopies;
            if (values.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(28),
                width: double.infinity,
                decoration: BoxDecoration(color: isDark ? AppThemeData.grey9 : AppThemeData.grey2, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  children: [
                    Icon(Icons.link_off_rounded, size: 32, color: muted),
                    const SizedBox(height: 8),
                    Text('No saved links yet', style: TextStyle(fontFamily: FontFamily.semiBold, fontSize: 14, color: isDark ? AppThemeData.grey2 : AppThemeData.grey8)),
                    const SizedBox(height: 3),
                    Text('Add a title, URL and category to get started.', style: TextStyle(fontFamily: FontFamily.regular, fontSize: 11, color: muted)),
                  ],
                ),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: values.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) => _copyTile(values[index], isDark, mobile),
            );
          }),
        ],
      ),
    );
  }

  Widget _copyTile(CopyModel copy, bool isDark, bool mobile) {
    final titleColor = isDark ? AppThemeData.grey1 : AppThemeData.grey10;
    final muted = isDark ? AppThemeData.grey5 : AppThemeData.grey6;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.grey9.withValues(alpha: 0.75) : AppThemeData.grey1,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? AppThemeData.grey8 : AppThemeData.grey3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: AppThemeData.primary50.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)), child: Icon(Icons.link_rounded, color: AppThemeData.primary50, size: 19)),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(copy.title, style: TextStyle(fontFamily: FontFamily.semiBold, fontSize: 13, color: titleColor)),
                if ((copy.description ?? '').isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(copy.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: FontFamily.regular, fontSize: 11, color: muted)),
                ],
                const SizedBox(height: 5),
                InkWell(onTap: () => controller.openCopy(copy), child: Text(copy.link, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: FontFamily.medium, fontSize: 11, color: AppThemeData.primary50, decoration: TextDecoration.underline))),
                const SizedBox(height: 7),
                Row(children: [Icon(Icons.folder_outlined, size: 13, color: muted), const SizedBox(width: 4), Text(copy.categoryName, style: TextStyle(fontFamily: FontFamily.medium, fontSize: 10, color: muted))]),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Actions',
            padding: EdgeInsets.zero,
            icon: Icon(Icons.more_vert_rounded, size: 19, color: muted),
            onSelected: (value) {
              if (value == 'edit') controller.beginEdit(copy);
              if (value == 'delete') controller.deleteCopy(copy);
              if (value == 'open') controller.openCopy(copy);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'open', child: Text('Open link')),
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _categoryChip(CopyCategoryModel category, bool isDark) {
    return Obx(() {
      final active = controller.selectedCategoryId.value == category.id;
      return InkWell(
          onTap: () => controller.selectedCategoryId.value = active ? 'all' : category.id!,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(color: active ? AppThemeData.neonOrange.withValues(alpha: 0.17) : (isDark ? AppThemeData.grey9 : AppThemeData.grey2), borderRadius: BorderRadius.circular(20), border: Border.all(color: active ? AppThemeData.neonOrange.withValues(alpha: 0.55) : (isDark ? AppThemeData.grey8 : AppThemeData.grey3))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [Text(category.name, style: TextStyle(fontFamily: FontFamily.medium, fontSize: 11, color: active ? AppThemeData.neonOrange : (isDark ? AppThemeData.grey3 : AppThemeData.grey7))), const SizedBox(width: 5), InkWell(onTap: () { controller.categoryNameController.text = category.name; Get.dialog(_categoryEditDialog(category, isDark)); }, child: Icon(Icons.edit_outlined, size: 13, color: isDark ? AppThemeData.grey5 : AppThemeData.grey6)), const SizedBox(width: 4), InkWell(onTap: () => controller.deleteCategory(category), child: Icon(Icons.close_rounded, size: 14, color: AppThemeData.danger300))]),
          ),
        );
    });
  }

  Widget _categoryEditDialog(CopyCategoryModel category, bool isDark) {
    return AlertDialog(
      title: const Text('Edit Category'),
      content: TextField(controller: controller.categoryNameController, autofocus: true, decoration: const InputDecoration(hintText: 'Category name')),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        ElevatedButton(onPressed: () { Get.back(); controller.renameCategory(category); }, child: const Text('Save')),
      ],
    );
  }

  Widget _categoryDropdown(bool isDark, Color textColor) {
    final selectedId = controller.selectedCategory.value?.id;
    final validSelectedId = controller.categories.any((item) => item.id == selectedId)
        ? selectedId
        : null;
    return DropdownButtonFormField<String>(
      initialValue: validSelectedId,
      isExpanded: true,
      decoration: _inputDecoration('CATEGORY', Icons.folder_outlined, isDark),
      dropdownColor: isDark ? AppThemeData.grey9 : Colors.white,
      style: TextStyle(fontFamily: FontFamily.regular, fontSize: 13, color: textColor),
      hint: const Text('Select a category'),
      items: controller.categories
          .where((category) => category.id != null)
          .map((category) => DropdownMenuItem(value: category.id, child: Text(category.name)))
          .toList(),
      onChanged: (value) {
        controller.selectedCategory.value =
            controller.categories.firstWhereOrNull((category) => category.id == value);
      },
    );
  }

  Widget _input(String label, TextEditingController textController, String hint, IconData icon, bool isDark, {int maxLines = 1, ValueChanged<String>? onChanged}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(fontFamily: FontFamily.bold, fontSize: 9, letterSpacing: 0.8, color: isDark ? AppThemeData.grey5 : AppThemeData.grey6)), const SizedBox(height: 6), TextFieldWidget(controller: textController, hintText: hint, line: maxLines, prefix: Icon(icon, size: 17, color: isDark ? AppThemeData.grey5 : AppThemeData.grey6))]);
  }

  InputDecoration _inputDecoration(String label, IconData icon, bool isDark) => InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 18), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppThemeData.grey8 : AppThemeData.grey3)));

  Widget _panel({required bool isDark, required Widget child}) => Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: isDark ? AppThemeData.primaryBlack : AppThemeData.primaryWhite, borderRadius: BorderRadius.circular(20), border: Border.all(color: isDark ? AppThemeData.grey8.withValues(alpha: 0.55) : AppThemeData.grey3), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.03), blurRadius: 18, offset: const Offset(0, 5))]), child: child);

  Widget _sectionTitle(String title, String subtitle, IconData icon, Color accent, bool isDark) => Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: accent.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: accent, size: 19)), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontFamily: FontFamily.bold, fontSize: 15, color: isDark ? AppThemeData.grey1 : AppThemeData.grey10)), const SizedBox(height: 3), Text(subtitle, style: TextStyle(fontFamily: FontFamily.regular, fontSize: 10, color: isDark ? AppThemeData.grey5 : AppThemeData.grey6))]))]);

  Widget _statPill(IconData icon, String value, String label, bool isDark) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: BoxDecoration(color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.55), borderRadius: BorderRadius.circular(12)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: AppThemeData.primary50), const SizedBox(width: 6), Text(value, style: TextStyle(fontFamily: FontFamily.bold, fontSize: 14, color: isDark ? AppThemeData.grey1 : AppThemeData.grey10)), const SizedBox(width: 4), Text(label, style: TextStyle(fontFamily: FontFamily.regular, fontSize: 11, color: isDark ? AppThemeData.grey5 : AppThemeData.grey6))]));
}
