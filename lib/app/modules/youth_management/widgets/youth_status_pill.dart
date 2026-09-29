import 'package:flutter/material.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';

/// Shared status pill used by the youth table and the details popup so
/// status colors come from one place ([YouthStatus.colorOf]).
class YouthStatusPill extends StatelessWidget {
  final String? status;
  final bool isDark;

  const YouthStatusPill({
    super.key,
    required this.status,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final color = YouthStatus.colorOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(YouthStatus.iconOf(status), size: 14, color: color),
          spaceW(width: 6),
          TextCustom(
            title: YouthStatus.label(status),
            fontSize: 12.5,
            fontFamily: FontFamily.semiBold,
            color: color,
            maxLine: 1,
          ),
        ],
      ),
    );
  }
}
