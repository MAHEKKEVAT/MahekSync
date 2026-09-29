import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_status_pill.dart';

class YouthDetailsDialog extends StatelessWidget {
  final YouthModel youth;
  final bool isDark;

  const YouthDetailsDialog({
    super.key,
    required this.youth,
    required this.isDark,
  });

  String get _name {
    final name = youth.name?.trim() ?? '';
    return name.isEmpty ? 'Not Available' : name;
  }

  String get _mobile {
    final mobile = youth.mobileNumber?.trim() ?? '';
    return mobile.isEmpty ? 'Not Available' : mobile;
  }

  String get _birthdate => youth.birthDate == null
      ? 'Not Available'
      : DateFormat('dd/MM/yyyy').format(youth.birthDate!);

  String? get _birthdateLong => youth.birthDate == null
      ? null
      : DateFormat('d MMMM yyyy').format(youth.birthDate!);

  String get _age =>
      youth.birthDate == null ? 'Not Available' : youth.formattedAge;

  DateTime? get _addedOn => youth.createdAt?.toDate();

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmall = screenWidth < 520;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: screenWidth >= 820 ? 760 : screenWidth * 0.94,
        constraints: BoxConstraints(maxHeight: screenHeight * 0.9),
        padding: EdgeInsets.all(isSmall ? 18 : 24),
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
              _buildHeader(context, isSmall),
              spaceH(height: 18),
              _buildProfile(isSmall),
              spaceH(height: 20),
              _buildBasicInformation(),
              spaceH(height: 16),
              _buildNotesCard(),
              spaceH(height: 20),
              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context, bool isSmall) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppThemeData.primary50.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.visibility_outlined,
            size: 21,
            color: AppThemeData.primary50,
          ),
        ),
        spaceW(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextCustom(
                title: 'View Youth',
                fontSize: isSmall ? 15 : 17,
                fontFamily: FontFamily.bold,
                color:
                    isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
              ),
              spaceH(height: 3),
              TextCustom(
                title: 'View complete information of this youth',
                fontSize: isSmall ? 11.5 : 13,
                fontFamily: FontFamily.regular,
                color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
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
    );
  }

  // ── Profile ───────────────────────────────────────────────────────

  Widget _buildProfile(bool isSmall) {
    final avatarSize = isSmall ? 96.0 : 130.0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(avatarSize / 2),
          child: Image.asset(
            'assets/images/orange_man.png',
            width: avatarSize,
            height: avatarSize,
            fit: BoxFit.cover,
          ),
        ),
        spaceW(width: isSmall ? 16 : 26),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextCustom(
                title: _name,
                fontSize: isSmall ? 20 : 26,
                fontFamily: FontFamily.bold,
                color: isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
                maxLine: 2,
              ),
              spaceH(height: 10),
              YouthStatusPill(status: youth.status, isDark: isDark),
            ],
          ),
        ),
      ],
    );
  }

  // ── Basic Information ─────────────────────────────────────────────

  Widget _buildBasicInformation() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconTile(Icons.badge_outlined),
              spaceW(width: 10),
              TextCustom(
                title: 'Basic Information',
                fontSize: 15,
                fontFamily: FontFamily.semiBold,
                color: isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
              ),
            ],
          ),
          spaceH(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 520;
              final cells = <Widget>[
                _infoCell(
                  icon: Icons.person_outline_rounded,
                  label: 'Youth Name',
                  value: _name,
                ),
                _infoCell(
                  icon: Icons.calendar_today_rounded,
                  label: 'BirthDate',
                  value: _birthdate,
                  sub: _birthdateLong,
                ),
                _infoCell(
                  icon: Icons.cake_outlined,
                  label: 'Youth Age',
                  value: _age,
                  sub: youth.birthDate == null ? null : '(As of today)',
                ),
                _statusCell(),
                _infoCell(
                  icon: Icons.call_outlined,
                  label: 'Mobile Number',
                  value: _mobile,
                ),
                _infoCell(
                  icon: Icons.event_available_outlined,
                  label: 'Added On',
                  value: _addedOn == null
                      ? 'Not Available'
                      : DateFormat('dd/MM/yyyy').format(_addedOn!),
                  sub: _addedOn == null
                      ? null
                      : DateFormat('d MMMM yyyy').format(_addedOn!),
                ),
              ];

              if (!twoColumns) {
                return Column(
                  children: [
                    for (int i = 0; i < cells.length; i++) ...[
                      if (i > 0) spaceH(height: 12),
                      cells[i],
                    ],
                  ],
                );
              }

              return Column(
                children: [
                  for (int i = 0; i < cells.length; i += 2) ...[
                    if (i > 0) spaceH(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cells[i]),
                        spaceW(width: 12),
                        if (i + 1 < cells.length)
                          Expanded(child: cells[i + 1]),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _infoCell({
    required IconData icon,
    required String label,
    required String value,
    String? sub,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: _cellDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _iconTile(icon),
          spaceW(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextCustom(
                  title: label,
                  fontSize: 11.5,
                  fontFamily: FontFamily.medium,
                  color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                ),
                spaceH(height: 4),
                TextCustom(
                  title: value,
                  fontSize: 14.5,
                  fontFamily: FontFamily.semiBold,
                  color: isDark
                      ? AppThemeData.primaryWhite
                      : AppThemeData.grey10,
                  maxLine: 1,
                ),
                if (sub != null) ...[
                  spaceH(height: 3),
                  TextCustom(
                    title: sub,
                    fontSize: 11.5,
                    fontFamily: FontFamily.regular,
                    color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                    maxLine: 1,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCell() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: _cellDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _iconTile(Icons.shield_outlined),
          spaceW(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextCustom(
                  title: 'Status',
                  fontSize: 11.5,
                  fontFamily: FontFamily.medium,
                  color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                ),
                spaceH(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: YouthStatusPill(status: youth.status, isDark: isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Additional Notes ──────────────────────────────────────────────

  Widget _buildNotesCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _cellDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _iconTile(Icons.sticky_note_2_outlined),
          spaceW(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextCustom(
                  title: 'Additional Notes',
                  fontSize: 11.5,
                  fontFamily: FontFamily.medium,
                  color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                ),
                spaceH(height: 4),
                TextCustom(
                  title: 'No additional notes available.',
                  fontSize: 14,
                  fontFamily: FontFamily.regular,
                  color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Footer ────────────────────────────────────────────────────────

  Widget _buildFooter(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        RoundShapeButton(
          title: 'Close',
          buttonColor: AppThemeData.primary50,
          buttonTextColor: AppThemeData.primaryWhite,
          borderColor: Colors.transparent,
          borderRadius: 12,
          height: 46,
          textSize: 14,
          onTap: () => Navigator.pop(context),
          titleWidget: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.close_rounded,
                size: 17,
                color: AppThemeData.primaryWhite,
              ),
              spaceW(width: 6),
              TextCustom(
                title: 'Close',
                fontSize: 14,
                fontFamily: FontFamily.semiBold,
                color: AppThemeData.primaryWhite,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Shared styles ─────────────────────────────────────────────────

  Widget _iconTile(IconData icon) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: AppThemeData.primary50.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 18, color: AppThemeData.primary50),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: isDark ? AppThemeData.grey8 : AppThemeData.grey3,
        width: 0.8,
      ),
    );
  }

  BoxDecoration _cellDecoration() {
    return BoxDecoration(
      color: isDark ? AppThemeData.grey8 : AppThemeData.primaryWhite,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isDark
            ? AppThemeData.grey7.withValues(alpha: 0.7)
            : AppThemeData.grey3,
        width: 0.7,
      ),
    );
  }
}
