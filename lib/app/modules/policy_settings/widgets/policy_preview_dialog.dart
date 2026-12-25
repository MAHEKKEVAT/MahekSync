import 'package:flutter/material.dart';
import 'package:maheksync/app/utils/font_family.dart';

import '../utils/policy_text_utils.dart';

/// Shows a read-only, formatted preview of the text currently in the editor.
Future<void> showPolicyPreviewDialog(
  BuildContext context, {
  required String sectionTitle,
  required String text,
  required Color accent,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PolicyPreviewDialog(
      sectionTitle: sectionTitle,
      text: text,
      accent: accent,
    ),
  );
}

class _PolicyPreviewDialog extends StatelessWidget {
  const _PolicyPreviewDialog({
    required this.sectionTitle,
    required this.text,
    required this.accent,
  });

  final String sectionTitle;
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screen = MediaQuery.sizeOf(context);
    final compact = screen.width < 600;
    final surface = isDark ? const Color(0xFF1A1D24) : Colors.white;
    final primaryText = isDark
        ? const Color(0xFFF4F5F7)
        : const Color(0xFF20232B);
    final secondaryText = isDark
        ? const Color(0xFF9BA1AD)
        : const Color(0xFF777D89);
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 32,
        vertical: 24,
      ),
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: screen.height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 10, 16),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.visibility_outlined,
                      color: accent,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Preview',
                          style: TextStyle(
                            fontFamily: FontFamily.bold,
                            fontSize: 15,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sectionTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: FontFamily.regular,
                            fontSize: 11.5,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close preview',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: secondaryText),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: border),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  compact ? 18 : 30,
                  22,
                  compact ? 18 : 30,
                  26,
                ),
                child: PolicyPreview(
                  text: text,
                  accent: accent,
                  isDark: isDark,
                ),
              ),
            ),
            Divider(height: 1, color: border),
            Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 16 : 22,
                10,
                compact ? 6 : 12,
                10,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: secondaryText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This preview uses the text in the editor, including unsaved edits.',
                      style: TextStyle(
                        fontFamily: FontFamily.regular,
                        fontSize: 10.5,
                        height: 1.4,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: accent,
                      textStyle: const TextStyle(
                        fontFamily: FontFamily.semiBold,
                        fontSize: 12,
                      ),
                    ),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders plain policy text as a readable document for the preview dialog.
class PolicyPreview extends StatelessWidget {
  const PolicyPreview({
    super.key,
    required this.text,
    required this.accent,
    required this.isDark,
  });

  final String text;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final primaryText = isDark
        ? const Color(0xFFF4F5F7)
        : const Color(0xFF20232B);
    final bodyText = isDark ? const Color(0xFFC3C8D1) : const Color(0xFF3E4350);
    final mutedText = isDark
        ? const Color(0xFF9BA1AD)
        : const Color(0xFF777D89);
    final blocks = parsePolicyBlocks(text);

    if (blocks.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 42),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.08 : 0.05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(
              Icons.article_outlined,
              size: 30,
              color: accent.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 12),
            Text(
              'Nothing to preview yet',
              style: TextStyle(
                fontFamily: FontFamily.semiBold,
                fontSize: 13,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Start typing in the editor to see a formatted preview here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FontFamily.regular,
                fontSize: 11.5,
                height: 1.5,
                color: mutedText,
              ),
            ),
          ],
        ),
      );
    }

    final children = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      final afterTitle = i > 0 && blocks[i - 1].type == PolicyBlockType.title;

      switch (block.type) {
        case PolicyBlockType.title:
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                block.text,
                style: TextStyle(
                  fontFamily: FontFamily.bold,
                  fontSize: 24,
                  height: 1.2,
                  letterSpacing: -0.4,
                  color: primaryText,
                ),
              ),
            ),
          );
        case PolicyBlockType.meta:
          children.add(
            Padding(
              padding: EdgeInsets.only(top: afterTitle ? 8 : 4, bottom: 10),
              child: Row(
                children: [
                  Icon(Icons.update_rounded, size: 15, color: mutedText),
                  const SizedBox(width: 6),
                  Flexible(
                    child: SelectableText(
                      block.text,
                      style: TextStyle(
                        fontFamily: FontFamily.regular,
                        fontSize: 11.5,
                        color: mutedText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        case PolicyBlockType.heading:
          children.add(
            Padding(
              padding: EdgeInsets.only(top: afterTitle ? 14 : 22, bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (block.number != null) ...[
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        block.number!.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontFamily: FontFamily.bold,
                          fontSize: 10,
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: SelectableText(
                      block.text,
                      style: TextStyle(
                        fontFamily: FontFamily.semiBold,
                        fontSize: 15,
                        height: 1.4,
                        color: primaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        case PolicyBlockType.bullet:
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 7, left: 4),
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: SelectableText(
                      block.text,
                      style: TextStyle(
                        fontFamily: FontFamily.regular,
                        fontSize: 13.5,
                        height: 1.65,
                        color: bodyText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        case PolicyBlockType.paragraph:
          children.add(
            Padding(
              padding: EdgeInsets.only(top: afterTitle ? 10 : 0, bottom: 8),
              child: SelectableText(
                block.text,
                style: TextStyle(
                  fontFamily: FontFamily.regular,
                  fontSize: 13.5,
                  height: 1.7,
                  color: bodyText,
                ),
              ),
            ),
          );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
