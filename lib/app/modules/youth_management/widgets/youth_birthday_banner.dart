import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';

/// Premium "birthday today" banner shown near the header controls.
///
/// Gradient pill with a pulsing cake badge and overlapping initials
/// avatars of today's birthday Yuvans. Appears briefly, hides, and
/// repeats on a cycle while at least one yuvan has a birthday today.
/// Tapping it opens the full Upcoming Birthdays dialog (same as the FAB).
class YouthBirthdayBanner extends StatefulWidget {
  final YouthManagementController controller;
  final bool isDark;

  /// Opens the Upcoming Birthdays dialog.
  final VoidCallback? onView;

  /// Full-width slim variant used inside the mobile header column.
  final bool compact;

  const YouthBirthdayBanner({
    super.key,
    required this.controller,
    required this.isDark,
    this.onView,
    this.compact = false,
  });

  @override
  State<YouthBirthdayBanner> createState() => _YouthBirthdayBannerState();
}

class _YouthBirthdayBannerState extends State<YouthBirthdayBanner>
    with TickerProviderStateMixin {
  static const Duration _visibleFor = Duration(seconds: 7);
  static const Duration _hiddenFor = Duration(seconds: 13);

  late final AnimationController _cycle;
  late final Animation<double> _fade;
  late final AnimationController _pulse;
  Timer? _timer;
  bool _shown = true;

  @override
  void initState() {
    super.initState();
    _cycle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: 1,
    );
    _fade = CurvedAnimation(parent: _cycle, curve: Curves.easeOutCubic);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      lowerBound: 0.94,
      upperBound: 1.1,
      value: 1,
    )..repeat(reverse: true);
    _scheduleNext();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cycle.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _scheduleNext() {
    _timer?.cancel();
    _timer = Timer(_shown ? _visibleFor : _hiddenFor, () {
      if (!mounted) return;
      setState(() => _shown = !_shown);
      if (_shown) {
        _cycle.forward();
      } else {
        _cycle.reverse();
      }
      _scheduleNext();
    });
  }

  String _message(List<YouthModel> today) {
    if (today.length == 1) {
      final name = (today.first.name ?? '').trim();
      final label = name.isEmpty ? 'A Yuvan' : name;
      return '$label is celebrating today! 🎉';
    }
    return '${today.length} Yuvans have birthdays today!';
  }

  /// Up to two letters from the yuvan's name (e.g. "MAHEK JAG..." → 'MJ').
  String _initials(YouthModel youth) {
    final words = (youth.name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }
    return (words[0].substring(0, 1) + words[1].substring(0, 1))
        .toUpperCase();
  }

  static final List<Color> _avatarColors = [
    AppThemeData.neonOrange,
    AppThemeData.primary50,
    AppThemeData.neonPurple,
    AppThemeData.neonBlue,
  ];

  Widget _cakeBadge(bool isDark) {
    return ScaleTransition(
      scale: _pulse,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppThemeData.neonOrange,
              AppThemeData.neonOrange.withValues(alpha: 0.75),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppThemeData.neonOrange.withValues(alpha: 0.45),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          Icons.cake_rounded,
          size: 16,
          color: AppThemeData.primaryWhite,
        ),
      ),
    );
  }

  Widget _avatars(List<YouthModel> today) {
    final isDark = widget.isDark;
    final shown = today.take(3).toList();
    final extra = today.length - shown.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < shown.length; i++)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 25,
                  height: 25,
                  decoration: BoxDecoration(
                    color: _avatarColors[i % _avatarColors.length],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark
                          ? AppThemeData.surfaceElevated
                          : AppThemeData.primaryWhite,
                      width: 1.6,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: TextCustom(
                    title: _initials(shown[i]),
                    fontSize: 9.5,
                    fontFamily: FontFamily.bold,
                    color: AppThemeData.primaryWhite,
                  ),
                ),
                if (i == shown.length - 1 && extra > 0)
                  Positioned(
                    right: -7,
                    bottom: -3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppThemeData.neonOrange,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark
                              ? AppThemeData.surfaceElevated
                              : AppThemeData.primaryWhite,
                          width: 1.2,
                        ),
                      ),
                      child: TextCustom(
                        title: '+$extra',
                        fontSize: 8.5,
                        fontFamily: FontFamily.bold,
                        color: AppThemeData.primaryWhite,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return Obx(() {
      final today = widget.controller.todayBirthdays;
      if (today.isEmpty) return const SizedBox.shrink();

      final card = InkWell(
        onTap: widget.onView,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints:
              widget.compact ? null : const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppThemeData.neonOrange.withValues(alpha: isDark ? 0.20 : 0.13),
                AppThemeData.neonOrange.withValues(alpha: isDark ? 0.07 : 0.04),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppThemeData.neonOrange.withValues(alpha: 0.5),
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: AppThemeData.neonOrange.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: widget.compact ? MainAxisSize.max : MainAxisSize.min,
            children: [
              _cakeBadge(isDark),
              if (today.isNotEmpty) ...[
                spaceW(width: 10),
                _avatars(today),
              ],
              spaceW(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextCustom(
                      title: 'Birthday Today!',
                      fontSize: 11,
                      fontFamily: FontFamily.bold,
                      color: AppThemeData.textNeonOrange,
                    ),
                    spaceH(height: 2),
                    TextCustom(
                      title: _message(today),
                      fontSize: 12,
                      fontFamily: FontFamily.medium,
                      color: isDark ? AppThemeData.grey2 : AppThemeData.grey9,
                      maxLine: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              spaceW(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppThemeData.neonOrange.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextCustom(
                      title: 'View',
                      fontSize: 11,
                      fontFamily: FontFamily.bold,
                      color: AppThemeData.textNeonOrange,
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 15,
                      color: AppThemeData.textNeonOrange,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

      return FadeTransition(
        opacity: _fade,
        child: widget.compact
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  card,
                  spaceH(height: 10),
                ],
              )
            : card,
      );
    });
  }
}
