import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/policy_settings/controllers/policy_settings_controller.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/utils/mahek_responsive.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/mahek_loader.dart';

class PolicySettingsView extends GetView<PolicySettingsController> {
  const PolicySettingsView({super.key});

  static const _sections = [
    _PolicySection(
      title: 'Terms & Conditions',
      subtitle: 'Rules and expectations for using MahekSync.',
      shortLabel: 'Terms',
      icon: Icons.article_outlined,
      accent: Color(0xFF5E5CE6),
      hint: 'Write the terms that users agree to when using your app...',
    ),
    _PolicySection(
      title: 'Privacy Policy',
      subtitle: 'Explain how personal information is handled.',
      shortLabel: 'Privacy',
      icon: Icons.shield_outlined,
      accent: Color(0xFF008F82),
      hint: 'Describe what data you collect and how it is protected...',
    ),
    _PolicySection(
      title: 'About MahekSync',
      subtitle: 'Introduce your product and what it helps people do.',
      shortLabel: 'About',
      icon: Icons.auto_awesome_outlined,
      accent: Color(0xFF9A55D8),
      hint: 'Add a short introduction to MahekSync...',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<PolicySettingsController>()) {
      Get.put(PolicySettingsController());
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111318) : const Color(0xFFF4F5F8),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: MahekLoader(
              message: 'Loading policies...',
              size: 42,
              textSize: 13,
              style: MahekLoaderStyle.ring,
            ),
          );
        }
        return _buildWorkspace(context, isDark);
      }),
    );
  }

  Widget _buildWorkspace(BuildContext context, bool isDark) {
    final surface = isDark ? const Color(0xFF1A1D24) : Colors.white;
    final primaryText = isDark ? const Color(0xFFF4F5F7) : const Color(0xFF20232B);
    final secondaryText = isDark ? const Color(0xFF9BA1AD) : const Color(0xFF777D89);

    final editors = [
      controller.termsController,
      controller.privacyController,
      controller.aboutController,
    ];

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
                padding: paddingEdgeInsets(
                  horizontal: horizontalPadding,
                  vertical: 0,
                ).copyWith(
                  top: compact ? 22 : 34,
                  bottom: 36,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    _buildIntro(isDark, compact, primaryText, secondaryText),
                    const SizedBox(height: 25),
                    _buildOverview(isDark, surface, primaryText, secondaryText),
                    const SizedBox(height: 30),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            'Your documents',
                            style: TextStyle(
                              fontFamily: FontFamily.bold,
                              fontSize: compact ? 18 : 21,
                              color: primaryText,
                            ),
                          ),
                        ),
                        _buildSaveButton(compact),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (!compact)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 236,
                            child: _buildSectionRail(
                              isDark,
                              surface,
                              primaryText,
                              secondaryText,
                              editors,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _buildEditorList(
                              isDark,
                              surface,
                              primaryText,
                              secondaryText,
                              editors,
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
                        editors,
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
              color: const Color(0xFF5E5CE6).withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.tune_rounded, color: Color(0xFF5E5CE6), size: 19),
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
                color: isDark ? const Color(0xFF777E8B) : const Color(0xFF9A9EAA),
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
            color: const Color(0xFF5E5CE6).withValues(alpha: isDark ? 0.16 : 0.09),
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
            'Keep the information people need in one place. Edit your terms, privacy notice, and app introduction below.',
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
          final narrow = constraints.maxWidth < 580;
          final entries = [
            _OverviewItem(icon: Icons.description_outlined, value: '03', label: 'Documents'),
            _OverviewItem(icon: Icons.cloud_done_outlined, value: 'Cloud', label: 'Storage'),
            _OverviewItem(icon: Icons.touch_app_outlined, value: 'One tap', label: 'Save changes'),
          ];
          return Wrap(
            spacing: 0,
            runSpacing: 14,
            children: [
              for (var i = 0; i < entries.length; i++)
                SizedBox(
                  width: narrow ? constraints.maxWidth : constraints.maxWidth / 3,
                  child: Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : 14),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFF5E5CE6).withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(entries[i].icon, color: const Color(0xFF6966E8), size: 19),
                        ),
                        const SizedBox(width: 11),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(entries[i].value, style: TextStyle(fontFamily: FontFamily.bold, fontSize: 14, color: primaryText)),
                            const SizedBox(height: 2),
                            Text(entries[i].label, style: TextStyle(fontFamily: FontFamily.regular, fontSize: 11, color: secondaryText)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionRail(
    bool isDark,
    Color surface,
    Color primaryText,
    Color secondaryText,
    List<TextEditingController> editors,
  ) {
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Text(
              'DOCUMENTS',
              style: TextStyle(fontFamily: FontFamily.bold, fontSize: 9, letterSpacing: 1.15, color: secondaryText),
            ),
          ),
          for (var i = 0; i < _sections.length; i++)
            Obx(() {
              final active = controller.isExpanded[i];
              final section = _sections[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Material(
                  color: active
                      ? const Color(0xFF5E5CE6).withValues(alpha: isDark ? 0.17 : 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => controller.toggleSection(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                      child: Row(
                        children: [
                          Icon(section.icon, size: 17, color: active ? section.accent : secondaryText),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              section.shortLabel,
                              style: TextStyle(
                                fontFamily: active ? FontFamily.semiBold : FontFamily.medium,
                                fontSize: 12,
                                color: active ? primaryText : secondaryText,
                              ),
                            ),
                          ),
                          if (editors[i].text.trim().isNotEmpty)
                            const Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF2FA879)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 7),
          Divider(height: 1, color: border),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 12, 9, 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 15, color: secondaryText),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Changes apply after you save.',
                    style: TextStyle(fontFamily: FontFamily.regular, fontSize: 10, height: 1.4, color: secondaryText),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorList(
    bool isDark,
    Color surface,
    Color primaryText,
    Color secondaryText,
    List<TextEditingController> editors,
    bool compact,
  ) {
    return Column(
      children: [
        for (var i = 0; i < _sections.length; i++) ...[
          _buildEditor(
            index: i,
            section: _sections[i],
            editor: editors[i],
            isDark: isDark,
            surface: surface,
            primaryText: primaryText,
            secondaryText: secondaryText,
            compact: compact,
          ),
          if (i != _sections.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildEditor({
    required int index,
    required _PolicySection section,
    required TextEditingController editor,
    required bool isDark,
    required Color surface,
    required Color primaryText,
    required Color secondaryText,
    required bool compact,
  }) {
    final border = isDark ? const Color(0xFF292D36) : const Color(0xFFE9EAF0);
    final editorSurface = isDark ? const Color(0xFF14171D) : const Color(0xFFF8F9FB);
    return Obx(() {
      final expanded = controller.isExpanded[index];
      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: expanded ? section.accent.withValues(alpha: 0.45) : border,
            width: expanded ? 1.2 : 1,
          ),
          boxShadow: expanded
              ? [BoxShadow(color: section.accent.withValues(alpha: isDark ? 0.07 : 0.04), blurRadius: 20, offset: const Offset(0, 7))]
              : const [],
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => controller.toggleSection(index),
              child: Padding(
                padding: EdgeInsets.all(compact ? 14 : 17),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: section.accent.withValues(alpha: isDark ? 0.16 : 0.09),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(section.icon, color: section.accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(section.title, style: TextStyle(fontFamily: FontFamily.semiBold, fontSize: 13, color: primaryText)),
                          const SizedBox(height: 4),
                          Text(section.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: FontFamily.regular, fontSize: 11, height: 1.35, color: secondaryText)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.keyboard_arrow_down_rounded, size: 21, color: secondaryText),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: EdgeInsets.fromLTRB(compact ? 14 : 17, 0, compact ? 14 : 17, compact ? 14 : 17),
                child: Container(
                  decoration: BoxDecoration(
                    color: editorSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                        child: Row(
                          children: [
                            Text('CONTENT', style: TextStyle(fontFamily: FontFamily.bold, fontSize: 9, letterSpacing: 1, color: secondaryText)),
                            const Spacer(),
                            Icon(Icons.notes_rounded, size: 15, color: secondaryText),
                          ],
                        ),
                      ),
                      TextField(
                        controller: editor,
                        maxLines: null,
                        minLines: compact ? 10 : 14,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(fontFamily: FontFamily.regular, fontSize: 13, height: 1.65, color: primaryText),
                        decoration: InputDecoration(
                          hintText: section.hint,
                          hintStyle: TextStyle(fontFamily: FontFamily.regular, fontSize: 12, height: 1.5, color: secondaryText.withValues(alpha: 0.8)),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 220),
              sizeCurve: Curves.easeInOut,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSaveButton(bool compact) {
    return Obx(() {
      final saving = controller.isSaving.value;
      return RoundShapeButton(
        title: saving ? 'Saving...' : 'Save changes',
        buttonColor: const Color(0xFF5E5CE6),
        buttonTextColor: Colors.white,
        onTap: saving ? () {} : controller.savePolicies,
        borderRadius: 12,
        height: compact ? 42 : 44,
        titleWidget: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (saving)
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            else
              const Icon(Icons.cloud_upload_outlined, size: 17, color: Colors.white),
            const SizedBox(width: 7),
            Text(
              saving ? 'Saving...' : (compact ? 'Save' : 'Save changes'),
              style: const TextStyle(fontFamily: FontFamily.semiBold, fontSize: 12, color: Colors.white),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildFooter(bool isDark, Color secondaryText) {
    return Row(
      children: [
        Icon(Icons.lock_outline_rounded, size: 14, color: secondaryText),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            'Your policy content is stored with your app settings.',
            style: TextStyle(fontFamily: FontFamily.regular, fontSize: 10, color: secondaryText),
          ),
        ),
        Icon(Icons.verified_user_outlined, size: 14, color: isDark ? const Color(0xFF737A87) : const Color(0xFF9A9EAA)),
      ],
    );
  }
}

class _PolicySection {
  final String title;
  final String subtitle;
  final String shortLabel;
  final IconData icon;
  final Color accent;
  final String hint;

  const _PolicySection({
    required this.title,
    required this.subtitle,
    required this.shortLabel,
    required this.icon,
    required this.accent,
    required this.hint,
  });
}

class _OverviewItem {
  final IconData icon;
  final String value;
  final String label;

  const _OverviewItem({required this.icon, required this.value, required this.label});
}
