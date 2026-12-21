import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';

/// Every birthday in the current month, nearest date first, with the age
/// the yuvan turns and a dynamic days-remaining countdown.
class YouthBirthdayDialog extends StatelessWidget {
  final YouthManagementController controller;
  final bool isDark;

  const YouthBirthdayDialog({
    super.key,
    required this.controller,
    required this.isDark,
  });

  /// Age the yuvan turns at this year's birthday.
  String _ageTheyTurn(YouthModel youth) {
    final birthDate = youth.birthDate!;
    final now = DateTime.now();
    final birthdayThisYear = DateTime(now.year, birthDate.month, birthDate.day);
    return '${YouthModel.calculateAge(birthDate, on: birthdayThisYear)} Years';
  }

  /// 'Today 🎉' / '1 Day Remaining' / 'N Days Remaining' / 'Celebrated'.
  String _daysLabel(YouthModel youth) {
    final birthDate = youth.birthDate!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final birthdayThisYear = DateTime(now.year, birthDate.month, birthDate.day);
    final diff = birthdayThisYear.difference(today).inDays;
    if (diff == 0) return 'Today 🎉';
    if (diff == 1) return '1 Day Remaining';
    if (diff > 1) return '$diff Days Remaining';
    return 'Celebrated';
  }

  bool _isToday(YouthModel youth) {
    final now = DateTime.now();
    return youth.birthDate!.month == now.month &&
        youth.birthDate!.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final now = DateTime.now();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: screenWidth >= 520 ? 470 : screenWidth * 0.94,
        constraints: BoxConstraints(maxHeight: screenHeight * 0.9),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color:
              isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppThemeData.surfaceBorder : AppThemeData.grey3,
            width: 0.6,
          ),
          boxShadow: [
            BoxShadow(
              color: AppThemeData.primaryBlack
                  .withValues(alpha: isDark ? 0.4 : 0.12),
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
                      color: AppThemeData.neonOrange.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.cake_rounded,
                      size: 20,
                      color: AppThemeData.neonOrange,
                    ),
                  ),
                  spaceW(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextCustom(
                          title: 'Upcoming Birthdays',
                          fontSize: 17,
                          fontFamily: FontFamily.bold,
                          color: isDark
                              ? AppThemeData.primaryWhite
                              : AppThemeData.grey10,
                        ),
                        spaceH(height: 2),
                        TextCustom(
                          title: 'Birthdays in ${DateFormat('MMMM yyyy').format(now)}',
                          fontSize: 12,
                          fontFamily: FontFamily.regular,
                          color:
                              isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                          maxLine: 1,
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color:
                            isDark ? AppThemeData.grey9 : AppThemeData.grey2,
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
              spaceH(height: 18),
              Obx(() {
                final birthdays = controller.monthBirthdays;
                if (birthdays.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    decoration: BoxDecoration(
                      color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color:
                            isDark ? AppThemeData.grey8 : AppThemeData.grey3,
                        width: 0.7,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.cake_outlined,
                          size: 34,
                          color: isDark ? AppThemeData.grey6 : AppThemeData.grey5,
                        ),
                        spaceH(height: 10),
                        TextCustom(
                          title: 'No birthdays this month',
                          fontSize: 14,
                          fontFamily: FontFamily.medium,
                          color:
                              isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final youth in birthdays) ...[
                      if (youth != birthdays.first) spaceH(height: 8),
                      _birthdayRow(isDark, youth),
                    ],
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _birthdayRow(bool isDark, YouthModel youth) {
    final name = (youth.name ?? '').trim();
    final label = name.isEmpty ? 'Not Available' : name;
    final date = DateFormat('d MMMM').format(youth.birthDate!);
    final days = _daysLabel(youth);
    final today = _isToday(youth);
    final celebrated = days == 'Celebrated';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: today
              ? AppThemeData.neonOrange.withValues(alpha: 0.55)
              : (isDark ? AppThemeData.grey8 : AppThemeData.grey3)
                  .withValues(alpha: 0.85),
          width: today ? 1.0 : 0.7,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppThemeData.neonOrange.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cake_rounded,
              size: 18,
              color: AppThemeData.neonOrange,
            ),
          ),
          spaceW(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextCustom(
                  title: label,
                  fontSize: 14.5,
                  fontFamily: FontFamily.bold,
                  color: isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
                  maxLine: 1,
                ),
                spaceH(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _metaChip(isDark, date, AppThemeData.grey6),
                    _dot(isDark),
                    _metaChip(
                      isDark,
                      _ageTheyTurn(youth),
                      AppThemeData.grey6,
                    ),
                    _dot(isDark),
                    _metaChip(
                      isDark,
                      days,
                      celebrated
                          ? AppThemeData.success500
                          : (today
                              ? AppThemeData.neonOrange
                              : AppThemeData.primary50),
                      bold: today,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaChip(
    bool isDark,
    String text,
    Color color, {
    bool bold = false,
  }) {
    return TextCustom(
      title: text,
      fontSize: 12,
      fontFamily: bold ? FontFamily.bold : FontFamily.medium,
      color: color,
      maxLine: 1,
    );
  }

  Widget _dot(bool isDark) {
    return Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.grey6 : AppThemeData.grey5,
        shape: BoxShape.circle,
      ),
    );
  }
}
