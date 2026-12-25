// lib/app/modules/youth_management/views/youth_management_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/utils/mahek_responsive.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_birthday_banner.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_birthday_dialog.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_details_dialog.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_export_dialog.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_form_dialog.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_status_dialog.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_status_filter_dropdown.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_summary_cards.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_table.dart';

class YouthManagementView extends GetView<YouthManagementController> {
  const YouthManagementView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MahekResponsive.compatIsMobile(context);
    final pad = MahekResponsive.responsivePadding(context);

    final typography = MediaQuery.of(context).copyWith(
      // Youth screens use a slightly larger reading scale consistently,
      // including the dialogs opened from this page.
      textScaler: const TextScaler.linear(1.12),
    );
    return MediaQuery(
      data: typography,
      child: Scaffold(
        backgroundColor: isDark
            ? AppThemeData.primaryBlack
            : AppThemeData.grey1,
        floatingActionButton: _buildBirthdayFab(isDark),
        // Pinned to the exact bottom of the page (Dock style). The list area
        // above scrolls on its own, so the footer never follows content.
        bottomNavigationBar: Padding(
          padding: EdgeInsets.fromLTRB(pad.left, 10, pad.right, pad.bottom),
          child: _buildTotalFooter(isDark),
        ),
        body: _ScrollArea(
          padding: pad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context, isDark, isMobile),
              spaceH(height: 18),
              _buildSummary(isDark),
              spaceH(height: 16),
              _buildToolbar(context, isDark, isMobile),
              spaceH(height: 16),
              YouthTable(
                controller: controller,
                isDark: isDark,
                onView: (youth) => _openDetails(context, isDark, youth),
                onEdit: (youth) => _openForm(context, isDark, youth: youth),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openForm(BuildContext context, bool isDark, {YouthModel? youth}) {
    showDialog(
      context: context,
      barrierColor: isDark
          ? Colors.black.withValues(alpha: 0.6)
          : Colors.black26,
      builder: (_) =>
          YouthFormDialog(controller: controller, isDark: isDark, youth: youth),
    );
  }

  void _openExport(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      barrierColor: isDark
          ? Colors.black.withValues(alpha: 0.6)
          : Colors.black26,
      builder: (_) => YouthExportDialog(controller: controller, isDark: isDark),
    );
  }

  void _openStatusDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      barrierColor: isDark
          ? Colors.black.withValues(alpha: 0.6)
          : Colors.black26,
      builder: (_) => YouthStatusDialog(controller: controller, isDark: isDark),
    );
  }

  void _openDetails(BuildContext context, bool isDark, YouthModel youth) {
    showDialog(
      context: context,
      barrierColor: isDark
          ? Colors.black.withValues(alpha: 0.6)
          : Colors.black26,
      builder: (_) => YouthDetailsDialog(youth: youth, isDark: isDark),
    );
  }

