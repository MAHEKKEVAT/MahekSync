import 'package:flutter/material.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_widget.dart';

class YouthStatData {
  final String title;
  final int count;
  final IconData icon;
  final Color accent;

  const YouthStatData({
    required this.title,
    required this.count,
    required this.icon,
    required this.accent,
  });
}

class YouthSummaryCards extends StatelessWidget {
  final List<YouthStatData> stats;
  final bool isDark;

  const YouthSummaryCards({
    super.key,
    required this.stats,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const gap = 12.0;

        if (width >= 1080) {
          return Row(
            children: [
              for (int i = 0; i < stats.length; i++) ...[
                Expanded(child: _YouthStatCard(data: stats[i], isDark: isDark)),
                if (i < stats.length - 1) spaceW(width: gap),
              ],
            ],
          );
        }

        final columns = width >= 680 ? 2 : 1;
        final cardWidth = (width - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final stat in stats)
              SizedBox(
                width: cardWidth,
                child: _YouthStatCard(data: stat, isDark: isDark),
              ),
          ],
        );
      },
    );
  }
}

class _YouthStatCard extends StatelessWidget {
  final YouthStatData data;
  final bool isDark;

  const _YouthStatCard({required this.data, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final accent = data.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark
            ? accent.withValues(alpha: 0.10)
            : accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.28 : 0.20),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(data.icon, size: 20, color: AppThemeData.primaryWhite),
          ),
          spaceW(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextCustom(
                  title: data.title,
                  fontSize: 13,
                  fontFamily: FontFamily.semiBold,
                  color: accent,
                  maxLine: 1,
                ),
                spaceH(height: 2),
                TextCustom(
                  title: '${data.count}',
                  fontSize: 24,
                  fontFamily: FontFamily.bold,
                  color: isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
