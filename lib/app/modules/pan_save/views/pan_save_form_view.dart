import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../../models/pan_save_model.dart';
import '../../../utils/font_family.dart';
import '../controllers/pan_save_controller.dart';
import '../widgets/pan_copy_field.dart';

import '../services/pan_fields.dart';
import '../../../constant/toast_service.dart';
import '../../../utils/app_colors.dart';
import '../widgets/pan_compressor_dialog.dart';
import '../widgets/pan_reader_dialog.dart';
import '../widgets/pan_save_confirmation.dart';
export '../services/pan_fields.dart' show cleanPanText, validatePanField;

class PanSaveFormView extends StatefulWidget {
  const PanSaveFormView({
    super.key,
    required this.record,
    required this.controller,
    this.viewOnly = false,
  });
  final PanSaveModel record;
  final PanSaveController controller;
  final bool viewOnly;
  @override
  State<PanSaveFormView> createState() => _PanSaveFormViewState();
}

class _PanSaveFormViewState extends State<PanSaveFormView> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields;
  late final Map<String, dynamic> original;
  bool saving = false;
  bool reading = false;
  final Set<String> automatic = {};
  void edited(String key) {
    if (automatic.contains(key)) {
      setState(() => automatic.remove(key));
    }
  }

  Future<void> readDocument() async {
    if (saving || reading) return;
    setState(() => reading = true);
    try {
      final values = await showDialog<Map<String, String>>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PanReaderDialog(
          current: {for (final key in applicantKeys) key: fields[key]!.text},
        ),
      );
      if (values == null || !mounted) return;
      final changes = {
        for (final entry in values.entries)
          if (applicantKeys.contains(entry.key) &&
              entry.value.isNotEmpty &&
              fields[entry.key]!.text.trim().isEmpty &&
              validatePanField(entry.key, entry.value.toUpperCase()) == null)
            entry.key: entry.value.toUpperCase(),
      };
      if (changes.isEmpty) {
        ToastService().showInfoToast('No new applicant details to apply.');
        return;
      }
      setState(() {
        for (final e in changes.entries) {
          fields[e.key]!.text = e.value;
          automatic.add(e.key);
        }
      });
      final count = changes.length;
      if (applicantKeys.every((key) => fields[key]!.text.trim().isNotEmpty)) {
        ToastService().showSuccessToast('AI filled $count fields successfully');
      } else {
        ToastService().showInfoToast(
          '$count fields extracted. Please review the remaining fields.',
        );
      }
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    original = widget.record.toJson();
    original['today'] = panDate(DateTime.now());
    if (widget.record.id == null &&
        !widget.viewOnly &&
        (original['place'] ?? '').toString().trim().isEmpty) {
      original['place'] = 'BILIMORA';
    }
    fields = {
      for (final key in panKeys)
        key: TextEditingController(text: original[key]),
    };
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get dirty =>
      !widget.viewOnly &&
      fields.entries.any((e) => original[e.key] != e.value.text);

  Future<void> close() async {
    if (saving || reading) return;
    if (dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Discard unsaved changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> save() async {
    if (saving || reading) return;
    final values = {
      for (final k in applicantKeys)
        k: cleanPanText(fields[k]!.text).toUpperCase(),
    };
    if (values.values.every((text) => text.isEmpty)) {
      ToastService().showErrorToast(
        'Please enter at least one applicant detail.',
      );
      return;
    }
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && invalid.first.mounted) {
          Scrollable.ensureVisible(invalid.first.context, alignment: 0.35);
        }
      });
      return;
    }
    setState(() => saving = true);
    final confirmed = await confirmPanSave(context, values, automatic);
    if (!mounted) return;
    if (!confirmed) {
      setState(() => saving = false);
      return;
    }
    final data = {...original, ...values};
    final success = await widget.controller.submit(PanSaveModel.fromJson(data));
    if (!mounted) return;
    setState(() => saving = false);
    if (success) Navigator.pop(context);
  }

  Future<void> pickDate(TextEditingController field) async {
    final today = DateUtils.dateOnly(DateTime.now());
    var date = DateFormat('dd/MM/yyyy').tryParseStrict(field.text) ?? today;
    if (date.isAfter(today)) date = today;
    final result = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Date of Birth'),
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        content: SizedBox(
          width: 360,
          height: 190,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.date,
            initialDateTime: date,
            maximumDate: today,
            onDateTimeChanged: (d) => date = d,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, DateTime(0)),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, date),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (result != null && mounted) {
      field.text = result.year == 0 ? '' : panDate(result);
      edited('dateOfBirth');
    }
  }

  Widget field(String label) {
    final key = panLabels.keys.firstWhere((key) => panLabels[key] == label);
    final c = fields[key]!;
    if (widget.viewOnly) return PanCopyField(label: label, value: c.text);
    final dob = key == 'dateOfBirth';
    final digits = [
      'phoneNumber',
      'pinCode',
      'aadhaarLastFourDigits',
      'aadhaarFirstEightDigits',
    ].contains(key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontFamily: FontFamily.medium, fontSize: 15),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: c,
          onChanged: (_) => edited(key),
          textInputAction: TextInputAction.next,
          enableSuggestions: false,
          autocorrect: false,
          inputFormatters: [
            TextInputFormatter.withFunction((oldValue, newValue) {
              final upper = newValue.text.toUpperCase();
              if (digits) {
                if (!RegExp(r'^[0-9]*$').hasMatch(upper) ||
                    (key == 'aadhaarLastFourDigits' && upper.length > 4) ||
                    (key == 'aadhaarFirstEightDigits' && upper.length > 8)) {
                  return oldValue;
                }
              } else if (key == 'panNumber') {
                if (!RegExp(r'^[A-Z0-9]*$').hasMatch(upper) ||
                    upper.length > 10) {
                  return oldValue;
                }
              }
              return newValue.copyWith(text: upper);
            }),
          ],
          readOnly: dob || key == 'today',
          onTap: dob ? () => pickDate(c) : null,
          keyboardType: digits
              ? TextInputType.number
              : key == 'emailId'
              ? TextInputType.emailAddress
              : TextInputType.text,
          decoration: InputDecoration(
            isDense: true,
            errorMaxLines: 3,
            filled: true,
            fillColor: automatic.contains(key)
                ? AppThemeData.primary300.withValues(alpha: 0.08)
                : Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.04)
                : AppThemeData.grey2.withValues(alpha: 0.65),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: automatic.contains(key)
                    ? AppThemeData.primary300.withValues(alpha: 0.65)
                    : Theme.of(context).dividerColor.withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? 0.14
                            : 0.18,
                      ),
                width: automatic.contains(key) ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppThemeData.primary300,
                width: 1.8,
              ),
            ),
            suffixIcon: automatic.contains(key)
                ? Tooltip(
                    message: 'Auto-filled from document',
                    child: Center(
                      widthFactor: 1,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppThemeData.primary300.withValues(
                            alpha: 0.15,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 13,
                              color: AppThemeData.primary300,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'AI',
                              style: TextStyle(
                                fontFamily: FontFamily.bold,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : dob
                ? const Icon(Icons.calendar_today_outlined, size: 18)
                : null,
          ),
          validator: (v) => validatePanField(key, v ?? ''),
        ),
      ],
    );
  }

  static const _sectionIcons = <String, IconData>{
    'Applicant Name': Icons.person_outline_rounded,
    'Applicant Information': Icons.contact_mail_outlined,
    'Applicant Father Name': Icons.family_restroom_rounded,
    'Applicant Mother Name': Icons.family_restroom_rounded,
    'Aadhaar Number (Only for Individual)': Icons.fingerprint_rounded,
    'Residence Address': Icons.home_outlined,
    'PAN Card Details': Icons.credit_card_rounded,
    'TIN and PASSPORT DETAILS': Icons.badge_outlined,
    'Verification & Declaration': Icons.verified_user_outlined,
  };

  Widget section(String title, List<String> labels) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: isDark
          ? Colors.white.withValues(alpha: 0.03)
          : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.dividerColor.withValues(alpha: isDark ? 0.14 : 0.18),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppThemeData.primary300.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _sectionIcons[title] ?? Icons.article_outlined,
                    size: 16,
                    color: AppThemeData.primary300,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: FontFamily.bold,
                      fontSize: 16.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, box) {
                final names = title.contains('Name');
                final columns = names && box.maxWidth >= 440
                    ? 3
                    : !names && box.maxWidth >= 380
                    ? 2
                    : 1;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final (i, label) in labels.indexed)
                      SizedBox(
                        width: names && i == 3
                            ? box.maxWidth
                            : (box.maxWidth - 10 * (columns - 1)) / columns,
                        child: field(label),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionsGrid() {
    const leftKeys = [
      'Applicant Name',
      'Applicant Father Name',
      'Residence Address',
      'PAN Card Details',
    ];
    const rightKeys = [
      'Applicant Information',
      'Applicant Mother Name',
      'Aadhaar Number (Only for Individual)',
      'TIN and PASSPORT DETAILS',
      'Verification & Declaration',
    ];
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 820) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in panSections.entries)
                section(entry.key, entry.value),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final key in leftKeys)
                    if (panSections.containsKey(key))
                      section(key, panSections[key]!),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final key in rightKeys)
                    if (panSections.containsKey(key))
                      section(key, panSections[key]!),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final wide = screen.width >= 900;
    final navExpanded =
        wide &&
        Get.isRegistered<DashboardController>() &&
        Get.find<DashboardController>().isNavExpanded.value;
    final leftInset = wide ? (navExpanded ? 276.0 : 96.0) : 12.0;
    final rightInset = wide ? 24.0 : 12.0;
    final title = widget.viewOnly
        ? 'View Applicant'
        : widget.record.id == null
        ? 'Add Applicant'
        : 'Edit Applicant';
    final subtitle = widget.viewOnly && widget.record.displayName.isNotEmpty
        ? widget.record.displayName
        : null;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: Dialog(
        backgroundColor: isDark
            ? AppThemeData.surfaceDeep
            : AppThemeData.grey2.withValues(alpha: 0.96),
        insetPadding: EdgeInsets.fromLTRB(
          leftInset,
          wide ? 20 : 16,
          rightInset,
          wide ? 20 : 16,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: wide ? screen.width - leftInset - rightInset : 1260,
            maxHeight: wide ? screen.height * 0.90 : screen.height * 0.92,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppThemeData.primary300.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.badge_outlined,
                        color: AppThemeData.primary300,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontFamily: FontFamily.bold,
                              fontSize: 21,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: saving ? null : close,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: theme.dividerColor.withValues(alpha: 0.15),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Form(key: _form, child: _sectionsGrid()),
                ),
              ),
              if (widget.viewOnly)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FilledButton.icon(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => PanCompressorDialog(
                            applicantFirstName: widget.record.firstName,
                          ),
                        ),
                        icon: const Icon(Icons.compress_rounded, size: 18),
                        label: const Text('Compress Files'),
                      ),
                    ],
                  ),
                ),
              if (!widget.viewOnly)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final reader = Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OutlinedButton.icon(
                            onPressed: saving || reading ? null : readDocument,
                            icon: const Icon(
                              Icons.auto_awesome_rounded,
                              size: 17,
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppThemeData.primary300
                                  .withValues(alpha: 0.08),
                            ),
                            label: const Text(
                              'Use AI Text',
                              style: TextStyle(fontFamily: FontFamily.medium),
                            ),
                          ),
                          if (automatic.isNotEmpty)
                            Text(
                              'AI filled ${automatic.length} fields',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      );
                      final buttons = Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 10,
                        children: [
                          TextButton(
                            onPressed: saving || reading ? null : close,
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: saving || reading ? null : save,
                            child: Text(saving ? 'Saving…' : 'Save'),
                          ),
                        ],
                      );
                      if (box.maxWidth < 350 ||
                          MediaQuery.textScalerOf(context).scale(14) > 18) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: reader,
                            ),
                            buttons,
                          ],
                        );
                      }
                      return Row(children: [reader, const Spacer(), buttons]);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