  void _openBirthdayDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      barrierColor: isDark
          ? Colors.black.withValues(alpha: 0.6)
          : Colors.black26,
      builder: (_) =>
          YouthBirthdayDialog(controller: controller, isDark: isDark),
    );
  }

  Widget _buildBirthdayFab(bool isDark) {
    return FloatingActionButton(
      onPressed: () {
        final context = Get.context;
        if (context != null) _openBirthdayDialog(context, isDark);
      },
      tooltip: 'Upcoming Birthdays',
      backgroundColor: AppThemeData.primary2,
      foregroundColor: AppThemeData.primaryWhite,
      child: const Icon(Icons.cake_rounded, size: 24),
    );
  }

  // ── Header ────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context, bool isDark, bool isMobile) {
    final title = TextCustom(
      title: YouthManagementController.gujaratiTitle,
      fontSize: isMobile ? 19 : 27,
      fontFamily: FontFamily.notoSansGujarati,
      color: isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
      maxLine: 2,
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isMobile) ...[
          YouthBirthdayBanner(
            controller: controller,
            isDark: isDark,
            onView: () => _openBirthdayDialog(context, isDark),
          ),
          spaceW(width: 14),
        ],
        RoundShapeButton(
          title: 'Status',
          buttonColor: isDark
              ? AppThemeData.surfaceElevated
              : AppThemeData.primaryWhite,
          buttonTextColor: AppThemeData.secondary4,
          borderColor: AppThemeData.secondary4,
          borderRadius: 12,
          height: isMobile ? 42 : 46,
          textSize: 14,
          onTap: () => _openStatusDialog(context, isDark),
          titleWidget: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.label_rounded,
                size: 17,
                color: AppThemeData.secondary4,
              ),
              if (!isMobile) ...[
                spaceW(width: 6),
                TextCustom(
                  title: 'Status',
                  fontSize: 14,
                  fontFamily: FontFamily.semiBold,
                  color: AppThemeData.secondary4,
                ),
              ],
            ],
          ),
        ),
        spaceW(width: 12),
        RoundShapeButton(
          title: 'Add Yuvan',
          buttonColor: AppThemeData.primary50,
          buttonTextColor: AppThemeData.primaryWhite,
          borderColor: Colors.transparent,
          borderRadius: 12,
          height: isMobile ? 42 : 46,
          textSize: 14,
          onTap: () => _openForm(context, isDark),
          titleWidget: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_rounded,
                size: 19,
                color: AppThemeData.primaryWhite,
              ),
              spaceW(width: 6),
              TextCustom(
                title: 'Add Yuvan',
                fontSize: 14,
                fontFamily: FontFamily.semiBold,
                color: AppThemeData.primaryWhite,
              ),
            ],
          ),
        ),
        if (!isMobile) ...[
          spaceW(width: 12),
          RoundShapeButton(
            title: 'Export PDF',
            buttonColor: isDark
                ? AppThemeData.surfaceElevated
                : AppThemeData.primaryWhite,
            buttonTextColor: isDark ? AppThemeData.grey2 : AppThemeData.grey10,
            borderColor: isDark ? AppThemeData.grey7 : AppThemeData.grey3,
            borderRadius: 12,
            height: 46,
            textSize: 14,
            onTap: () => _openExport(context, isDark),
            titleWidget: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 18,
                  color: AppThemeData.danger400,
                ),
                spaceW(width: 6),
                TextCustom(
                  title: 'Export PDF',
                  fontSize: 14,
                  fontFamily: FontFamily.semiBold,
                  color: isDark ? AppThemeData.grey2 : AppThemeData.grey10,
                ),
              ],
            ),
          ),
        ],
      ],
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 14 : 20,
        vertical: isMobile ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? AppThemeData.surfaceElevated
            : AppThemeData.primaryWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppThemeData.surfaceBorder : AppThemeData.grey3,
          width: 0.6,
        ),
        boxShadow: [
          BoxShadow(
            color: AppThemeData.primaryBlack.withValues(
              alpha: isDark ? 0.2 : 0.05,
            ),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildIconTile(isDark),
                    spaceW(width: 12),
                    Expanded(child: title),
                  ],
                ),
                spaceH(height: 14),
                YouthBirthdayBanner(
                  controller: controller,
                  isDark: isDark,
                  compact: true,
                  onView: () => _openBirthdayDialog(context, isDark),
                ),
                Row(
                  children: [
                    Expanded(child: actions),
                    if (isMobile) ...[
                      spaceW(width: 10),
                      RoundShapeButton(
                        title: 'PDF',
                        buttonColor: isDark
                            ? AppThemeData.surfaceElevated
                            : AppThemeData.primaryWhite,
                        buttonTextColor: isDark
                            ? AppThemeData.grey2
                            : AppThemeData.grey10,
                        borderColor: isDark
                            ? AppThemeData.grey7
                            : AppThemeData.grey3,
                        borderRadius: 12,
                        height: 42,
                        textSize: 13,
                        onTap: () => _openExport(context, isDark),
                        titleWidget: Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 18,
                          color: AppThemeData.danger400,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            )
          : Row(
              children: [
                _buildIconTile(isDark),
                spaceW(width: 16),
                Expanded(child: title),
                actions,
              ],
            ),
    );
  }

  Widget _buildIconTile(bool isDark) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppThemeData.neonBlue, AppThemeData.neonPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: AppThemeData.neonBlue.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        Icons.groups_rounded,
        size: 26,
        color: AppThemeData.primaryWhite,
      ),
    );
  }

  // ── Summary ───────────────────────────────────────────────────────

  Widget _buildSummary(bool isDark) {
    return Obx(() {
      return YouthSummaryCards(
        isDark: isDark,
        stats: [
          YouthStatData(
            title: 'Total Yuvan',
            count: controller.totalYouth,
            icon: Icons.groups_rounded,
            accent: AppThemeData.primary50,
          ),
          YouthStatData(
            title: 'Regular',
            count: controller.regularCount,
            icon: Icons.check_circle_rounded,
            accent: AppThemeData.success500,
          ),
          YouthStatData(
            title: 'UnRegular',
            count: controller.unRegularCount,
            icon: Icons.schedule_rounded,
            accent: AppThemeData.secondary4,
          ),
          YouthStatData(
            title: 'NEW',
            count: controller.newCount,
            icon: Icons.star_rounded,
            accent: AppThemeData.neonBlue,
          ),
          YouthStatData(
            title: 'Not Come',
            count: controller.notComeCount,
            icon: Icons.cancel_rounded,
            accent: AppThemeData.danger400,
          ),
          YouthStatData(
            title: 'Not Available',
            count: controller.notAvailableCount,
            icon: Icons.block_rounded,
            accent: AppThemeData.neonPurple,
          ),
        ],
      );
    });
  }

  // ── Toolbar ───────────────────────────────────────────────────────

  Widget _buildToolbar(BuildContext context, bool isDark, bool isMobile) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final inRow = width >= 1060;

        return Obx(() {
          final search = _buildSearchBar(isDark);
          final dropdowns = [
            YouthStatusFilterDropdown(controller: controller, isDark: isDark),
            spaceW(width: 12),
            _buildDropdown<String>(
              isDark: isDark,
              value: controller.sortField.value,
              items: YouthManagementController.sortFields,
              width: 175,
              leadingIcon: Icons.sort_rounded,
              leadingColor: AppThemeData.neonBlue,
              onChanged: controller.setSortField,
            ),
            spaceW(width: 12),
            _buildDropdown<String>(
              isDark: isDark,
              value: controller.sortAscending.value
                  ? 'Ascending'
                  : 'Descending',
              items: const ['Ascending', 'Descending'],
              width: 150,
              leadingIcon: Icons.swap_vert_rounded,
              leadingColor: AppThemeData.primary50,
              onChanged: (v) => controller.setSortAscending(v == 'Ascending'),
            ),
          ];

          final ageCheckbox = _buildCheckbox(
            isDark: isDark,
            checked: controller.onlyAge16To30.value,
            label: 'Only Age 16 - 30',
            onTap: () =>
                controller.setOnlyAge16To30(!controller.onlyAge16To30.value),
          );
          final groupCheckbox = _buildCheckbox(
            isDark: isDark,
            checked: controller.groupByAddress.value,
            label: 'Group by Address',
            onTap: () =>
                controller.setGroupByAddress(!controller.groupByAddress.value),
          );

          if (inRow) {
            return Row(
              children: [
                Expanded(child: search),
                spaceW(width: 12),
                ...dropdowns,
                const Spacer(),
                ageCheckbox,
                spaceW(width: 8),
                groupCheckbox,
              ],
            );
          }

          return Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(width: width >= 640 ? 340 : width, child: search),
              ...dropdowns,
              ageCheckbox,
              groupCheckbox,
            ],
          );
        });
      },
    );
  }

  Widget _buildSearchBar(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.primaryBlack : AppThemeData.primaryWhite,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: isDark ? AppThemeData.grey8 : AppThemeData.grey3,
          width: 0.5,
        ),
      ),
      child: TextField(
        controller: controller.searchController,
        style: TextStyle(
          fontFamily: FontFamily.medium,
          fontSize: 14,
          color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
        ),
        decoration: InputDecoration(
          hintText: 'Search yuvan name, mobile or address...',
          hintStyle: TextStyle(
            fontFamily: FontFamily.regular,
            fontSize: 14,
            color: isDark ? AppThemeData.grey6 : AppThemeData.grey5,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppThemeData.primary50.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.search_rounded,
              color: AppThemeData.primary50,
              size: 20,
            ),
          ),
          suffixIcon: controller.searchQuery.value.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear',
                  onPressed: controller.clearSearch,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                  ),
                ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required bool isDark,
    required T value,
    required List<T> items,
    required double width,
    required IconData leadingIcon,
    required Color leadingColor,
    required ValueChanged<T> onChanged,
  }) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isDark ? AppThemeData.primaryBlack : AppThemeData.primaryWhite,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: isDark ? AppThemeData.grey8 : AppThemeData.grey3,
            width: 0.5,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            dropdownColor: isDark
                ? AppThemeData.surfaceElevated
                : AppThemeData.primaryWhite,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppThemeData.primary50,
              size: 18,
            ),
            style: TextStyle(
              fontFamily: FontFamily.medium,
              fontSize: 13.5,
              color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
            ),
            items: items.map((item) {
              return DropdownMenuItem<T>(
                value: item,
                child: Row(
                  children: [
                    Icon(leadingIcon, size: 16, color: leadingColor),
                    spaceW(width: 8),
                    Expanded(
                      child: TextCustom(
                        title: '$item',
                        fontSize: 13.5,
                        fontFamily: FontFamily.medium,
                        color: isDark
                            ? AppThemeData.grey1
                            : AppThemeData.grey10,
                        maxLine: 1,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: (newValue) {
              if (newValue != null) onChanged(newValue);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCheckbox({
    required bool isDark,
    required bool checked,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: checked ? AppThemeData.primary50 : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: checked
                        ? AppThemeData.primary50
                        : (isDark ? AppThemeData.grey6 : AppThemeData.grey4),
                    width: 1.5,
                  ),
                ),
                child: checked
                    ? Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: AppThemeData.primaryWhite,
                      )
                    : null,
              ),
              spaceW(width: 10),
              TextCustom(
                title: label,
                fontSize: 14,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Total footer ──────────────────────────────────────────────────

  Widget _buildTotalFooter(bool isDark) {
    return Obx(() {
      final count = controller.filteredYouths.length;
      final filtered = controller.hasActiveFilters;
      final label = filtered
          ? 'Total Filter Yuvan: $count'
          : 'Total Yuvan: $count';
      final statusLabel = filtered ? 'Showing Filtered' : 'Showing All';

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? AppThemeData.surfaceElevated
              : AppThemeData.primaryWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppThemeData.surfaceBorder : AppThemeData.grey3,
            width: 0.6,
          ),
          boxShadow: [
            BoxShadow(
              color: AppThemeData.primaryBlack.withValues(
                alpha: isDark ? 0.2 : 0.05,
              ),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppThemeData.primary50.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                Icons.summarize_rounded,
                size: 16,
                color: AppThemeData.primary50,
              ),
            ),
            spaceW(width: 11),
            TextCustom(
              title: label,
              fontSize: 14,
              fontFamily: FontFamily.bold,
              color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: isDark ? AppThemeData.grey7 : AppThemeData.grey3,
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: filtered
                          ? AppThemeData.neonOrange
                          : AppThemeData.success500,
                      shape: BoxShape.circle,
                    ),
                  ),
                  spaceW(width: 7),
                  TextCustom(
                    title: statusLabel,
                    fontSize: 12.5,
                    fontFamily: FontFamily.semiBold,
                    color: isDark ? AppThemeData.grey3 : AppThemeData.grey7,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Body scroll area with an always-visible scrollbar. The pinned footer
/// lives outside (Scaffold.bottomNavigationBar) so it never scrolls.
class _ScrollArea extends StatefulWidget {
  const _ScrollArea({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  State<_ScrollArea> createState() => _ScrollAreaState();
}

class _ScrollAreaState extends State<_ScrollArea> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _controller,
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}
