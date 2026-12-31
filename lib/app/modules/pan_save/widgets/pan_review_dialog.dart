import 'package:flutter/material.dart';
import '../services/pan_fields.dart';
import '../services/pan_extraction.dart';

/// Conflicting identities must be handled as separate applicants. Other
/// differences can be reviewed individually, including current form values.
class PanReviewDialog extends StatefulWidget {
  const PanReviewDialog({
    super.key,
    required this.pages,
    required this.current,
  });
  final List<PanExtraction> pages;
  final Map<String, String> current;
  @override
  State<PanReviewDialog> createState() => _PanReviewDialogState();
}

class _PanReviewDialogState extends State<PanReviewDialog> {
  final selected = <int>{};
  final choices = <String, String>{};
  bool confirmed = false;

  @override
  void initState() {
    super.initState();
    if (widget.pages.length == 1) selected.add(0);
  }

  bool conflicts(int index) {
    final page = widget.pages[index].values;
    for (final i in selected) {
      if (i == index) continue;
      final other = widget.pages[i].values;
      for (final key in applicantKeys.take(14).followedBy([
        'passportNumber',
        'taxpayerIdentificationNumber',
      ])) {
        if (page[key] != null &&
            other[key] != null &&
            page[key]!.toLowerCase() != other[key]!.toLowerCase())
          return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final options = <String, Set<String>>{};
    for (final i in selected) {
      for (final entry in widget.pages[i].values.entries) {
        options.putIfAbsent(entry.key, () => <String>{}).add(entry.value);
      }
    }
    final change = <String, String>{};
    final review = <String>[];
    for (final entry in options.entries) {
      final key = entry.key;
      final old = widget.current[key] ?? '';
      if (old.isEmpty && entry.value.length == 1) {
        change[key] = entry.value.single;
      } else if (entry.value.length > 1 || !entry.value.contains(old)) {
        review.add(key);
        final choice = choices[key];
        if (choice != null && entry.value.contains(choice) && old != choice)
          change[key] = choice;
      }
    }
    final hasConflict = widget.pages.indexed.any(
      (entry) => conflicts(entry.$1),
    );
    return AlertDialog(
      title: Text(
        hasConflict
            ? 'Conflicting applicant details'
            : 'Review extracted details',
      ),
      scrollable: true,
      content: SizedBox(
        width: 500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.pages.length > 1) ...[
              const Text(
                'Choose only pages belonging to the same applicant. Conflicting identities must be processed separately.',
              ),
              for (final (i, page) in widget.pages.indexed)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: selected.contains(i),
                  title: Text('Page ${i + 1}'),
                  subtitle: Text(
                    [
                      for (final key in [
                        'nameAsPerAadhaar',
                        'firstName',
                        'lastName',
                        'dateOfBirth',
                        'district',
                        'pinCode',
                      ])
                        if (page.values[key] != null) page.values[key]!,
                      '${page.values.length} fields',
                    ].join(' · '),
                  ),
                  onChanged: conflicts(i)
                      ? null
                      : (v) => setState(() {
                          if (v == true) {
                            selected.add(i);
                          } else {
                            selected.remove(i);
                          }
                          choices.clear();
                          confirmed = false;
                        }),
                ),
            ],
            if (selected.isNotEmpty) ...[
              for (final entry in options.entries)
                if (!review.contains(entry.key))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(panLabels[entry.key]!),
                    subtitle: Text(entry.value.single),
                  ),
              for (final key in review) ...[
                const Divider(),
                Text(
                  panLabels[key]!,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                RadioGroup<String>(
                  groupValue: choices[key] ?? '',
                  onChanged: (v) => setState(() => choices[key] = v ?? ''),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        value: '',
                        title: Text(
                          widget.current[key]!.isEmpty
                              ? 'Leave empty'
                              : 'Keep current · ${widget.current[key]}',
                        ),
                      ),
                      for (final option in options[key]!)
                        if (widget.current[key] != option)
                          RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            value: option,
                            title: Text('Use · $option'),
                          ),
                    ],
                  ),
                ),
              ],
              if (widget.pages.length > 1 || review.isNotEmpty)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: confirmed,
                  onChanged: (v) => setState(() => confirmed = v == true),
                  title: const Text(
                    'I verified the selected details belong to this applicant.',
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed:
              selected.isEmpty ||
                  (!confirmed && (widget.pages.length > 1 || review.isNotEmpty))
              ? null
              : () => Navigator.pop(context, change),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
