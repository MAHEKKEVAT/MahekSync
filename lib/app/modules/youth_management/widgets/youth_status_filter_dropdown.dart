import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';

/// Toolbar status filter: trigger styled like the other dropdowns, but
/// opens a multi-select checkbox popover that stays open while toggling
/// (table updates live; click outside or press Esc to close).
class YouthStatusFilterDropdown extends StatelessWidget {
  final YouthManagementController controller;
  final bool isDark;

  const YouthStatusFilterDropdown({
    super.key,
    required this.controller,
    required this.isDark,
  });

  /// All Statuses first, then real options, plus any selected statuses
  /// whose custom entry was deleted meanwhile.
  List<String> get _options {
    final options = [
      YouthManagementController.allStatus,
      ...controller.allStatusOptions,
    ];
    for (final selected in controller.statusFilter) {
      if (!options.contains(selected)) options.add(selected);
    }
    return options;
  }

  void _showMenu(BuildContext buttonContext) {
    final RenderBox box = buttonContext.findRenderObject() as RenderBox;
    final offset = box.localToGlobal(Offset.zero);
    final width = box.size.width < 250 ? 250.0 : box.size.width;

    showGeneralDialog<void>(
      context: buttonContext,
      barrierLabel: 'Status filter',
      barrierColor: Colors.black.withValues(alpha: 0.28),
      barrierDismissible: true,
      transitionDuration: const Duration(milliseconds: 170),
      pageBuilder: (_, __, ___) => Stack(
        children: [
          Positioned(
            left: offset.dx,
            top: offset.dy + box.size.height + 6,
            width: width,
            child: Material(
              type: MaterialType.transparency,
              child: _StatusFilterPanel(
                controller: controller,
                isDark: isDark,
                options: _options,
              ),
            ),
          ),
        ],
      ),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.05),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 165,
      child: Builder(
        builder: (buttonContext) => Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _showMenu(buttonContext),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppThemeData.primaryBlack
                    : AppThemeData.primaryWhite,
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
              child: Row(
                children: [
                  Icon(
                    Icons.filter_alt_rounded,
                    size: 16,
                    color: AppThemeData.neonPurple,
                  ),
                  spaceW(width: 8),
                  Expanded(
                    child: Obx(
                      () => TextCustom(
                        title: controller.statusFilterLabel,
                        fontSize: 13.5,
                        fontFamily: FontFamily.medium,
                        color:
                            isDark ? AppThemeData.grey1 : AppThemeData.grey10,
                        maxLine: 1,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppThemeData.primary50,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The open popover: toggles statuses without closing, live-applying.
class _StatusFilterPanel extends StatelessWidget {
  final YouthManagementController controller;
  final bool isDark;
  final List<String> options;

  const _StatusFilterPanel({
    required this.controller,
    required this.isDark,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    // One Obx around the whole panel so checkbox states rebuild on toggle.
    return Obx(
      () => Container(
        constraints: const BoxConstraints(maxHeight: 340),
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
              color: AppThemeData.primaryBlack
                  .withValues(alpha: isDark ? 0.4 : 0.12),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
              child: Row(
                children: [
                  TextCustom(
                    title: 'Filter by Status',
                    fontSize: 13,
                    fontFamily: FontFamily.bold,
                    color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
                  ),
                  const Spacer(),
                  if (controller.statusFilter.isNotEmpty)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: controller.clearStatusFilter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: TextCustom(
                          title: 'Clear',
                          fontSize: 12,
                          fontFamily: FontFamily.bold,
                          color: AppThemeData.neonOrange,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Divider(
              height: 1,
              thickness: 0.7,
              color: (isDark ? AppThemeData.grey8 : AppThemeData.grey3)
                  .withValues(alpha: 0.8),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final option in options) _optionRow(option),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionRow(String option) {
    final isAll = option == YouthManagementController.allStatus;
    return InkWell(
      onTap: () =>
          isAll ? controller.clearStatusFilter() : controller.toggleStatusFilter(option),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            Icon(
              isAll
                  ? Icons.filter_alt_rounded
                  : YouthStatus.iconOf(option),
              size: 16,
              color: isAll
                  ? AppThemeData.neonPurple
                  : YouthStatus.colorOf(option),
            ),
            spaceW(width: 9),
            Expanded(
              child: TextCustom(
                title: option,
                fontSize: 13.5,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
                maxLine: 1,
              ),
            ),
            spaceW(width: 10),
            _checkboxIndicator(
              checked: isAll
                  ? controller.statusFilter.isEmpty
                  : controller.statusFilter.contains(option),
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkboxIndicator({required bool checked}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 19,
      height: 19,
      decoration: BoxDecoration(
        color: checked ? AppThemeData.primary50 : Colors.transparent,
        borderRadius: BorderRadius.circular(5),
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
              size: 13,
              color: AppThemeData.primaryWhite,
            )
          : null,
    );
  }
}
