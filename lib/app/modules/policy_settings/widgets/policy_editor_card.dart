import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/modules/policy_settings/controllers/policy_settings_controller.dart';
import 'package:maheksync/app/modules/policy_settings/models/policy_section.dart';
import 'package:maheksync/app/modules/policy_settings/utils/policy_text_utils.dart';
import 'package:maheksync/app/modules/policy_settings/widgets/policy_preview_dialog.dart';
import 'package:maheksync/app/utils/font_family.dart';

/// One collapsible policy document editor with formatting tools, live stats,
/// validation feedback and a formatted draft preview.
class PolicyEditorCard extends StatefulWidget {
  const PolicyEditorCard({
    super.key,
    required this.index,
    required this.section,
    required this.controller,
    required this.isDark,
    required this.surface,
    required this.primaryText,
    required this.secondaryText,
    required this.compact,
  });

  final int index;
  final PolicySection section;
  final PolicySettingsController controller;
  final bool isDark;
  final Color surface;
  final Color primaryText;
  final Color secondaryText;
  final bool compact;

  @override
  State<PolicyEditorCard> createState() => _PolicyEditorCardState();
}

class _PolicyEditorCardState extends State<PolicyEditorCard> {
  late final FocusNode _focusNode;

  PolicySettingsController get _controller => widget.controller;
  PolicySection get _section => widget.section;
  TextEditingController get _editor => _controller.editors[widget.index];

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(debugLabel: 'policy-editor-${widget.index}');
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _applyFormatting(
    TextEditingValue Function(TextEditingValue value) transform,
  ) {
    final updated = transform(_editor.value);
    if (updated.text == _editor.text &&
        updated.selection == _editor.selection) {
      return;
    }
    _editor.value = updated;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  Future<void> _openPreview(BuildContext context) async {
    await showPolicyPreviewDialog(
      context,
      sectionTitle: _section.title,
      text: _editor.text,
      accent: _section.accent,
    );
    if (mounted) _focusNode.requestFocus();
  }

  void _toggleExpanded() {
    final wasExpanded = _controller.isExpanded[widget.index];
    if (wasExpanded) _focusNode.unfocus();
    _controller.toggleSection(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final compact = widget.compact;
    final section = _section;
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);
    final editorSurface = isDark
        ? const Color(0xFF14171D)
        : const Color(0xFFF8F9FB);
    final errorColor = isDark
        ? const Color(0xFFFF9A8F)
        : const Color(0xFFD14343);
    final warningColor = const Color(0xFFE39A2D);

    return Obx(() {
      // Reactive subscription for text-derived state (counts, dirty flags).
      final _ = _controller.revision.value;
      final expanded = _controller.isExpanded[widget.index];
      final text = _editor.text;
      final wordCount = countWords(text);
      final characters = countCharacters(text);
      final minutes = readingMinutes(wordCount);
      final error = _controller.errorFor(widget.index);
      final dirty = _controller.isSectionDirty(widget.index);
      final hasContent = wordCount > 0;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: widget.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: expanded ? section.accent.withValues(alpha: 0.45) : border,
            width: expanded ? 1.2 : 1,
          ),
          boxShadow: expanded
              ? [
                  BoxShadow(
                    color: section.accent.withValues(
                      alpha: isDark ? 0.07 : 0.04,
                    ),
                    blurRadius: 20,
                    offset: const Offset(0, 7),
                  ),
                ]
              : const [],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _toggleExpanded,
                child: Padding(
                  padding: EdgeInsets.all(compact ? 14 : 17),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: section.accent.withValues(
                            alpha: isDark ? 0.16 : 0.09,
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          section.icon,
                          color: section.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    section.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: FontFamily.semiBold,
                                      fontSize: 13,
                                      color: widget.primaryText,
                                    ),
                                  ),
                                ),
                                if (dirty)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 7),
                                    child: Tooltip(
                                      message: 'Unsaved edits',
                                      child: Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: warningColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              section.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FontFamily.regular,
                                fontSize: 11,
                                height: 1.35,
                                color: widget.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!compact) ...[
                        Text(
                          hasContent
                              ? '$wordCount ${wordCount == 1 ? 'word' : 'words'}'
                              : 'Empty',
                          style: TextStyle(
                            fontFamily: FontFamily.regular,
                            fontSize: 10.5,
                            color: error != null
                                ? errorColor
                                : widget.secondaryText,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 21,
                          color: widget.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedCrossFade(
              alignment: Alignment.topCenter,
              firstChild: const SizedBox.shrink(),
              secondChild: ExcludeFocus(
                excluding: !expanded,
                child: IgnorePointer(
                  ignoring: !expanded,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 14 : 17,
                      0,
                      compact ? 14 : 17,
                      compact ? 14 : 17,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Material(
                          color: editorSurface,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: error != null
                                  ? errorColor.withValues(alpha: 0.55)
                                  : border,
                            ),
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                                child: Row(
                                  children: [
                                    IconButton(
                                      key: ValueKey(
                                        'policy_bullet_${widget.index}',
                                      ),
                                      tooltip: 'Bullet point',
                                      onPressed: () => _applyFormatting(
                                        toggleBulletOnCurrentLine,
                                      ),
                                      icon: const Icon(
                                        Icons.format_list_bulleted_rounded,
                                        size: 19,
                                      ),
                                      color: widget.secondaryText,
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.all(7),
                                      constraints: const BoxConstraints(
                                        minWidth: 34,
                                        minHeight: 34,
                                      ),
                                      style: ButtonStyle(
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        overlayColor:
                                            WidgetStateProperty.resolveWith((
                                              states,
                                            ) {
                                              if (states.contains(
                                                    WidgetState.hovered,
                                                  ) ||
                                                  states.contains(
                                                    WidgetState.pressed,
                                                  ) ||
                                                  states.contains(
                                                    WidgetState.focused,
                                                  )) {
                                                return section.accent
                                                    .withValues(alpha: 0.12);
                                              }
                                              return null;
                                            }),
                                      ),
                                    ),
                                    IconButton(
                                      key: ValueKey(
                                        'policy_heading_${widget.index}',
                                      ),
                                      tooltip: 'Numbered section heading',
                                      onPressed: () =>
                                          _applyFormatting(makeNumberedHeading),
                                      icon: const Icon(
                                        Icons.format_list_numbered_rounded,
                                        size: 19,
                                      ),
                                      color: widget.secondaryText,
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.all(7),
                                      constraints: const BoxConstraints(
                                        minWidth: 34,
                                        minHeight: 34,
                                      ),
                                      style: ButtonStyle(
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        overlayColor:
                                            WidgetStateProperty.resolveWith((
                                              states,
                                            ) {
                                              if (states.contains(
                                                    WidgetState.hovered,
                                                  ) ||
                                                  states.contains(
                                                    WidgetState.pressed,
                                                  ) ||
                                                  states.contains(
                                                    WidgetState.focused,
                                                  )) {
                                                return section.accent
                                                    .withValues(alpha: 0.12);
                                              }
                                              return null;
                                            }),
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton.icon(
                                      key: ValueKey(
                                        'policy_preview_${widget.index}',
                                      ),
                                      onPressed: () => _openPreview(context),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        size: 17,
                                      ),
                                      label: const Text('Preview'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: section.accent,
                                        textStyle: const TextStyle(
                                          fontFamily: FontFamily.semiBold,
                                          fontSize: 11.5,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Divider(height: 1, color: border),
                              TextField(
                                key: ValueKey('policy_editor_${widget.index}'),
                                controller: _editor,
                                focusNode: _focusNode,
                                maxLines: null,
                                minLines: compact ? 9 : 13,
                                keyboardType: TextInputType.multiline,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                cursorColor: section.accent,
                                style: TextStyle(
                                  fontFamily: FontFamily.regular,
                                  fontSize: 13,
                                  height: 1.65,
                                  color: widget.primaryText,
                                ),
                                decoration: InputDecoration(
                                  hintText: section.hint,
                                  hintStyle: TextStyle(
                                    fontFamily: FontFamily.regular,
                                    fontSize: 12,
                                    height: 1.5,
                                    color: widget.secondaryText.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.fromLTRB(
                                    14,
                                    12,
                                    14,
                                    15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (error != null)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 15,
                                color: errorColor,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  error,
                                  style: TextStyle(
                                    fontFamily: FontFamily.medium,
                                    fontSize: 11,
                                    height: 1.4,
                                    color: errorColor,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.notes_rounded,
                                size: 14,
                                color: widget.secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      '$wordCount ${wordCount == 1 ? 'word' : 'words'}',
                                      style: TextStyle(
                                        fontFamily: FontFamily.regular,
                                        fontSize: 10.5,
                                        color: widget.secondaryText,
                                      ),
                                    ),
                                    Text(
                                      '$characters ${characters == 1 ? 'character' : 'characters'}',
                                      style: TextStyle(
                                        fontFamily: FontFamily.regular,
                                        fontSize: 10.5,
                                        color: widget.secondaryText,
                                      ),
                                    ),
                                    if (minutes > 0)
                                      Text(
                                        '$minutes min read',
                                        style: TextStyle(
                                          fontFamily: FontFamily.regular,
                                          fontSize: 10.5,
                                          color: widget.secondaryText,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              crossFadeState: expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
              sizeCurve: Curves.easeInOut,
            ),
          ],
        ),
      );
    });
  }
}
