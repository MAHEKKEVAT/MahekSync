import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../constant/toast_service.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/font_family.dart';

class PanCopyField extends StatefulWidget {
  const PanCopyField({super.key, required this.label, required this.value});
  final String label, value;

  @override
  State<PanCopyField> createState() => _PanCopyFieldState();
}

class _PanCopyFieldState extends State<PanCopyField> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.value));
      if (mounted) {
        setState(() => _copied = true);
        _resetTimer?.cancel();
        _resetTimer = Timer(const Duration(seconds: 2), () {
          if (mounted) setState(() => _copied = false);
        });
      }
      ToastService().showSuccessToast("Copied Successfully");
    } catch (_) {
      ToastService().showErrorToast(
        'Could not copy. Check clipboard permissions.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final empty = widget.value.isEmpty;
    final iconColor = empty
        ? theme.disabledColor
        : _copied
        ? AppThemeData.success300
        : AppThemeData.primary300;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : AppThemeData.grey2.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _copied
              ? AppThemeData.success300.withValues(alpha: 0.45)
              : theme.dividerColor.withValues(alpha: isDark ? 0.14 : 0.18),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13.5,
                    color: theme.textTheme.bodySmall?.color?.withValues(
                      alpha: 0.72,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  empty ? '—' : widget.value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.medium,
                    fontSize: 16,
                    color: empty
                        ? theme.disabledColor
                        : theme.textTheme.bodyLarge?.color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Copy ${widget.label}',
            onPressed: empty ? null : _copy,
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(
              backgroundColor: empty
                  ? Colors.transparent
                  : iconColor.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: _copied
                ? Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: AppThemeData.success300,
                  )
                : SvgPicture.asset(
                    'assets/icons/ic_pan_copy.svg',
                    width: 18,
                    height: 18,
                    colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                  ),
          ),
        ],
      ),
    );
  }
}
