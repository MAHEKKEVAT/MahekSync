import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_field_widget.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';

class YouthStatusDialog extends StatefulWidget {
  final YouthManagementController controller;
  final bool isDark;

  const YouthStatusDialog({
    super.key,
    required this.controller,
    required this.isDark,
  });

  @override
  State<YouthStatusDialog> createState() => _YouthStatusDialogState();
}

class _YouthStatusDialogState extends State<YouthStatusDialog> {
  final TextEditingController _nameController = TextEditingController();
  Color _selectedColor = AppThemeData.neonBlue;
  String? _error;
  bool _adding = false;

  static const List<Color> _palette = [
    AppThemeData.success500,
    AppThemeData.danger400,
    AppThemeData.pending300,
    AppThemeData.secondary4,
    AppThemeData.neonBlue,
    AppThemeData.neonPurple,
    AppThemeData.neonPink,
    AppThemeData.neonOrange,
    AppThemeData.neonTeal,
    AppThemeData.primary300,
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addStatus() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter status name');
      return;
    }
    final exists = widget.controller.allStatusOptions.any(
      (s) => s.toLowerCase() == name.toLowerCase(),
    );
    if (exists) {
      setState(() => _error = 'Status already exists');
      return;
    }

    setState(() {
      _adding = true;
      _error = null;
    });
    final ok =
        await widget.controller.addCustomStatus(name, _selectedColor);
    if (!mounted) return;
    setState(() => _adding = false);
    if (ok) {
      _nameController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final width = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: width >= 520 ? 470 : width * 0.94,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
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
        child: SingleChildScrollView(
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
                      color: AppThemeData.secondary4.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.label_rounded,
                      size: 20,
                      color: AppThemeData.secondary4,
                    ),
                  ),
                  spaceW(width: 12),
                  Expanded(
                    child: TextCustom(
                      title: 'Manage Statuses',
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
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppThemeData.grey6,
                      ),
                    ),
                  ),
                ],
              ),
              spaceH(height: 20),
              TextCustom(
                title: 'ADD STATUS',
                fontSize: 11,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
              ),
              spaceH(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFieldWidget(
                      title: '',
                      hintText: 'Enter status name',
                      controller: _nameController,
                      enabled: !_adding,
                    ),
                  ),
                  spaceW(width: 10),
                  RoundShapeButton(
                    title: _adding ? 'Adding...' : 'Add',
                    buttonColor: AppThemeData.secondary4,
                    buttonTextColor: AppThemeData.primaryWhite,
                    borderColor: Colors.transparent,
                    borderRadius: 12,
                    height: 48,
                    textSize: 14,
                    onTap: _adding ? () {} : _addStatus,
                  ),
                ],
              ),
              if (_error != null) ...[
                spaceH(height: 6),
                TextCustom(
                  title: _error!,
                  fontSize: 12,
                  fontFamily: FontFamily.medium,
                  color: AppThemeData.danger400,
                ),
              ],
              spaceH(height: 14),
              TextCustom(
                title: 'STATUS COLOR',
                fontSize: 11,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
              ),
              spaceH(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final color in _palette)
                    GestureDetector(
                      onTap: () => setState(() => _selectedColor = color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColor == color
                                ? (isDark
                                    ? AppThemeData.primaryWhite
                                    : AppThemeData.grey10)
                                : Colors.transparent,
                            width: 2.5,
                          ),
                          boxShadow: _selectedColor == color
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.45),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: _selectedColor == color
                            ? Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppThemeData.primaryWhite,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              spaceH(height: 20),
              TextCustom(
                title: 'ALL STATUSES',
                fontSize: 11,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
              ),
              spaceH(height: 10),
              Obx(() {
                final options = [
                  ...YouthStatus.values,
                  ...widget.controller.customStatuses.map((s) => s.name),
                ];
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final name in options)
                          _statusChip(
                            isDark: isDark,
                            name: name,
                            color: YouthStatus.colorOf(name),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip({
    required bool isDark,
    required String name,
    required Color color,
  }) {
    return SizedBox(
      width: 200,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.14 : 0.09),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.4),
            width: 0.9,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            spaceW(width: 8),
            Icon(YouthStatus.iconOf(name), size: 15, color: color),
            spaceW(width: 7),
            Expanded(
              child: TextCustom(
                title: name,
                fontSize: 13.5,
                fontFamily: FontFamily.semiBold,
                color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
                maxLine: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
