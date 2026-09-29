import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/mahek_loader.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_status_pill.dart';

class YouthTable extends StatelessWidget {
  final YouthManagementController controller;
  final bool isDark;
  final void Function(YouthModel youth) onView;
  final void Function(YouthModel youth) onEdit;

  const YouthTable({
    super.key,
    required this.controller,
    required this.isDark,
    required this.onView,
    required this.onEdit,
  });

  static const double _minTableWidth = 1020;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppThemeData.surfaceBorder : AppThemeData.grey3,
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppThemeData.primaryBlack.withValues(
                alpha: isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(builder: (context, constraints) {
        final double availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : _minTableWidth;
        final double tableWidth =
            availableWidth > _minTableWidth ? availableWidth : _minTableWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Obx(() {
            if (controller.isLoading.value) {
              return SizedBox(
                height: 260,
                child: Center(
                child: MahekLoader(
                  size: 130,
                  showBranding: false,
                ),
                ),
              );
            }

            if (controller.filteredYouths.isEmpty) {
              return _buildEmptyState();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                for (int i = 0;
                    i < controller.filteredYouths.length;
                    i++)
                  _buildRow(controller.filteredYouths[i], i),
              ],
            );
            }),
          ),
        );
      })
    );
  }

  // ── Header ────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      height: 50,
      color: AppThemeData.primary50,
      child: Row(
        children: [
          _headerCell('No', width: 64, alignment: Alignment.center),
          _headerCell('Youth Name', field: 'Youth Name'),
          _headerCell('Youth Age', field: 'Youth Age', width: 120),
          _headerCell('Mobile Number', field: 'Mobile Number', width: 150),
          _headerCell('Status', field: 'Status', width: 170),
          _headerCell('BirthDate', field: 'BirthDate', width: 160),
          _headerCell(
            'Action',
            width: 160,
            alignment: Alignment.center,
            divider: false,
          ),
        ],
      ),
    );
  }

  /// Vertical separator drawn on the right edge of a column cell.
  Widget _vDivider(Widget child) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: (isDark ? AppThemeData.grey8 : AppThemeData.grey3)
                .withValues(alpha: 0.7),
            width: 0.6,
          ),
        ),
      ),
      child: child,
    );
  }

  Widget _headerCell(
    String label, {
    String? field,
    double? width,
    Alignment alignment = Alignment.centerLeft,
    bool divider = true,
  }) {
    final isActive = field != null && controller.sortField.value == field;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextCustom(
          title: label,
          fontSize: 13,
          fontFamily: FontFamily.semiBold,
          color: AppThemeData.primaryWhite,
        ),
        if (field != null) ...[
          spaceW(width: 5),
          Icon(
            isActive
                ? (controller.sortAscending.value
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded)
                : Icons.unfold_more_rounded,
            size: 14,
            color: AppThemeData.primaryWhite
                .withValues(alpha: isActive ? 1 : 0.6),
          ),
        ],
      ],
    );

    final inner = InkWell(
      onTap: field == null ? null : () => controller.sortByHeader(field),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Align(alignment: alignment, child: content),
      ),
    );

    final cell = divider ? _vDivider(inner) : inner;
    if (width != null) return SizedBox(width: width, child: cell);
    return Expanded(child: cell);
  }

  // ── Row ───────────────────────────────────────────────────────────

  Widget _buildRow(YouthModel youth, int index) {
    final bg = _rowBackground(youth.ageBand);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          bottom: BorderSide(
            color: (isDark ? AppThemeData.grey8 : AppThemeData.grey3)
                .withValues(alpha: 0.5),
            width: 0.6,
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: _vDivider(
              Center(
                child: TextCustom(
                  title: '${index + 1}',
                  fontSize: 13,
                  fontFamily: FontFamily.medium,
                  color: isDark ? AppThemeData.grey4 : AppThemeData.grey6,
                ),
              ),
            ),
          ),
          Expanded(
            child: _vDivider(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextCustom(
                  title: youth.name ?? '',
                  fontSize: 14,
                  fontFamily: FontFamily.medium,
                  color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
                  maxLine: 1,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 120,
            child: _vDivider(
              Center(
                child: TextCustom(
                  title: youth.formattedAge,
                  fontSize: 13,
                  fontFamily: FontFamily.medium,
                  color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 150,
            child: _vDivider(
              Center(
                child: TextCustom(
                  title: youth.formattedMobileNumber,
                  fontSize: 13,
                  fontFamily: FontFamily.medium,
                  color: isDark
                      ? (youth.mobileNumber ?? '').isEmpty
                          ? AppThemeData.grey5
                          : AppThemeData.grey2
                      : AppThemeData.grey9,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 170,
            child: _vDivider(Center(child: _buildStatusPill(youth.status))),
          ),
          SizedBox(
            width: 160,
            child: _vDivider(
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 13,
                    color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                  ),
                  spaceW(width: 6),
                  TextCustom(
                    title: youth.formattedBirthDate,
                    fontSize: 13,
                    fontFamily: FontFamily.medium,
                    color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 160,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _actionButton(
                  icon: Icons.visibility_outlined,
                  color: AppThemeData.neonPurple,
                  tooltip: 'View Youth',
                  onTap: () => onView(youth),
                ),
                spaceW(width: 8),
                _actionButton(
                  icon: Icons.edit_rounded,
                  color: AppThemeData.primary50,
                  tooltip: 'Edit Youth',
                  onTap: () => onEdit(youth),
                ),
                spaceW(width: 8),
                _actionButton(
                  icon: Icons.delete_rounded,
                  color: AppThemeData.danger400,
                  tooltip: 'Delete Youth',
                  onTap: () => controller.requestDeleteYouth(youth),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill(String? status) {
    return YouthStatusPill(status: status, isDark: isDark);
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: color.withValues(alpha: 0.30),
                width: 0.8,
              ),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }

  // ── Age band background ───────────────────────────────────────────

  Color _rowBackground(YouthAgeBand band) {
    switch (band) {
      case YouthAgeBand.below16:
        return isDark ? AppThemeData.grey9 : AppThemeData.grey2;
      case YouthAgeBand.between16And30:
        return isDark
            ? AppThemeData.success500.withValues(alpha: 0.08)
            : AppThemeData.success50;
      case YouthAgeBand.above30:
        return isDark
            ? AppThemeData.danger500.withValues(alpha: 0.08)
            : AppThemeData.danger50;
    }
  }

  // ── Empty state ───────────────────────────────────────────────────

  Widget _buildEmptyState() {
    final isFiltered = controller.searchQuery.value.isNotEmpty ||
        controller.statusFilter.value != YouthManagementController.allStatus ||
        controller.onlyAge16To30.value;

    return SizedBox(
      height: 300,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppThemeData.primary50.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFiltered ? Icons.search_off_rounded : Icons.groups_rounded,
                size: 34,
                color: AppThemeData.primary50,
              ),
            ),
            spaceH(height: 14),
            TextCustom(
              title: isFiltered ? 'No youth match your filters' : 'No youth added yet',
              fontSize: 15,
              fontFamily: FontFamily.semiBold,
              color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
            ),
            spaceH(height: 6),
            TextCustom(
              title: isFiltered
                  ? 'Try adjusting search, status or age filters'
                  : 'Tap + Add Youth to create the first record',
              fontSize: 13,
              fontFamily: FontFamily.regular,
              color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
            ),
          ],
        ),
      ),
    );
  }
}
