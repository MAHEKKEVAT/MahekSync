import 'package:flutter/material.dart';
import '../../../models/pan_save_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/font_family.dart';

class PanApplicantCard extends StatelessWidget {
  const PanApplicantCard({
    super.key,
    required this.record,
    required this.grid,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });
  final PanSaveModel record;
  final bool grid;
  final VoidCallback? onView, onEdit, onDelete;
  @override
  Widget build(BuildContext context) {
    final created = record.currentDate?.toDate();
    final heading = Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppThemeData.primary4.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: Icon(
              Icons.person_outline_rounded,
              color: AppThemeData.primary300,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                record.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: FontFamily.bold,
                  fontSize: 17,
                ),
              ),
              Text(
                record.phoneNumber,
                style: const TextStyle(
                  fontFamily: FontFamily.medium,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final dates = Wrap(
      spacing: 20,
      runSpacing: 4,
      children: [
        Text('DOB  ${record.dateOfBirth.isEmpty ? '—' : record.dateOfBirth}'),
        Text('Created  ${created == null ? '—' : panDate(created)}'),
      ],
    );
    final actions = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton.icon(
          onPressed: onView,
          icon: const Icon(Icons.visibility_outlined, size: 18),
          label: const Text('View'),
        ),
        IconButton(
          tooltip: 'Edit applicant',
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 19),
        ),
        IconButton(
          tooltip: 'Delete applicant',
          onPressed: onDelete,
          color: AppThemeData.danger300,
          icon: const Icon(Icons.delete_outline_rounded, size: 20),
        ),
      ],
    );
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, box) {
            if (!grid && box.maxWidth >= 720) {
              return Row(
                children: [
                  Expanded(child: heading),
                  const SizedBox(width: 16),
                  Expanded(child: dates),
                  actions,
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                const SizedBox(height: 14),
                dates,
                const Divider(height: 22),
                Align(alignment: Alignment.centerRight, child: actions),
              ],
            );
          },
        ),
      ),
    );
  }
}
