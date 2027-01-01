import '../services/pan_native.dart'
    if (dart.library.js_interop) '../services/pan_web.dart'
    as files;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import 'package:image/image.dart' as img;
import '../../../constant/toast_service.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/font_family.dart';
import '../../../utils/mahek_responsive.dart';
import '../services/pan_compression_service.dart';

class _PdfPreview extends StatelessWidget {
  const _PdfPreview({required this.bytes});
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: Printing.raster(bytes, pages: [0], dpi: 72).first.then(
        (page) => page.toPng(),
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox(
            height: 140,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        return Container(
          height: 180,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.memory(snapshot.data!, fit: BoxFit.contain),
        );
      },
    );
  }
}

class _SplitPdfPanel extends StatefulWidget {
  const _SplitPdfPanel({this.applicantFirstName});
  final String? applicantFirstName;

  @override
  State<_SplitPdfPanel> createState() => _SplitPdfPanelState();
}

class _SplitPdfPanelState extends State<_SplitPdfPanel> {
  bool busy = false;
  int pages = 0;
  int done = 0;
  String? error;

  Future<void> _pickAndSplit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      pages = 0;
      done = 0;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      final picked = result?.files.single.bytes;
      if (picked == null || !mounted) return;
      final zipBytes = await splitPanPdfToZip(
        picked,
        onCount: (n) {
          if (mounted) setState(() => pages = n);
        },
        onPage: (d, _) {
          if (mounted) setState(() => done = d);
        },
        cancelled: () => !mounted,
      );
      if (!mounted) return;
      final first = (widget.applicantFirstName ?? '')
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final defaultStem =
          first.isNotEmpty ? '${first}_split_pages' : 'pan_split_pages';
      final controller = TextEditingController(text: defaultStem)
        ..selection = TextSelection.collapsed(offset: defaultStem.length);
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save ZIP As'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'File name',
              suffixText: '.zip',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Download'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (name == null || !mounted) return;
      final cleaned = name.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      if (cleaned.isEmpty) return;
      final finalName = cleaned.toLowerCase().endsWith('.zip')
          ? cleaned
          : '$cleaned.zip';
      await downloadPanFile(PanFile.pdf, zipBytes, filename: finalName);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException ? e.message : 'Split PDF failed.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppThemeData.primary300.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppThemeData.primary300.withValues(alpha: 0.25),
                ),
              ),
              child: const Icon(
                Icons.folder_zip_outlined,
                color: AppThemeData.primary300,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Split PDF (Every Page as ZIP)',
                    style: TextStyle(fontFamily: FontFamily.bold, fontSize: 17),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Upload a multi-page PDF to split each page into its own PDF inside a ZIP file.',
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: busy ? null : _pickAndSplit,
              icon: const Icon(Icons.folder_zip_outlined, size: 18),
              label: Text(
                busy && pages > 0
                    ? 'Splitting $done / $pages...'
                    : 'Select PDF & Split to ZIP',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PanCompressorDialog extends StatelessWidget {
  const PanCompressorDialog({super.key, this.applicantFirstName});
  final String? applicantFirstName;
  @override
  Widget build(BuildContext context) {
    final mobile = MahekResponsive.isMobile(context);
    final screen = MediaQuery.sizeOf(context);
    final wide = screen.width >= 900;
    final squareSize = (screen.height * 0.84).clamp(560.0, 820.0);
    return Dialog(
      insetPadding: EdgeInsets.all(mobile ? 10 : 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 100,
          minHeight: 100,
          maxWidth: wide ? squareSize : 820,
          maxHeight: wide ? squareSize : screen.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppThemeData.primary300.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppThemeData.primary300.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.compress_rounded,
                      color: AppThemeData.primary300,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'PAN File Compressor',
                      style: TextStyle(
                        fontFamily: FontFamily.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(mobile ? 10 : 20),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final split = box.maxWidth >= 660;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        SizedBox(
                          width: box.maxWidth,
                          child: const Text(
                            "Upload Applicant's Photo / Signature",
                            style: TextStyle(
                              fontFamily: FontFamily.medium,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        for (final type in PanFile.values)
                          SizedBox(
                            width: type == PanFile.pdf || !split
                                ? box.maxWidth
                                : (box.maxWidth - 16) / 2,
                            child: _FilePanel(
                              key: ValueKey(type),
                              type: type,
                              applicantFirstName: applicantFirstName,
                            ),
                          ),
                        SizedBox(
                          width: box.maxWidth,
                          child: _SplitPdfPanel(
                            applicantFirstName: applicantFirstName,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilePanel extends StatefulWidget {
  const _FilePanel({super.key, required this.type, this.applicantFirstName});
  final PanFile type;
  final String? applicantFirstName;
  @override
  State<_FilePanel> createState() => _FilePanelState();
}

class _FilePanelState extends State<_FilePanel> {
  PanFile get type => widget.type;
  bool get pdf => type == PanFile.pdf;
  bool get photo => type == PanFile.photo;
  Uint8List? source, output;
  double x = 0.5, y = 0.5, zoom = 1;
  int pages = 0;
  final budgets = <int>[];
  String? error, operation;

  void reset() {
    for (final bytes in [source, output]) {
      if (bytes != null && !pdf) {
        ResizeImage.resizeIfNeeded(
          bytes == source ? 1024 : null,
          null,
          MemoryImage(bytes),
        ).evict();
      }
    }
    source = output = null;
    error = null;
    x = y = 0.5;
    zoom = 1;
    pages = 0;
    budgets.clear();
  }

  @override
  void dispose() {
    reset();
    super.dispose();
  }

  Future<void> run(String label, Future<void> Function() action) async {
    if (operation != null) return;
    setState(() {
      operation = label;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      error = e is FormatException
          ? e.message
          : label == 'Downloading'
          ? 'Download failed. Check save permissions.'
          : label == 'Selecting'
          ? 'Could not read the file. Select a smaller file and retry.'
          : pdf
          ? 'Unable to read PDF. Use a valid, unlocked PDF that fits in memory.'
          : 'Unable to process the image. Try a smaller JPEG or PNG.';
      ToastService().showErrorToast(error!);
    } finally {
      if (mounted) setState(() => operation = null);
    }
  }

  Future<void> select() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: pdf
          ? ['pdf', 'jpg', 'jpeg', 'png', 'webp']
          : ['jpg', 'jpeg', 'png'],
      withData: false,
      withReadStream: true,
    );
    if (result == null) return;
    final file = result.files.single;
    try {
      if (!mounted) return;
      setState(reset);
      await readSelection(file);
      if (pdf &&
          source != null &&
          file.extension?.toLowerCase() != 'pdf') {
        final doc = pw.Document();
        final img = pw.MemoryImage(source!);
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain)),
          ),
        );
        final pdfBytes = await doc.save();
        if (mounted) setState(() => source = pdfBytes);
      }
    } finally {
      await files.releaseSelection(file);
    }
  }

  Future<void> readSelection(PlatformFile file) async {
    const maxBytes = 64 * 1024 * 1024;
    if (file.size > maxBytes) {
      throw const FormatException('File exceeds the 64 MB processing limit.');
    }
    final buffer = BytesBuilder(copy: false);
    if (file.readStream != null) {
      await for (final chunk in file.readStream!) {
        if (!mounted) return;
        if (buffer.length + chunk.length > maxBytes) {
          throw const FormatException('File is too large.');
        }
        buffer.add(chunk);
      }
    } else if (file.bytes != null) {
      buffer.add(Uint8List.fromList(file.bytes!));
    }
    final bytes = buffer.takeBytes();
    if (bytes.isEmpty) {
      throw const FormatException('The selected file is empty.');
    }
    if (pdf) {
      if (!String.fromCharCodes(bytes.take(8)).startsWith('%PDF-')) {
        throw const FormatException('Select a valid PDF.');
      }
    } else {
      final decoder = bytes.first == 255 ? img.JpegDecoder() : img.PngDecoder();
      final info = decoder.startDecode(bytes);
      if (info == null || info.width <= 0 || info.height <= 0) {
        throw const FormatException('Select a valid JPEG or PNG.');
      }
      if (info.width * info.height > 32000000) {
        throw const FormatException(
          'Image exceeds 32 megapixels. Select a smaller file.',
        );
      }
    }
    if (mounted) setState(() => source = bytes);
  }

  Future<void> compress() async {
    final data = source!;
    if (output != null && !pdf) MemoryImage(output!).evict();
    output = null;
    pages = 0;
    budgets.clear();
    if (mounted) setState(() {});
    final result = pdf
        ? await compressPanPdf(
            Uint8List.fromList(data),
            onCount: (count) {
              if (mounted) setState(() => pages = count);
            },
            onPage: (index, size) {
              if (mounted) setState(() => budgets.add(size));
            },
            cancelled: () => !mounted,
          )
        : await compressPanImage(data, type, (x: x, y: y, zoom: zoom));
    if (!mounted) return;
    if (result.length > 64 * 1024 * 1024) {
      throw const FormatException('Output exceeds the safe processing size.');
    }
    output = result;
    ToastService().showSuccessToast('Compression verified');
  }

  Widget slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> change,
  ) => Row(
    children: [
      SizedBox(width: 64, child: Text(label)),
      Expanded(
        child: Slider(
          min: min,
          max: max,
          label: label,
          value: value,
          onChanged: operation != null
              ? null
              : (v) => setState(() {
                  change(v);
                  if (output != null) MemoryImage(output!).evict();
                  output = null;
                }),
        ),
      ),
    ],
  );

  static const _pdfDocTypes = <(String label, String slug)>[
    ('AADHAR CARD', 'aadhar_card'),
    ('PAN CARD', 'pan_card'),
    ('PASSPORT', 'passport'),
    ('DRIVING LICENCE', 'driving_licence'),
    ('12TH MARKSHEET', '12th_marksheet'),
    ('LEAVING CERTIFICATE', 'leaving_certificate'),
  ];

  Future<void> _promptAndDownload({
    Uint8List? customBytes,
    String? customExt,
    String? customSuffix,
  }) async {
    final ext = customExt ?? type.filename.split('.').last;
    final first = (widget.applicantFirstName ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final isPdfDownload = pdf && customExt == null && customSuffix == null;
    String selectedSlug = _pdfDocTypes.first.$2;
    String buildStem(String slug) => first.isNotEmpty ? '${first}_$slug' : slug;

    final defaultStem = isPdfDownload
        ? buildStem(selectedSlug)
        : customSuffix != null
        ? (first.isNotEmpty ? '${first}_$customSuffix' : 'pan_$customSuffix')
        : first.isNotEmpty
        ? switch (type) {
            PanFile.photo => '${first}_passport_photo',
            PanFile.signature => '${first}_sign_photo',
            PanFile.pdf => buildStem(selectedSlug),
          }
        : type.filename.substring(0, type.filename.length - ext.length - 1);
    final controller = TextEditingController(text: defaultStem)
      ..selection = TextSelection.collapsed(offset: defaultStem.length);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.primary.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.save_alt_rounded,
                  size: 20,
                  color: Theme.of(ctx).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              const Text('Save File As'),
            ],
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'File name',
                    suffixText: '.$ext',
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onSubmitted: (v) => Navigator.pop(ctx, v),
                ),
                if (isPdfDownload) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedSlug,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Document Type',
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: [
                      for (final item in _pdfDocTypes)
                        DropdownMenuItem(
                          value: item.$2,
                          child: Text(item.$1),
                        ),
                    ],
                    onChanged: (slug) {
                      if (slug == null) return;
                      setDialogState(() {
                        selectedSlug = slug;
                        final stem = buildStem(slug);
                        controller.text = stem;
                        controller.selection = TextSelection.collapsed(
                          offset: stem.length,
                        );
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, controller.text),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Download'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (name == null || !mounted) return;
    final cleaned = name.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    if (cleaned.isEmpty) return;
    final finalName = cleaned.toLowerCase().endsWith('.$ext')
        ? cleaned
        : '$cleaned.$ext';
    await run(
      'Downloading',
      () => downloadPanFile(
        type,
        customBytes ?? output!,
        filename: finalName,
      ),
    );
  }

  Future<void> _splitPdfToZip() async {
    if (source == null) return;
    Uint8List? zipBytes;
    await run('Splitting PDF', () async {
      zipBytes = await splitPanPdfToZip(
        source!,
        onCount: (n) => setState(() {
          pages = n;
          budgets.clear();
        }),
        onPage: (_, size) => setState(() => budgets.add(size)),
        cancelled: () => !mounted,
      );
    });
    if (zipBytes != null && mounted) {
      await _promptAndDownload(
        customBytes: zipBytes,
        customExt: 'zip',
        customSuffix: 'split_pages',
      );
    }
  }

  Widget preview(Uint8List data) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: type.width.toDouble()),
    child: AspectRatio(
      aspectRatio: type.width / type.height,
      child: ClipRect(
        child: ColoredBox(
          color: Colors.white,
          child: Transform.scale(
            scale: photo && output == null ? zoom : 1,
            alignment: Alignment(x * 2 - 1, y * 2 - 1),
            child: Image.memory(
              data,
              cacheWidth: output == null ? 1024 : null,
              fit: photo ? BoxFit.cover : BoxFit.contain,
              alignment: Alignment(x * 2 - 1, y * 2 - 1),
              errorBuilder: (_, _, _) => const Center(
                child: Text(
                  'Preview unavailable',
                  style: TextStyle(color: Colors.black),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  String size(int bytes) => '${(bytes / 1024).toStringAsFixed(2)} KB';
  @override
  Widget build(BuildContext context) {
    final busy = operation != null;
    final saving = output == null
        ? 0.0
        : 100 * (1 - output!.length / source!.length);
    final title = pdf
        ? "Upload Applicant's Supporting Documents"
        : 'Upload ${type.label}';
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.18),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontFamily: FontFamily.bold, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(
              pdf
                  ? 'PDF / Image  •  ≤ 300 KB total. Exports as PDF.'
                  : 'JPEG  •  ${type.width} × ${type.height} px  •  200 DPI  •  ≤ ${type.kb} KB',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  onPressed: busy ? null : () => run('Selecting', select),
                  label: Text(
                    pdf ? 'Select PDF Document' : 'Select ${type.label}',
                  ),
                ),
                if (source != null || error != null)
                  TextButton(
                    onPressed: busy ? null : () => setState(reset),
                    child: const Text('Reset'),
                  ),
              ],
            ),
            if (source != null) ...[
              const SizedBox(height: 12),
              Text('Original  ${size(source!.length)}'),
              if (pdf) ...[
                const SizedBox(height: 12),
                _PdfPreview(bytes: Uint8List.fromList(output ?? source!)),
              ],
              if (!pdf) ...[
                const SizedBox(height: 12),
                Center(child: preview(output ?? source!)),
                if (photo) ...[
                  slider('Zoom', zoom, 1, 3, (v) => zoom = v),
                  slider('Left/right', x, 0, 1, (v) => x = v),
                  slider('Up/down', y, 0, 1, (v) => y = v),
                ],
              ],
              if (pages > 0) Text('$pages pages'),
              if (budgets.isNotEmpty)
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    for (final (i, b) in budgets.indexed)
                      Text('Page ${i + 1} · ${size(b)} ✓'),
                  ],
                ),
              if (busy) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: pdf && pages > 0 && budgets.length < pages
                      ? budgets.length / pages
                      : null,
                ),
                Text(
                  pdf && pages > 0 && budgets.length == pages
                      ? 'Verifying PDF…'
                      : '$operation…',
                ),
              ],
              if (output != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Verified  •  ${size(output!.length)}  •  ${saving.abs().toStringAsFixed(1)}% ${saving < 0 ? 'larger' : 'smaller'}',
                  style: const TextStyle(
                    fontFamily: FontFamily.medium,
                    color: AppThemeData.success400,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: busy ? null : () => run('Compressing', compress),
                    child: Text(pdf ? 'Compress PDF' : 'Compress'),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy || output == null
                        ? null
                        : () => _promptAndDownload(),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(pdf ? 'Download PDF' : 'Download'),
                  ),
                ],
              ),
            ],
            if (busy && source == null) const LinearProgressIndicator(),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}
