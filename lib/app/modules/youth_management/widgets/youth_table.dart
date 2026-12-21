import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/constant/show_toast.dart';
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

  static const double _minTableWidth = 1060;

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
                ..._buildRows(context),
              ],
            );
            }),
          ),
        );
      })
    );
  }

  // ── Rows (flat or grouped by address) ─────────────────────────────

  List<Widget> _buildRows(BuildContext context) {
    final youths = controller.filteredYouths;

    if (!controller.groupByAddress.value) {
      return [
        for (int i = 0; i < youths.length; i++) _buildRow(context, youths[i], i),
      ];
    }

    // One shared header on top; per-address section rows; continuous No.
    final widgets = <Widget>[];
    int index = 0;
    final groups = controller.groupYouthsByAddress(youths);
    for (int g = 0; g < groups.length; g++) {
      final group = groups[g];
      widgets.add(_buildGroupHeader(group.key, group.value.length));
      for (final youth in group.value) {
        widgets.add(_buildRow(context, youth, index++));
      }
      // Visible breathing room between address groups (not after the last).
      if (g < groups.length - 1) {
        widgets.add(const SizedBox(height: 14));
      }
    }
    return widgets;
  }

  Widget _buildGroupHeader(String address, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isDark
            ? AppThemeData.primary50.withValues(alpha: 0.10)
            : AppThemeData.primary50.withValues(alpha: 0.12),
        border: Border(
          bottom: BorderSide(
            color: (isDark ? AppThemeData.grey8 : AppThemeData.grey3)
                .withValues(alpha: 0.7),
            width: 0.6,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.location_on_rounded,
            size: 16,
            color: AppThemeData.primary50,
          ),
          spaceW(width: 8),
          Expanded(
            child: TextCustom(
              title: address,
              fontSize: 16,
              fontFamily: FontFamily.bold,
              color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
              maxLine: 1,
            ),
          ),
          spaceW(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: AppThemeData.primary50.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextCustom(
              title: '$count',
              fontSize: 13,
              fontFamily: FontFamily.bold,
              color: AppThemeData.primary50,
            ),
          ),
        ],
      ),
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
          _headerCell('Yuvan Name', field: 'Yuvan Name'),
          _headerCell('Yuvan Age', field: 'Yuvan Age', width: 160),
          _headerCell('Mobile Number', field: 'Mobile Number', width: 172),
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
    // FittedBox guards against any future font/label growth: headers scale
    // down instead of overflowing their fixed-width cell.
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextCustom(
            title: label,
            fontSize: 16,
            fontFamily: FontFamily.bold,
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
      ),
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

  Widget _buildRow(BuildContext context, YouthModel youth, int index) {
    final bg = _rowBackground(youth.ageBand);
    final pinned = youth.isPinned;
    // Pinned rows render bold across every value cell.
    final nameFont = pinned ? FontFamily.bold : FontFamily.medium;
    final valueFont = pinned ? FontFamily.bold : FontFamily.medium;
    final number = (youth.mobileNumber ?? '').trim();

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
                  fontFamily: valueFont,
                  color: isDark ? AppThemeData.grey4 : AppThemeData.grey6,
                ),
              ),
            ),
          ),
          Expanded(
            child: _vDivider(
              GestureDetector(
                // Desktop/web: left-click opens the View + Pin menu.
                // Right-click keeps working too; the browser's own context
                // menu is suppressed globally in web/index.html.
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) =>
                    _showRowMenu(context, details, youth),
                onSecondaryTapDown: (details) =>
                    _showRowMenu(context, details, youth),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextCustom(
                    title: youth.name ?? '',
                    fontSize: 14,
                    fontFamily: nameFont,
                    color:
                        isDark ? AppThemeData.grey1 : AppThemeData.grey10,
                    maxLine: 1,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 160,
            child: _vDivider(
              Center(
                child: TextCustom(
                  title: youth.formattedAge,
                  fontSize: 13,
                  fontFamily: valueFont,
                  color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 172,
            child: _vDivider(
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextCustom(
                      title: youth.formattedMobileNumber,
                      fontSize: 13,
                      fontFamily: valueFont,
                      color: isDark
                          ? (youth.mobileNumber ?? '').isEmpty
                              ? AppThemeData.grey5
                              : AppThemeData.grey2
                          : AppThemeData.grey9,
                    ),
                    if (number.isNotEmpty) ...[
                      spaceW(width: 6),
                      Tooltip(
                        message: 'Copy number',
                        child: InkWell(
                          onTap: () => _copyMobile(number),
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              Icons.copy_rounded,
                              size: 14,
                              color: isDark
                                  ? AppThemeData.grey5
                                  : AppThemeData.grey6,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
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
                    fontFamily: valueFont,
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
                  tooltip: 'View Yuvan',
                  onTap: () => onView(youth),
                ),
                spaceW(width: 8),
                _actionButton(
                  icon: Icons.edit_rounded,
                  color: AppThemeData.primary50,
                  tooltip: 'Edit Yuvan',
                  onTap: () => onEdit(youth),
                ),
                spaceW(width: 8),
                _actionButton(
                  icon: Icons.delete_rounded,
                  color: AppThemeData.danger400,
                  tooltip: 'Delete Yuvan',
                  onTap: () => controller.requestDeleteYouth(youth),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRowMenu(
    BuildContext context,
    TapDownDetails details,
    YouthModel youth,
  ) {
    final size = MediaQuery.sizeOf(context);
    final pos = details.globalPosition;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        pos.dx,
        pos.dy,
        size.width - pos.dx,
        size.height - pos.dy,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
      elevation: 8,
      items: [
        PopupMenuItem<String>(
          value: 'view',
          height: 42,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.visibility_outlined,
                size: 16,
                color: AppThemeData.neonPurple,
              ),
              spaceW(width: 10),
              TextCustom(
                title: 'View',
                fontSize: 13.5,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'pin',
          height: 42,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.push_pin_rounded,
                size: 16,
                color: youth.isPinned
                    ? AppThemeData.grey5
                    : AppThemeData.primary50,
              ),
              spaceW(width: 10),
              TextCustom(
                title: youth.isPinned ? 'Unpin' : 'Pin',
                fontSize: 13.5,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
              ),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == 'view') {
        onView(youth);
      } else if (value == 'pin') {
        controller.togglePin(youth);
      }
    });
  }

  Future<void> _copyMobile(String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    ShowToastDialog.showSuccess('Mobile number copied');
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
        controller.statusFilter.isNotEmpty ||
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
              title: isFiltered
                  ? 'No yuvan match your filters'
                  : 'No yuvan added yet',
              fontSize: 15,
              fontFamily: FontFamily.semiBold,
              color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
            ),
            spaceH(height: 6),
            TextCustom(
              title: isFiltered
                  ? 'Try adjusting search, status or age filters'
                  : 'Tap + Add Yuvan to create the first record',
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
