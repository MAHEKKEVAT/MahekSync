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

class CopiesBarView extends GetView<CopiesBarController> {
  const CopiesBarView({super.key});

  static const _background = Color(0xFF0D0D12);
  static const _panelColor = Color(0xFF15151D);
  static const _cardColor = Color(0xFF1C1C26);
  static const _accent = Color(0xFF7667FF);
  static const _primaryText = Color(0xFFF5F5F7);
  static const _secondaryText = Color(0xFFA1A1AA);
  static const _border = Color(0xFF2A2A36);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? _background : AppThemeData.grey2,
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: MahekLoader(message: 'Loading Link Library...'),
          );
        }
        return _buildPage(context, isDark);
      }),
    );
  }

  Widget _buildPage(BuildContext context, bool isDark) {
    final mobile = MahekResponsive.isMobile(context);
    final tablet = MahekResponsive.isTablet(context);
    final padding = MahekResponsive.responsivePadding(context);
    return Padding(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 2200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, isDark, mobile),
              const SizedBox(height: 18),
              Expanded(
                child: mobile || tablet
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildEditor(isDark, mobile),
                          const SizedBox(height: 16),
                          Expanded(
                            child: _buildSavedLinks(
                              isDark,
                              mobile,
                              expand: true,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 7,
                            child: _buildSavedLinks(
                              isDark,
                              mobile,
                              expand: true,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            flex: 3,
                            child: _buildEditor(isDark, mobile),
                          ),
                        ],
                      ),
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
              ? const [Color(0xFF211D3A), Color(0xFF171722)]
              : [AppThemeData.primary1, AppThemeData.grey1],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? _border : AppThemeData.grey3),
      ),
      child: Row(
        children: [
          Container(
            width: mobile ? 42 : 46,
            height: mobile ? 42 : 46,
            decoration: BoxDecoration(
              gradient: AppThemeData.geminiGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.link_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          spaceW(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Link Library',
                  style: TextStyle(
                    fontFamily: FontFamily.bold,
                    fontSize: mobile ? 19 : 23,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Save useful links with a title, description and category.',
                  style: TextStyle(
                    fontFamily: FontFamily.regular,
                    fontSize: 11,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _headerAction(isDark),
          const SizedBox(width: 10),
          _statPill(
            Icons.bookmark_outline_rounded,
            '${controller.copies.length}',
            'Saved',
            isDark,
            compact: mobile,
          ),
        ],
      ),
    );
  }

  Widget _headerAction(bool isDark) => Tooltip(
    message: 'Add a Category',
    child: SizedBox(
      width: 42,
      height: 42,
      child: Material(
        color: isDark ? _accent.withValues(alpha: 0.13) : AppThemeData.primary1,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => Get.dialog(_categoryManagementDialog(isDark)),
          child: Icon(
            Icons.folder_open_rounded,
            size: 18,
            color: isDark ? _accent : AppThemeData.primary50,
          ),
        ),
      ),
    ),
  );

  Widget _categoryManagementDialog(bool isDark) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 390),
        child: SingleChildScrollView(child: _buildCategories(isDark)),
      ),
    );
  }

  Widget _buildEditor(bool isDark, bool mobile) {
    final textColor = isDark ? AppThemeData.grey1 : AppThemeData.grey10;
    return _panel(
      isDark: isDark,
      showGlow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Add a Copy',
            'Save a URL to your personal library.',
            Icons.add_link_rounded,
            AppThemeData.neonPurple,
            isDark,
          ),
          spaceH(height: 18),
          _input(
            'TITLE',
            controller.titleController,
            'Google',
            Icons.title_rounded,
            isDark,
          ),
          spaceH(height: 12),
          _input(
            'DESCRIPTION (OPTIONAL)',
            controller.descriptionController,
            'This is a Google link.',
            Icons.notes_rounded,
            isDark,
            maxLines: 2,
          ),
          spaceH(height: 12),
          _input(
            'LINK',
            controller.linkController,
            'https://www.google.com',
            Icons.link_rounded,
            isDark,
          ),
          spaceH(height: 12),
          Obx(() => _categoryDropdown(isDark, textColor)),
          spaceH(height: 18),
          Obx(
            () => Row(
              children: [
                if (controller.isEditing.value)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: controller.beginCreate,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(
                          color: isDark
                              ? AppThemeData.grey7
                              : AppThemeData.grey4,
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: FontFamily.semiBold,
                          color: isDark
                              ? AppThemeData.grey2
                              : AppThemeData.grey7,
                        ),
                      ),
                    ),
                  ),
                if (controller.isEditing.value) const SizedBox(width: 10),
                Expanded(
                  flex: controller.isEditing.value ? 2 : 1,
                  child: RoundShapeButton(
                    title: controller.isEditing.value
                        ? 'Update Copy'
                        : 'Save Copy',
                    buttonColor: AppThemeData.primary50,
                    buttonTextColor: Colors.white,
                    onTap: controller.isSaving.value
                        ? () {}
                        : controller.saveCopy,
                    borderRadius: 12,
                    height: 46,
                    titleWidget: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          controller.isEditing.value
                              ? Icons.save_rounded
                              : Icons.add_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          controller.isSaving.value
                              ? 'Saving...'
                              : controller.isEditing.value
                              ? 'Update Copy'
                              : 'Save Copy',
                          style: const TextStyle(
                            fontFamily: FontFamily.semiBold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (mobile) ...[
            const SizedBox(height: 8),
            Text(
              'Only the save time is recorded. No pending or completed status is used.',
              style: TextStyle(
                fontFamily: FontFamily.regular,
                fontSize: 10,
                color: isDark ? AppThemeData.grey6 : AppThemeData.grey5,
              ),
            ),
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
          _sectionTitle(
            'Categories',
            'Add, rename or remove your link sections.',
            Icons.folder_open_rounded,
            AppThemeData.neonOrange,
            isDark,
          ),
          spaceH(height: 12),
          Row(
            children: [
              Expanded(
                child: _input(
                  'NEW CATEGORY',
                  controller.categoryNameController,
                  'Movies, Research...',
                  Icons.create_new_folder_outlined,
                  isDark,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                width: 46,
                child: IconButton(
                  tooltip: 'Add category',
                  onPressed: controller.addCategory,
                  style: IconButton.styleFrom(
                    backgroundColor: AppThemeData.neonOrange.withValues(
                      alpha: 0.14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(Icons.add_rounded, color: AppThemeData.neonOrange),
                ),
              ),
            ],
          ),
          spaceH(height: 12),
          Obx(() {
            if (controller.categories.isEmpty) {
              return Text(
                'Add your first category above.',
                style: TextStyle(
                  fontFamily: FontFamily.regular,
                  fontSize: 12,
                  color: muted,
                ),
              );
            }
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

  Widget _buildSavedLinks(bool isDark, bool mobile, {bool expand = false}) {
    final muted = isDark ? AppThemeData.grey5 : AppThemeData.grey6;
    return _panel(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _sectionTitle(
                  'Saved Links',
                  'Open, edit or remove your saved URLs.',
                  Icons.collections_bookmark_rounded,
                  _accent,
                  isDark,
                ),
              ),
              if (!mobile) ...[
                const SizedBox(width: 12),
                SizedBox(
                  width: 245,
                  child: _input(
                    '',
                    controller.searchController,
                    'Search title, description or URL...',
                    Icons.search_rounded,
                    isDark,
                    onChanged: controller.setSearch,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Text(
                '${controller.filteredCopies.length}',
                style: TextStyle(
                  fontFamily: FontFamily.bold,
                  fontSize: 16,
                  color: isDark ? _accent : AppThemeData.primary50,
                ),
              ),
            ],
          ),
          if (mobile) ...[
            const SizedBox(height: 10),
            _input(
              '',
              controller.searchController,
              'Search title, description or URL...',
              Icons.search_rounded,
              isDark,
              onChanged: controller.setSearch,
            ),
          ],
          const SizedBox(height: 12),
          if (expand)
            Expanded(
              child: _buildLinkResults(isDark, mobile, muted, scrollable: true),
            )
          else
            _buildLinkResults(isDark, mobile, muted),
        ],
      ),
    );
  }

  Widget _buildLinkResults(
    bool isDark,
    bool mobile,
    Color muted, {
    bool scrollable = false,
  }) {
    return Obx(() {
      final values = controller.filteredCopies;
      if (values.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(28),
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppThemeData.grey9 : AppThemeData.grey2,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Icon(Icons.link_off_rounded, size: 32, color: muted),
              const SizedBox(height: 8),
              Text(
                'No saved links yet',
                style: TextStyle(
                  fontFamily: FontFamily.semiBold,
                  fontSize: 14,
                  color: isDark ? AppThemeData.grey2 : AppThemeData.grey8,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Add a title, URL and category to get started.',
                style: TextStyle(
                  fontFamily: FontFamily.regular,
                  fontSize: 11,
                  color: muted,
                ),
              ),
            ],
          ),
        );
      }
      final list = ListView.separated(
        controller: scrollable ? controller.linksScrollController : null,
        shrinkWrap: !scrollable,
        physics: scrollable
            ? const BouncingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        itemCount: values.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, thickness: 1, color: Color(0xFF2A2A2A)),
        itemBuilder: (_, index) => _copyTile(values[index], isDark, mobile),
      );
      return scrollable
          ? Scrollbar(
              controller: controller.linksScrollController,
              thumbVisibility: true,
              trackVisibility: false,
              interactive: true,
              child: list,
            )
          : list;
    });
  }

  Widget _copyTile(CopyModel copy, bool isDark, bool mobile) {
    return _CopyLinkTile(copy: copy, isDark: isDark, controller: controller);
  }

  Widget _categoryChip(CopyCategoryModel category, bool isDark) {
    return Obx(() {
      final active = controller.selectedCategoryId.value == category.id;
      return InkWell(
        onTap: () =>
            controller.selectedCategoryId.value = active ? 'all' : category.id!,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: active
                ? AppThemeData.neonOrange.withValues(alpha: 0.17)
                : (isDark ? AppThemeData.grey9 : AppThemeData.grey2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? AppThemeData.neonOrange.withValues(alpha: 0.55)
                  : (isDark ? AppThemeData.grey8 : AppThemeData.grey3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                category.name,
                style: TextStyle(
                  fontFamily: FontFamily.medium,
                  fontSize: 11,
                  color: active
                      ? AppThemeData.neonOrange
                      : (isDark ? AppThemeData.grey3 : AppThemeData.grey7),
                ),
              ),
              const SizedBox(width: 5),
              InkWell(
                onTap: () {
                  controller.categoryNameController.text = category.name;
                  Get.dialog(_categoryEditDialog(category, isDark));
                },
                child: Icon(
                  Icons.edit_outlined,
                  size: 13,
                  color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () => controller.deleteCategory(category),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppThemeData.danger300,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _categoryEditDialog(CopyCategoryModel category, bool isDark) {
    return AlertDialog(
      title: const Text('Edit Category'),
      content: TextField(
        controller: controller.categoryNameController,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Category name'),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            Get.back();
            controller.renameCategory(category);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _categoryDropdown(bool isDark, Color textColor) {
    final selectedId = controller.selectedCategory.value?.id;
    final validSelectedId =
        controller.categories.any((item) => item.id == selectedId)
        ? selectedId
        : null;
    return DropdownButtonFormField<String>(
      initialValue: validSelectedId,
      isExpanded: true,
      decoration: _inputDecoration('CATEGORY', Icons.folder_outlined, isDark),
      dropdownColor: isDark ? AppThemeData.grey9 : Colors.white,
      style: TextStyle(
        fontFamily: FontFamily.regular,
        fontSize: 13,
        color: textColor,
      ),
      hint: const Text('Select a category'),
      items: controller.categories
          .where((category) => category.id != null)
          .map(
            (category) => DropdownMenuItem(
              value: category.id,
              child: Text(category.name),
            ),
          )
          .toList(),
      onChanged: (value) {
        controller.selectedCategory.value = controller.categories
            .firstWhereOrNull((category) => category.id == value);
      },
    );
  }

  Widget _input(
    String label,
    TextEditingController textController,
    String hint,
    IconData icon,
    bool isDark, {
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    final field = TextField(
      controller: textController,
      maxLines: maxLines,
      minLines: maxLines > 1 ? maxLines : 1,
      onChanged: onChanged,
      style: TextStyle(
        fontFamily: FontFamily.regular,
        fontSize: 13,
        color: isDark ? _primaryText : AppThemeData.grey10,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: FontFamily.regular,
          fontSize: 12,
          color: isDark ? _secondaryText : AppThemeData.grey6,
        ),
        prefixIcon: Icon(
          icon,
          size: 17,
          color: isDark ? _secondaryText : AppThemeData.grey6,
        ),
        filled: true,
        fillColor: isDark ? _cardColor : AppThemeData.grey1,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? _border : AppThemeData.grey3),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? _border : AppThemeData.grey3),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? _accent : AppThemeData.primary50,
          ),
        ),
      ),
    );
    if (label.isEmpty) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: FontFamily.bold,
            fontSize: 9,
            letterSpacing: 0.8,
            color: isDark ? _secondaryText : AppThemeData.grey6,
          ),
        ),
        const SizedBox(height: 5),
        field,
      ],
    );
  }

  InputDecoration _inputDecoration(
    String label,
    IconData icon,
    bool isDark,
  ) => InputDecoration(
    labelText: label,
    labelStyle: TextStyle(
      fontFamily: FontFamily.bold,
      fontSize: 10,
      color: isDark ? _secondaryText : AppThemeData.grey6,
    ),
    prefixIcon: Icon(
      icon,
      size: 17,
      color: isDark ? _secondaryText : AppThemeData.grey6,
    ),
    filled: true,
    fillColor: isDark ? _cardColor : AppThemeData.grey1,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: isDark ? _border : AppThemeData.grey3),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: isDark ? _border : AppThemeData.grey3),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: isDark ? _accent : AppThemeData.primary50),
    ),
  );

  Widget _panel({
    required bool isDark,
    required Widget child,
    bool showGlow = false,
  }) => Container(
    clipBehavior: Clip.antiAlias,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: isDark ? _panelColor : AppThemeData.primaryWhite,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: isDark ? _border : AppThemeData.grey3),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.03),
          blurRadius: 18,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: showGlow
        ? Stack(
            children: [
              Positioned(
                right: -90,
                top: -80,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _accent.withValues(alpha: isDark ? 0.08 : 0.05),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              child,
            ],
          )
        : child,
  );

  Widget _sectionTitle(
    String title,
    String subtitle,
    IconData icon,
    Color accent,
    bool isDark,
  ) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: accent, size: 17),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: FontFamily.bold,
                fontSize: 15,
                color: isDark ? _primaryText : AppThemeData.grey10,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: FontFamily.regular,
                fontSize: 10,
                color: isDark ? _secondaryText : AppThemeData.grey6,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _statPill(
    IconData icon,
    String value,
    String label,
    bool isDark, {
    bool compact = false,
  }) => Container(
    padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 9),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.55),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppThemeData.primary50),
        const SizedBox(width: 6),
        Text(
          value,
          style: TextStyle(
            fontFamily: FontFamily.bold,
            fontSize: 14,
            color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
          ),
        ),
        if (!compact) ...[
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: FontFamily.regular,
              fontSize: 11,
              color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
            ),
          ),
        ],
      ],
    ),
  );
}

