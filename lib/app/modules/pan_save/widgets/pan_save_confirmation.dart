import 'package:flutter/material.dart';
import '../services/pan_fields.dart';

Future<bool> confirmPanSave(
  BuildContext context,
  Map<String, String> data,
  Set<String> automatic,
) async {
  final filled = applicantKeys
      .where((key) => data[key]?.isNotEmpty == true)
      .toList();
  final empty = applicantKeys.length - filled.length;
  final ai = filled.where(automatic.contains).length;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: const Text('Save Applicant?'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                empty == 0
                    ? 'Are you sure you want to save these applicant details?'
                    : 'Some applicant details are incomplete. Do you want to save this information?',
              ),
              if (empty > 0) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text('Filled: ${filled.length}'),
                    Text('Empty: $empty'),
                    Text('AI-filled: $ai'),
                  ],
                ),
              ],
              if (ai > 0) ...[
                const SizedBox(height: 12),
                const Text(
                  'Please verify the automatically extracted details before saving.',
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(empty > 0 ? 'Continue Editing' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(empty > 0 ? 'Save Anyway' : 'Save'),
            ),
          ],
        ),
      ) ??
      false;
}
