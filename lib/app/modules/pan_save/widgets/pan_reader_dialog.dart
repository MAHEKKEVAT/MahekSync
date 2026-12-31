import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../constant/toast_service.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/font_family.dart';
import '../../../utils/mahek_responsive.dart';
import '../services/pan_document_reader.dart';
import '../services/pan_extraction.dart';
import 'pan_review_dialog.dart';

class PanReaderDialog extends StatefulWidget {
  const PanReaderDialog({super.key, required this.current});
  final Map<String, String> current;
  @override
  State<PanReaderDialog> createState() => _PanReaderDialogState();
}

class _PanReaderDialogState extends State<PanReaderDialog>
    with SingleTickerProviderStateMixin {
  final documents = <PanDocument>[];
  final incoming = <PanDocument>[];
  late final void Function() stopDrop;
  late final animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  );
  String language = 'eng';
  PanDocType docType = PanDocType.aadhaar;
  double progressValue = 0.0;
  String? error, stage;
  bool picking = false, authorised = false;
  PanReadJob? job;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      stopDrop = watchPanDrop(receive);
    }
  }

  @override
  void dispose() {
    if (kIsWeb) stopDrop();
    animation.dispose();
    job?.cancel();
    release(documents);
    release(incoming);
    super.dispose();
  }

  void release(List<PanDocument> files) {
    for (final f in files) {
      f.release();
    }
    files.clear();
  }

  void showFailure(Object failure) {
    if (!mounted) return;
    final message = failure is FormatException
        ? failure.message
        : failedPanDocument;
    setState(() => error = message);
    ToastService().showErrorToast(message);
  }

  void receive(String name, Uint8List data, bool last) {
    if (!mounted || picking || job != null) {
      data.fillRange(0, data.length, 0);
      return;
    }
    try {
      if (name.isEmpty)
        throw const FormatException('Select up to six files totalling 32 MB.');
      incoming.add(PanDocument(name, data));
      if (last) {
        install(incoming.toList(), null);
        incoming.clear();
      }
    } catch (e) {
      data.fillRange(0, data.length, 0);
      release(incoming);
      showFailure(e);
    }
  }

  void install(List<PanDocument> picked, int? index) {
    final total = [...documents, ...picked];
    if (index != null) total.removeAt(index);
    if (total.length > maxFiles ||
        total.fold<int>(0, (n, f) => n + f.bytes.length) > maxSelection) {
      release(picked);
      throw const FormatException('Select up to six files totalling 32 MB.');
    }
    setState(() {
      if (index == null) {
        documents.addAll(picked);
      } else {
        documents[index].release();
        documents[index] = picked.single;
      }
      authorised = false;
      error = null;
    });
  }

  Future<void> browse([int? replace]) async {
    if (picking || job != null) return;
    setState(() => picking = true);
    try {
      final picked = await pickPanDocuments(
        multiple: replace == null,
        cancelled: () => !mounted,
      );
      if (!mounted) {
        release(picked);
        return;
      }
      if (picked.isNotEmpty) install(picked, replace);
    } catch (e) {
      showFailure(e);
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  void close() {
    job?.cancel();
    Navigator.pop(context);
    ToastService().showInfoToast(cancelledPanDocument);
  }

  Future<void> extract() async {
    if (job != null || picking || documents.isEmpty || !authorised) return;
    final currentJob = PanReadJob();
    setState(() {
      job = currentJob;
      stage = 'Reading document';
      progressValue = 0.05;
      error = null;
    });
    animation.repeat(reverse: true);
    List<PanExtraction> results;
    try {
      results = await currentJob.run(
        documents,
        language,
        (status) {
          if (mounted && stage != status) setState(() => stage = status);
        },
        docType: docType,
        onProgress: (value) {
          if (mounted) setState(() => progressValue = value);
        },
      );
    } catch (e) {
      if (mounted &&
          !(e is FormatException && e.message == cancelledPanDocument))
        showFailure(e);
      return;
    } finally {
      release(documents);
      release(incoming);
      if (mounted) {
        animation.stop();
        setState(() {
          stage = null;
          job = null;
          authorised = false;
        });
      }
    }
    if (!mounted) return;
    final conflict = results.any(
      (page) => page.values.entries.any((e) {
        final value = widget.current[e.key] ?? '';
        return value.trim().isNotEmpty && value != e.value;
      }),
    );
    Map<String, String>? changes = results.first.values;
    if (results.length > 1 || conflict) {
      changes = await showDialog<Map<String, String>>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            PanReviewDialog(pages: results, current: widget.current),
      );
    }
    if (!mounted) return;
    if (changes == null) {
      close();
      return;
    }
    final valid = PanExtraction.checked(changes);
    if (!mounted) return;
    Navigator.pop(context, valid.values);
  }

  Widget fileRow(int index, PanDocument file) => Card(
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 52,
            child: file.pdf
                ? const Icon(Icons.picture_as_pdf_outlined, size: 34)
                : ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      file.bytes,
                      fit: BoxFit.contain,
                      cacheWidth: 120,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: FontFamily.medium),
                ),
                Text(
                  '${(file.bytes.length / 1024).toStringAsFixed(1)} KB',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Replace file',
            onPressed: picking ? null : () => browse(index),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          IconButton(
            tooltip: 'Remove file',
            onPressed: picking
                ? null
                : () => setState(() {
                    documents.removeAt(index).release();
                    authorised = false;
                  }),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    ),
  );

  Widget progress() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Stack(
        alignment: Alignment.center,
        children: [
          const SizedBox.square(
            dimension: 70,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 34,
              color: AppThemeData.primary300,
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: animation,
              builder: (_, _) => Align(
                alignment: Alignment(0, animation.value * 2 - 1),
                child: Container(height: 2, color: AppThemeData.primary300),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      const Text(
        'Analyzing Document',
        style: TextStyle(fontFamily: FontFamily.bold, fontSize: 20),
      ),
      const SizedBox(height: 6),
      const Text('Extracting applicant information...'),
      const SizedBox(height: 22),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: progressValue > 0 ? progressValue : null,
          minHeight: 8,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        '${(progressValue * 100).round()}%',
        style: Theme.of(context).textTheme.labelMedium,
      ),
      const SizedBox(height: 8),
      Text(stage!, textAlign: TextAlign.center),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final small = MahekResponsive.isMobile(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) close();
      },
      child: Dialog(
        insetPadding: EdgeInsets.all(small ? 10 : 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(small ? 16 : 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (stage != null)
                  progress()
                else ...[
                  const Text(
                    'AI Document Reader',
                    style: TextStyle(fontFamily: FontFamily.bold, fontSize: 21),
                  ),
                  const SizedBox(height: 6),
                  const Text('Private Local OCR · Files stay on this device.'),
                  const SizedBox(height: 16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppThemeData.primary300.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppThemeData.primary300.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.file_upload_outlined,
                            size: 28,
                            color: AppThemeData.primary300,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            kIsWeb
                                ? 'Drop documents here or browse files'
                                : 'Select documents',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: FontFamily.medium,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'PDF, JPG, JPEG, PNG, WEBP · Up to 6 files, 32 MB total',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: picking ? null : () => browse(),
                            child: const Text('Browse Files'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (picking) const LinearProgressIndicator(),
                  for (final (i, doc) in documents.indexed) fileRow(i, doc),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: language,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Document language',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: 'eng', child: Text('English')),
                      if (kIsWeb ||
                          defaultTargetPlatform == TargetPlatform.android)
                        const DropdownMenuItem(
                          value: 'eng+hin',
                          child: Text('English + Hindi'),
                        ),
                      if (kIsWeb)
                        const DropdownMenuItem(
                          value: 'eng+guj',
                          child: Text('English + Gujarati'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) language = value;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<PanDocType>(
                    initialValue: docType,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Document',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final type in PanDocType.values)
                        DropdownMenuItem(value: type, child: Text(type.label)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => docType = value);
                    },
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'I am authorised to process these documents for one applicant.',
                    ),
                    value: authorised,
                    onChanged: (v) => setState(() => authorised = v == true),
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    TextButton(onPressed: close, child: const Text('Cancel')),
                    if (stage == null)
                      FilledButton(
                        onPressed: !authorised || picking || documents.isEmpty
                            ? null
                            : extract,
                        child: const Text('Extract Details'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