class _CopyLinkTile extends StatefulWidget {
  const _CopyLinkTile({
    required this.copy,
    required this.isDark,
    required this.controller,
  });

  final CopyModel copy;
  final bool isDark;
  final CopiesBarController controller;

  @override
  State<_CopyLinkTile> createState() => _CopyLinkTileState();
}

class _CopyLinkTileState extends State<_CopyLinkTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    const titleColor = Color(0xFFF5F5F7);
    const descriptionColor = Color(0xFF9CA3AF);
    const urlColor = Color(0xFF60A5FA);
    const categoryBackground = Color(0xFF252525);
    const categoryText = Color(0xFFD1D5DB);
    final muted = widget.isDark ? descriptionColor : AppThemeData.grey6;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: _hovered && widget.isDark
            ? const Color(0xFF1C1C1E)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              width: 34,
              height: 34,
              child: Icon(
                Icons.link_rounded,
                color: descriptionColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.copy.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: FontFamily.semiBold,
                      fontSize: 13,
                      color: titleColor,
                    ),
                  ),
                  if ((widget.copy.description ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      widget.copy.description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: FontFamily.regular,
                        fontSize: 11,
                        color: descriptionColor,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  InkWell(
                    onTap: () => widget.controller.openCopy(widget.copy),
                    child: Text(
                      widget.copy.link,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: FontFamily.medium,
                        fontSize: 11,
                        color: urlColor,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              constraints: const BoxConstraints(maxWidth: 120),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: categoryBackground,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.copy.categoryName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: FontFamily.medium,
                  fontSize: 10,
                  color: categoryText,
                ),
              ),
            ),
            const SizedBox(width: 4),
            PopupMenuButton<String>(
              tooltip: 'Actions',
              padding: EdgeInsets.zero,
              icon: Icon(Icons.more_vert_rounded, size: 19, color: muted),
              onSelected: (value) {
                if (value == 'edit') {
                  widget.controller.beginEdit(widget.copy);
                }
                if (value == 'delete') {
                  widget.controller.deleteCopy(widget.copy);
                }
                if (value == 'open') {
                  widget.controller.openCopy(widget.copy);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'open', child: Text('Open link')),
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
