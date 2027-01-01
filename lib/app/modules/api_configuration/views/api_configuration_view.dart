import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/font_family.dart';
import '../../../utils/mahek_responsive.dart';
import '../controllers/api_configuration_controller.dart';

class ApiConfigurationView extends GetView<ApiConfigurationController> {
  const ApiConfigurationView({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = MahekResponsive.isMobile(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Obx(
        () => SingleChildScrollView(
          padding: EdgeInsets.all(compact ? 16 : 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      const Text(
                        'API Configuration',
                        style: TextStyle(
                          fontFamily: FontFamily.bold,
                          fontSize: 24,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _addDialog(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add API Key'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (controller.loading.value) const LinearProgressIndicator(),
                  if (controller.error.value.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        controller.error.value,
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  LayoutBuilder(
                    builder: (context, box) {
                      final columns = box.maxWidth >= 760;
                      final width = columns
                          ? (box.maxWidth - 16) / 2
                          : box.maxWidth;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          for (final entry in controller.entries)
                            SizedBox(
                              width: width,
                              child: _ApiCard(
                                entry: entry,
                                controller: controller,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addDialog(BuildContext context) async {
    final form = GlobalKey<FormState>();
    final name = TextEditingController();
    final document = TextEditingController();
    final field = TextEditingController();
    final key = TextEditingController();
    bool busy = false;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, setState) => AlertDialog(
          title: const Text('Add API Key'),
          content: SizedBox(
            width: 410,
            child: Form(
              key: form,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in [
                      (name, 'API Name'),
                      (document, 'Document Name'),
                      (field, 'Field Name'),
                      (key, 'API Key'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextFormField(
                          controller: item.$1,
                          obscureText: identical(item.$1, key),
                          decoration: InputDecoration(
                            labelText: item.$2,
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Required'
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      setState(() => busy = true);
                      try {
                        await controller.add(
                          name.text,
                          document.text,
                          field.text,
                          key.text,
                        );
                        if (dialog.mounted) Navigator.pop(dialog);
                      } catch (_) {
                        if (dialog.mounted) setState(() => busy = false);
                      }
                    },
              child: Text(busy ? 'Adding…' : 'Add'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    document.dispose();
    field.dispose();
    key.dispose();
  }
}

class _ApiCard extends StatefulWidget {
  const _ApiCard({required this.entry, required this.controller});
  final ApiEntry entry;
  final ApiConfigurationController controller;
  @override
  State<_ApiCard> createState() => _ApiCardState();
}

class _ApiCardState extends State<_ApiCard> {
  late final TextEditingController key;
  late final Worker savedKeyListener;
  late String lastSavedKey;
  @override
  void initState() {
    super.initState();
    key = TextEditingController(text: widget.entry.key.value);
    lastSavedKey = widget.entry.savedKey.value;
    key.addListener(() => widget.entry.key.value = key.text);
    savedKeyListener = ever<String>(widget.entry.savedKey, (value) {
      if (mounted && (key.text.isEmpty || key.text == lastSavedKey)) {
        key.text = value;
      }
      lastSavedKey = value;
    });
  }

  @override
  void dispose() {
    savedKeyListener.dispose();
    key.dispose();
    super.dispose();
  }

  Future<void> confirm(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save API key?'),
        content: Text('Update ${widget.entry.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (yes == true) await widget.controller.save(widget.entry);
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final color = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Theme.of(context).dividerColor.withValues(alpha: .45),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  entry.document == 'googleMapApi'
                      ? Icons.map_outlined
                      : Icons.key_rounded,
                  color: AppThemeData.primary300,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entry.name,
                    style: const TextStyle(
                      fontFamily: FontFamily.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Obx(
              () => TextField(
                controller: key,
                obscureText: !entry.visible.value,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'API key',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: entry.visible.value ? 'Hide key' : 'Show key',
                    onPressed: () => entry.visible.toggle(),
                    icon: Icon(
                      entry.visible.value
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 9),
            Obx(() {
              final status = entry.status.value;
              final shade = switch (status) {
                ApiStatus.working => Colors.green,
                ApiStatus.failed => color.error,
                ApiStatus.checking => Colors.amber,
                ApiStatus.missing => Colors.grey,
                ApiStatus.untested => Colors.orange,
              };
              final label = switch (status) {
                ApiStatus.working => 'Working',
                ApiStatus.failed => 'Not Working',
                ApiStatus.checking => 'Checking...',
                ApiStatus.missing => 'Not Configured',
                ApiStatus.untested => 'Not Tested',
              };
              return Row(
                children: [
                  CircleAvatar(radius: 4, backgroundColor: shade),
                  const SizedBox(width: 7),
                  Text(label, style: TextStyle(fontSize: 12, color: shade)),
                  if (entry.lastTested.value != null) ...[
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Last tested ${DateFormat('dd MMM yyyy, HH:mm').format(entry.lastTested.value!)}',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ],
              );
            }),
            const SizedBox(height: 14),
            Obx(
              () => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed:
                        entry.busy.value ||
                            entry.key.value.trim() == entry.savedKey.value
                        ? null
                        : () => confirm(context),
                    child: const Text('Save'),
                  ),
                  OutlinedButton(
                    onPressed:
                        entry.busy.value ||
                            entry.savedKey.value.isEmpty ||
                            entry.key.value.trim() != entry.savedKey.value
                        ? null
                        : () => widget.controller.test(entry),
                    child: const Text('Test Connection'),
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
