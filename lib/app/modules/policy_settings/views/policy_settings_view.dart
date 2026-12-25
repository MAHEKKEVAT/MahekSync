import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/modules/policy_settings/controllers/policy_settings_controller.dart';
import 'package:maheksync/app/modules/policy_settings/models/policy_section.dart';
import 'package:maheksync/app/modules/policy_settings/utils/policy_text_utils.dart';
import 'package:maheksync/app/modules/policy_settings/widgets/policy_editor_card.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/utils/mahek_responsive.dart';
import 'package:maheksync/app/widgets/mahek_loader.dart';

class PolicySettingsView extends StatefulWidget {
  const PolicySettingsView({super.key});

  @override
  State<PolicySettingsView> createState() => _PolicySettingsViewState();
}

class _PolicySettingsViewState extends State<PolicySettingsView> {
  static const Color _purple = Color(0xFF5E5CE6);
  static const Color _green = Color(0xFF2FA879);
  static const Color _amber = Color(0xFFE39A2D);
  static const Color _danger = Color(0xFFD14343);

  late final PolicySettingsController controller;
  late final List<GlobalKey> _editorKeys;

  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<PolicySettingsController>()) {
      Get.put(PolicySettingsController());
    }
    controller = Get.find<PolicySettingsController>();
    _editorKeys = List<GlobalKey>.generate(
      policySections.length,
      (_) => GlobalKey(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true):
            controller.savePolicies,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true):
            controller.savePolicies,
      },
      child: Focus(
        canRequestFocus: false,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF111318)
              : const Color(0xFFF4F5F8),
          body: Obx(() {
            if (controller.isLoading.value) {
              return const Center(
                child: MahekLoader(
                  message: 'Loading policies...',
                  size: 42,
                  textSize: 13,
                  style: MahekLoaderStyle.ring,
                ),
              );
            }
            if (controller.loadFailed.value) {
              return _buildLoadError(isDark);
            }
            return _buildWorkspace(context, isDark);
          }),
        ),
      ),
    );
  }

  // ── Load failure ─────────────────────────────────────────────────────────

  Widget _buildLoadError(bool isDark) {
    final surface = isDark ? const Color(0xFF1A1D24) : Colors.white;
    final primaryText = isDark
        ? const Color(0xFFF4F5F7)
        : const Color(0xFF20232B);
    final secondaryText = isDark
        ? const Color(0xFF9BA1AD)
        : const Color(0xFF777D89);
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _danger.withValues(alpha: isDark ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: _danger,
                  size: 25,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "We couldn't load your policies",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.bold,
                  fontSize: 18,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your published content is safe. Check your connection and try again — nothing has been changed.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.regular,
                  fontSize: 12.5,
                  height: 1.55,
                  color: secondaryText,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                key: const ValueKey('policy_retry_button'),
                onPressed: controller.loadPolicies,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _purple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  textStyle: const TextStyle(
                    fontFamily: FontFamily.semiBold,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Workspace ────────────────────────────────────────────────────────────

  Widget _buildWorkspace(BuildContext context, bool isDark) {
    final surface = isDark ? const Color(0xFF1A1D24) : Colors.white;
    final primaryText = isDark
        ? const Color(0xFFF4F5F7)
        : const Color(0xFF20232B);
    final secondaryText = isDark
        ? const Color(0xFF9BA1AD)
        : const Color(0xFF777D89);

    return Column(
      children: [
        _buildTopBar(isDark, MahekResponsive.isMobile(context), primaryText),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final compact = availableWidth < 1180;
              final horizontalPadding = availableWidth < 600
                  ? 16.0
                  : availableWidth < 1100
                  ? 22.0
                  : availableWidth < 1600
                  ? 30.0
                  : 42.0;
              final maxContentWidth = availableWidth >= 2200
                  ? 1900.0
                  : availableWidth >= 1700
                  ? 1540.0
                  : availableWidth >= 1300
                  ? 1200.0
                  : availableWidth;

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  compact ? 22 : 34,
                  horizontalPadding,
                  36,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildIntro(
                          isDark,
                          compact,
                          primaryText,
                          secondaryText,
                        ),
                        const SizedBox(height: 20),
                        Obx(() {
                          if (!controller.isTemplate.value) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildTemplateNotice(isDark),
                          );
                        }),
                        _buildOverview(
                          isDark,
                          surface,
                          primaryText,
                          secondaryText,
                        ),
                        const SizedBox(height: 28),
                        _buildDocumentsHeader(
                          isDark,
                          primaryText,
                          secondaryText,
                          compact,
                        ),
                        const SizedBox(height: 14),
                        if (!compact)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 244,
                                child: _buildSectionRail(
                                  isDark,
                                  surface,
                                  primaryText,
                                  secondaryText,
                                ),
                              ),
                              const SizedBox(width: 18),
                              Expanded(
                                child: _buildEditorList(
                                  isDark,
                                  surface,
                                  primaryText,
                                  secondaryText,
                                  compact,
                                ),
                              ),
                            ],
                          )
                        else
                          _buildEditorList(
                            isDark,
                            surface,
                            primaryText,
                            secondaryText,
                            compact,
                          ),
                        const SizedBox(height: 22),
                        _buildFooter(isDark, secondaryText),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(bool isDark, bool compact, Color primaryText) {
    final surface = isDark ? const Color(0xFF181B21) : Colors.white;
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);
    return Container(
      height: compact ? 62 : 72,
      padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 32),
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _purple.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.tune_rounded, color: _purple, size: 19),
          ),
          const SizedBox(width: 11),
          Text(
            'Workspace',
            style: TextStyle(
              fontFamily: FontFamily.semiBold,
              fontSize: 14,
              color: primaryText,
            ),
          ),
          const Spacer(),
          if (!compact)
            Text(
              'SETTINGS  /  POLICIES',
              style: TextStyle(
                fontFamily: FontFamily.semiBold,
                letterSpacing: 1.1,
                fontSize: 10,
                color: isDark
                    ? const Color(0xFF777E8B)
                    : const Color(0xFF9A9EAA),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIntro(
    bool isDark,
    bool compact,
    Color primaryText,
    Color secondaryText,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _purple.withValues(alpha: isDark ? 0.16 : 0.09),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.edit_note_rounded, size: 15, color: Color(0xFF7774F2)),
              SizedBox(width: 6),
              Text(
                'CONTENT MANAGEMENT',
                style: TextStyle(
                  fontFamily: FontFamily.bold,
                  fontSize: 9,
                  letterSpacing: 1.2,
                  color: Color(0xFF7774F2),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        Text(
          'Policies, made clear.',
          style: TextStyle(
            fontFamily: FontFamily.bold,
            fontSize: compact ? 28 : 38,
            letterSpacing: -1.1,
            height: 1.1,
            color: primaryText,
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Text(
            "Keep the information people need in one place. Edit your terms, privacy notice, and app introduction — then publish when it's ready.",
            style: TextStyle(
              fontFamily: FontFamily.regular,
              fontSize: compact ? 13 : 14,
              height: 1.55,
              color: secondaryText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateNotice(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: _purple.withValues(alpha: isDark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _purple.withValues(alpha: isDark ? 0.30 : 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 17,
              color: Color(0xFF7774F2),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  fontFamily: FontFamily.regular,
                  fontSize: 12,
                  height: 1.5,
                  color: isDark
                      ? const Color(0xFFB8BDC9)
                      : const Color(0xFF555B68),
                ),
                children: const [
                  TextSpan(
                    text: 'Starter content loaded. ',
                    style: TextStyle(fontFamily: FontFamily.semiBold),
                  ),
                  TextSpan(
                    text:
                        "No policy has been published yet, so we've pre-filled suggested content. Review it, make it yours, then publish to go live.",
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Overview ─────────────────────────────────────────────────────────────

  Widget _buildOverview(
    bool isDark,
    Color surface,
    Color primaryText,
    Color secondaryText,
  ) {
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Obx(() {
            final _ = controller.revision.value;
            final totalWords = controller.editors.fold<int>(
              0,
              (sum, editor) => sum + countWords(editor.text),
            );
            final entries = [
              _OverviewItem(
                icon: Icons.description_outlined,
                value: policySections.length.toString().padLeft(2, '0'),
                label: 'Documents',
              ),
              _OverviewItem(
                icon: Icons.notes_rounded,
                value: totalWords.toString(),
                label: totalWords == 1 ? 'Word in total' : 'Words in total',
              ),
              _OverviewItem(
                icon: Icons.cloud_done_outlined,
                value: formatPolicyDate(controller.lastSavedAt.value),
                label: 'Last published',
              ),
            ];

            Widget buildEntry(_OverviewItem item) {
              return Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _purple.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      item.icon,
                      color: const Color(0xFF6966E8),
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: FontFamily.bold,
                            fontSize: 14,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: FontFamily.regular,
                            fontSize: 11,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            final narrow = constraints.maxWidth < 580;
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i != 0) const SizedBox(height: 14),
                    buildEntry(entries[i]),
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < entries.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 14),
                      child: buildEntry(entries[i]),
                    ),
                  ),
              ],
            );
          });
        },
      ),
    );
  }

  // ── Documents header ─────────────────────────────────────────────────────

  Widget _buildDocumentsHeader(
    bool isDark,
    Color primaryText,
    Color secondaryText,
    bool compact,
  ) {
    return Obx(() {
      final _ = controller.revision.value;
      final saving = controller.isSaving.value;
      final dirty = controller.hasUnsavedChanges;
      final valid = controller.isValid;
      final template = controller.isTemplate.value;
      final lastSavedAt = controller.lastSavedAt.value;

      final Color statusColor;
      final String statusText;
      if (saving) {
        statusColor = _purple;
        statusText = 'Publishing changes…';
      } else if (dirty && !valid) {
        statusColor = _danger;
        statusText = 'Fix the highlighted fields to publish';
      } else if (dirty) {
        statusColor = _amber;
        statusText = 'Unsaved changes';
      } else if (template) {
        statusColor = _amber;
        statusText = 'Starter content — not published yet';
      } else {
        statusColor = _green;
        statusText = 'All changes saved';
      }

      final String details;
      if (lastSavedAt != null) {
        details = 'Last published ${formatPolicyTimestamp(lastSavedAt)}';
      } else if (template) {
        details =
            'Review the starter text, make it yours, then publish when ready.';
      } else {
        details = 'Published content is up to date.';
      }

      final titleBlock = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your documents',
            style: TextStyle(
              fontFamily: FontFamily.bold,
              fontSize: compact ? 18 : 21,
              color: primaryText,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontFamily: FontFamily.medium,
                    fontSize: 11.5,
                    height: 1.3,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            details,
            style: TextStyle(
              fontFamily: FontFamily.regular,
              fontSize: 10.5,
              height: 1.35,
              color: secondaryText,
            ),
          ),
        ],
      );

      final actions = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dirty && !saving) ...[
            TextButton.icon(
              key: const ValueKey('policy_discard_button'),
              onPressed: _confirmDiscard,
              icon: const Icon(Icons.undo_rounded, size: 15),
              label: Text(compact ? 'Discard' : 'Discard changes'),
              style: TextButton.styleFrom(
                foregroundColor: isDark
                    ? const Color(0xFFC4C9D4)
                    : const Color(0xFF5C6370),
                textStyle: const TextStyle(
                  fontFamily: FontFamily.medium,
                  fontSize: 12,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 42),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(width: 2),
          ],
          _buildSaveButton(isDark, compact, saving: saving),
        ],
      );

      return LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 560;
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                titleBlock,
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerRight, child: actions),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 12),
              actions,
            ],
          );
        },
      );
    });
  }

  Widget _buildSaveButton(bool isDark, bool compact, {required bool saving}) {
    final enabled = controller.canSave;
    return ElevatedButton.icon(
      key: const ValueKey('policy_publish_button'),
      onPressed: enabled ? controller.savePolicies : null,
      icon: saving
          ? const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(
              Icons.cloud_upload_outlined,
              size: 17,
              color: Colors.white.withValues(alpha: enabled ? 1 : 0.72),
            ),
      label: Text(
        saving
            ? (compact ? 'Publishing…' : 'Publishing changes…')
            : (compact ? 'Publish' : 'Publish changes'),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        disabledBackgroundColor: _purple.withValues(
          alpha: isDark ? 0.24 : 0.32,
        ),
        disabledForegroundColor: Colors.white.withValues(alpha: 0.72),
        elevation: 0,
        shadowColor: Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18),
        minimumSize: Size(0, compact ? 42 : 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontFamily: FontFamily.semiBold,
          fontSize: 12,
        ),
      ),
    );
  }

  Future<void> _confirmDiscard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1A1D24) : Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Discard changes?',
            style: TextStyle(
              fontFamily: FontFamily.bold,
              fontSize: 17,
              color: isDark ? const Color(0xFFF4F5F7) : const Color(0xFF20232B),
            ),
          ),
          content: Text(
            'Your edits since the last publish will be lost. This cannot be undone.',
            style: TextStyle(
              fontFamily: FontFamily.regular,
              fontSize: 12.5,
              height: 1.5,
              color: isDark ? const Color(0xFFB6BCC8) : const Color(0xFF5E6470),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: _danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Discard'),
            ),
          ],
        );
      },
    );
    if (confirmed == true && mounted) {
      controller.discardChanges();
    }
  }

  // ── Section rail ─────────────────────────────────────────────────────────

  Widget _buildSectionRail(
    bool isDark,
    Color surface,
    Color primaryText,
    Color secondaryText,
  ) {
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Obx(() {
        final _ = controller.revision.value;
        final readyCount = controller.editors
            .where((editor) => editor.text.trim().isNotEmpty)
            .length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'DOCUMENTS',
                      style: TextStyle(
                        fontFamily: FontFamily.bold,
                        fontSize: 9,
                        letterSpacing: 1.15,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  Text(
                    '$readyCount/${policySections.length} filled',
                    style: TextStyle(
                      fontFamily: FontFamily.medium,
                      fontSize: 9.5,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < policySections.length; i++)
              _buildRailItem(i, isDark, primaryText, secondaryText),
            const SizedBox(height: 7),
            Divider(height: 1, color: border),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 12, 9, 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: secondaryText,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Changes go live as soon as you publish them.',
                      style: TextStyle(
                        fontFamily: FontFamily.regular,
                        fontSize: 10,
                        height: 1.4,
                        color: secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildRailItem(
    int index,
    bool isDark,
    Color primaryText,
    Color secondaryText,
  ) {
    final active = controller.isExpanded[index];
    final section = policySections[index];
    final editor = controller.editors[index];
    final words = countWords(editor.text);
    final dirty = controller.isSectionDirty(index);
    final missing = editor.text.trim().isEmpty;
    final requiredDocument = index < 2;
    final missingColor = requiredDocument ? _danger : secondaryText;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active
            ? _purple.withValues(alpha: isDark ? 0.17 : 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => _openSectionFromRail(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: section.accent.withValues(
                      alpha: isDark ? 0.16 : 0.09,
                    ),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    section.icon,
                    size: 16,
                    color: active ? section.accent : secondaryText,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.shortLabel,
                        style: TextStyle(
                          fontFamily: active
                              ? FontFamily.semiBold
                              : FontFamily.medium,
                          fontSize: 12,
                          color: active ? primaryText : secondaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        missing
                            ? 'Empty'
                            : '$words ${words == 1 ? 'word' : 'words'}',
                        style: TextStyle(
                          fontFamily: FontFamily.regular,
                          fontSize: 9.5,
                          color: missing ? missingColor : secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (dirty)
                  Tooltip(
                    message: 'Unsaved edits',
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _amber,
                        shape: BoxShape.circle,
                      ),
                    ),
                  )
                else if (missing)
                  Icon(
                    requiredDocument
                        ? Icons.error_outline_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 14,
                    color: missingColor,
                  )
                else
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: _green,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSectionFromRail(int index) async {
    final wasExpanded = controller.isExpanded[index];
    controller.openSection(index);
    if (!wasExpanded) {
      // Give the expand animation time to lay the editor out before scrolling.
      await Future<void>.delayed(const Duration(milliseconds: 230));
    }
    if (!mounted) return;
    final editorContext = _editorKeys[index].currentContext;
    if (editorContext == null || !editorContext.mounted) return;
    await Scrollable.ensureVisible(
      editorContext,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  }

  // ── Editor list ──────────────────────────────────────────────────────────

  Widget _buildEditorList(
    bool isDark,
    Color surface,
    Color primaryText,
    Color secondaryText,
    bool compact,
  ) {
    return Column(
      children: [
        for (var i = 0; i < policySections.length; i++) ...[
          PolicyEditorCard(
            key: _editorKeys[i],
            index: i,
            section: policySections[i],
            controller: controller,
            isDark: isDark,
            surface: surface,
            primaryText: primaryText,
            secondaryText: secondaryText,
            compact: compact,
          ),
          if (i != policySections.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildFooter(bool isDark, Color secondaryText) {
    return Row(
      children: [
        Icon(Icons.lock_outline_rounded, size: 14, color: secondaryText),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            'Published policies are stored securely in Firebase and shown to people using MahekSync.',
            style: TextStyle(
              fontFamily: FontFamily.regular,
              fontSize: 10,
              color: secondaryText,
            ),
          ),
        ),
        Icon(
          Icons.verified_user_outlined,
          size: 14,
          color: isDark ? const Color(0xFF737A87) : const Color(0xFF9A9EAA),
        ),
      ],
    );
  }
}

class _OverviewItem {
  const _OverviewItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;
}
