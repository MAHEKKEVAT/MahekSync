import 'package:flutter/material.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';

class YouthExportDialog extends StatefulWidget {
  final YouthManagementController controller;
  final bool isDark;

  const YouthExportDialog({
    super.key,
    required this.controller,
    required this.isDark,
  });

  @override
  State<YouthExportDialog> createState() => _YouthExportDialogState();
}

class _YouthExportDialogState extends State<YouthExportDialog> {
  late final Map<String, bool> _columns;
  late bool _onlyAge16To30;

  @override
  void initState() {
    super.initState();
    _columns = {
      for (final key in YouthManagementController.pdfColumnLabels.keys)
        key: true,
    };
    _onlyAge16To30 = widget.controller.onlyAge16To30.value;
  }

  void _toggle(String key, bool? value) {
    setState(() => _columns[key] = value ?? false);
  }

  void _export() {
    if (!_columns.values.any((v) => v)) return;
    Navigator.pop(context);
    widget.controller.exportPdf(
      selectedColumns: Map<String, bool>.from(_columns),
      onlyAge16To30: _onlyAge16To30,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final width = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: width >= 520 ? 440 : width * 0.92,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppThemeData.surfaceBorder : AppThemeData.grey3,
            width: 0.6,
          ),
          boxShadow: [
            BoxShadow(
              color: AppThemeData.primaryBlack.withValues(alpha: isDark ? 0.4 : 0.12),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppThemeData.primary50.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.picture_as_pdf_rounded,
                    size: 20,
                    color: AppThemeData.primary50,
                  ),
                ),
                spaceW(width: 12),
                Expanded(
                  child: TextCustom(
                    title: 'Export PDF',
                    fontSize: 17,
                    fontFamily: FontFamily.bold,
                    color: isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: isDark ? AppThemeData.grey9 : AppThemeData.grey2,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: AppThemeData.grey6,
                    ),
                  ),
                ),
              ],
            ),
            spaceH(height: 6),
            TextCustom(
              title: 'Choose columns to include in the report',
              fontSize: 13,
              fontFamily: FontFamily.regular,
              color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
            ),
            spaceH(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? AppThemeData.grey8 : AppThemeData.grey3,
                  width: 0.6,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry
                      in YouthManagementController.pdfColumnLabels.entries)
                    _checkboxRow(
                      label: entry.value,
                      value: _columns[entry.key] ?? false,
                      onChanged: (v) => _toggle(entry.key, v),
                      isDark: isDark,
                    ),
                ],
              ),
            ),
            spaceH(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: AppThemeData.primary50.withValues(
                    alpha: isDark ? 0.08 : 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppThemeData.primary50.withValues(alpha: 0.20),
                  width: 0.8,
                ),
              ),
              child: _checkboxRow(
                label: 'Only Age 16 - 30',
                value: _onlyAge16To30,
                onChanged: (v) => setState(() => _onlyAge16To30 = v ?? false),
                isDark: isDark,
                accent: AppThemeData.primary50,
              ),
            ),
            spaceH(height: 20),
            Row(
              children: [
                Expanded(
                  child: RoundShapeButton(
                    title: 'Cancel',
                    buttonColor: Colors.transparent,
                    buttonTextColor:
                        isDark ? AppThemeData.grey3 : AppThemeData.grey7,
                    borderColor: isDark ? AppThemeData.grey7 : AppThemeData.grey4,
                    borderRadius: 12,
                    height: 48,
                    textSize: 14,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                spaceW(width: 12),
                Expanded(
                  child: RoundShapeButton(
                    title: 'Export',
                    buttonColor: AppThemeData.primary50,
                    buttonTextColor: AppThemeData.primaryWhite,
                    borderColor: Colors.transparent,
                    borderRadius: 12,
                    height: 48,
                    textSize: 14,
                    onTap: _columns.values.any((v) => v) ? _export : () {},
                    titleWidget: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 17,
                          color: AppThemeData.primaryWhite,
                        ),
                        spaceW(width: 6),
                        TextCustom(
                          title: 'Export',
                          fontSize: 14,
                          fontFamily: FontFamily.semiBold,
                          color: AppThemeData.primaryWhite,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkboxRow({
    required String label,
    required bool value,
    required ValueChanged<bool?> onChanged,
    required bool isDark,
    Color? accent,
  }) {
    final color = accent ?? AppThemeData.primary50;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: value ? color : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: value ? color : (isDark ? AppThemeData.grey6 : AppThemeData.grey4),
                    width: 1.5,
                  ),
                ),
                child: value
                    ? Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: AppThemeData.primaryWhite,
                      )
                    : null,
              ),
              spaceW(width: 12),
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
}
