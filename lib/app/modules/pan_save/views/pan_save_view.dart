import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import '../../../constant/toast_service.dart';
import '../../../firestore_utills/pan_save_firestore_utils.dart';
import '../../../models/pan_save_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/dark_theme_provider.dart';
import '../../../utils/font_family.dart';
import '../../../utils/mahek_responsive.dart';
import '../../../widgets/mahek_loader.dart';
import '../controllers/pan_save_controller.dart';
import '../widgets/pan_applicant_card.dart';
import '../widgets/pan_compressor_dialog.dart';
import 'pan_save_form_view.dart';

class PanSaveView extends GetView<PanSaveController> {
  const PanSaveView({super.key});

  Future<void> _open(
    BuildContext context, {
    PanSaveModel? applicant,
    bool viewOnly = false,
  }) async {
    final c = controller;
    if (c.busy.value) return;
    try {
      final PanSaveModel record;
      if (applicant == null) {
        record = PanSaveModel(ownerId: PanSaveFirestoreUtils.owner);
      } else {
        c.busy.value = true;
        record = await PanSaveFirestoreUtils.fetch(applicant.id!);
        if (!context.mounted) return;
        c.busy.value = false;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            PanSaveFormView(record: record, controller: c, viewOnly: viewOnly),
      );
    } catch (e) {
      ToastService().showErrorToast(c.message(e));
    } finally {
      if (c.busy.value) c.busy.value = false;
    }
  }

  Future<void> _delete(BuildContext context, PanSaveModel record) async {
    final c = controller;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete applicant?'),
        content: Text(
          'Permanently remove ${record.displayName} from Pan Save?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppThemeData.danger300,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await c.submit(record, delete: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.watch<DarkThemeProvider>().isDarkTheme();
    final mobile = MahekResponsive.isMobile(context);
    return Scaffold(
      backgroundColor: dark ? AppThemeData.surfaceDeep : AppThemeData.grey2,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'pan-compress',
        tooltip: 'Compress Files',
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const PanCompressorDialog(),
        ),
        icon: const Icon(Icons.compress_rounded),
        label: const Text('Compress Files'),
        isExtended: !mobile,
      ),
      body: Padding(
        padding: MahekResponsive.responsivePadding(context),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 820;
            final title = Row(
              children: [
                const Icon(
                  Icons.badge_outlined,
                  color: AppThemeData.primary300,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pan Save',
                        style: TextStyle(
                          fontFamily: FontFamily.bold,
                          fontSize: 26,
                        ),
                      ),
                      Obx(
                        () => Text(
                          '${controller.applicants.length} applicants',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
            final search = TextFormField(
              initialValue: controller.search.value,
              onChanged: (v) => controller.search.value = v,
              decoration: InputDecoration(
                hintText: 'Search name, phone or email',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
            final actions = Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final grid in [false, true])
                  Obx(
                    () => IconButton(
                      tooltip: grid ? 'Grid view' : 'List view',
                      isSelected: controller.grid.value == grid,
                      color: controller.grid.value == grid
                          ? AppThemeData.primary300
                          : null,
                      onPressed: () => controller.grid.value = grid,
                      icon: Icon(
                        grid
                            ? Icons.grid_view_rounded
                            : Icons.view_list_rounded,
                      ),
                    ),
                  ),
                Obx(
                  () => FilledButton.icon(
                    onPressed:
                        controller.busy.value ||
                            controller.loading.value ||
                            controller.error.isNotEmpty
                        ? null
                        : () => _open(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Applicant'),
                  ),
                ),
              ],
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (wide)
                  Row(
                    children: [
                      Expanded(child: title),
                      Expanded(flex: 2, child: search),
                      const SizedBox(width: 16),
                      actions,
                    ],
                  )
                else ...[
                  title,
                  const SizedBox(height: 12),
                  search,
                  actions,
                ],
                const SizedBox(height: 16),
                Expanded(
                  child: Obx(() {
                    final c = controller;
                    if (c.loading.value) {
                      return const Center(
                        child: MahekLoader(
                          message: 'Loading applicants…',
                          size: 48,
                        ),
                      );
                    }
                    if (c.error.isNotEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(c.error.value),
                            TextButton(
                              onPressed: c.reload,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }
                    final rows = c.results;
                    final grid = c.grid.value;
                    final columns = grid
                        ? ((box.maxWidth + 16) / 336).floor().clamp(1, 6)
                        : 1;
                    final busy = c.busy.value;
                    return ListView.builder(
                      padding: const EdgeInsets.only(bottom: 88),
                      itemCount: rows.isEmpty
                          ? 1
                          : (rows.length / columns).ceil(),
                      itemBuilder: (context, index) {
                        if (rows.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Text(
                              c.search.value.trim().isEmpty
                                  ? 'No applicants yet. Select Add Applicant to begin.'
                                  : 'No matching applicants.',
                              textAlign: TextAlign.center,
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var col = 0; col < columns; col++) ...[
                                if (col > 0) const SizedBox(width: 16),
                                Expanded(
                                  child: index * columns + col >= rows.length
                                      ? const SizedBox.shrink()
                                      : Builder(
                                          builder: (ctx) {
                                            final item =
                                                rows[index * columns + col];
                                            return PanApplicantCard(
                                              record: item,
                                              grid: grid,
                                              onView: busy
                                                  ? null
                                                  : () => _open(
                                                      ctx,
                                                      applicant: item,
                                                      viewOnly: true,
                                                    ),
                                              onEdit: busy
                                                  ? null
                                                  : () => _open(
                                                      ctx,
                                                      applicant: item,
                                                    ),
                                              onDelete: busy
                                                  ? null
                                                  : () => _delete(ctx, item),
                                            );
                                          },
                                        ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
