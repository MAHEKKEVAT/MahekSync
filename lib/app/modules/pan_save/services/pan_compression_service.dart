import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:image/image.dart' as img;
import 'pan_native.dart'
    if (dart.library.js_interop) 'pan_web.dart'
    as platform;

enum PanFile {
  photo('Photo', 'pan_photo.jpg', 197, 276, 50),
  signature('Signature', 'pan_signature.jpg', 354, 157, 20),
  pdf('PDF', 'pan_supporting_documents.pdf', 0, 0, 300);

  const PanFile(this.label, this.filename, this.width, this.height, this.kb);
  final String label, filename;
  final int width, height, kb;
}

typedef PanPage = ({
  double width,
  double height,
  Future<Uint8List> Function(int) encode,
});
typedef CropSettings = ({double x, double y, double zoom});

Future<void> downloadPanFile(
  PanFile type,
  Uint8List bytes, {
  String? filename,
}) => platform.download(type, bytes, filename: filename);

Future<Uint8List> compressPanImage(
  Uint8List source,
  PanFile type,
  CropSettings crop,
) async {
  var jpeg = await platform.imageBytes(source, type, crop);
  if (jpeg.length < 20 || jpeg[0] != 255 || jpeg[1] != 216) {
    throw const FormatException('Unable to verify JPEG.');
  }
  // Some browser encoders omit APP0 or emit only EXIF. Insert a JFIF
  // segment before the first marker in that case.
  if (jpeg[2] != 255 ||
      jpeg[3] != 224 ||
      String.fromCharCodes(jpeg.sublist(6, 10)) != 'JFIF') {
    jpeg = Uint8List.fromList([
      255,
      216,
      255,
      224,
      0,
      16,
      74,
      70,
      73,
      70,
      0,
      1,
      1,
      1,
      0,
      200,
      0,
      200,
      0,
      0,
      ...jpeg.skip(2),
    ]);
  }
  // JFIF APP0 units, X density and Y density (big endian dots per inch).
  jpeg.setRange(13, 18, [1, 0, 200, 0, 200]);
  final decoded = img.decodeJpg(jpeg);
  if (decoded == null ||
      decoded.width != type.width ||
      decoded.height != type.height ||
      decoded.numChannels != 3 ||
      jpeg.length > type.kb * 1024 ||
      jpeg[13] != 1 ||
      ByteData.sublistView(jpeg).getUint16(14) != 200 ||
      ByteData.sublistView(jpeg).getUint16(16) != 200) {
    throw const FormatException('JPEG verification failed. Try another image.');
  }
  return jpeg;
}

void _addPage(pw.Document doc, PanPage page, Uint8List bytes) {
  final image = pw.MemoryImage(bytes);
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat(page.width, page.height, marginAll: 0),
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Image(
        image,
        width: page.width,
        height: page.height,
        fit: pw.BoxFit.fill,
      ),
    ),
  );
}

Future<Uint8List> compressPanPdf(
  Uint8List input, {
  required void Function(int) onCount,
  required void Function(int, int) onPage,
  required bool Function() cancelled,
}) async {
  const limit = 300 * 1024;
  var expected = 0;
  final output = pw.Document();
  final sizes = <({double width, double height})>[];
  await for (final page in platform.pages(input, (count) {
    expected = count;
    onCount(count);
  })) {
    if (cancelled()) throw const FormatException('Processing cancelled.');
    final pageCount = expected > 0 ? expected : 1;
    final perPageLimit = ((limit - 4096) ~/ pageCount).clamp(8 * 1024, limit);
    Uint8List? selected;
    for (final quality in [92, 82, 72, 62, 52, 42, 32, 24, 16]) {
      if (cancelled()) throw const FormatException('Processing cancelled.');
      final jpeg = await page.encode(quality);
      if (jpeg.length > perPageLimit) continue;
      // Measure each embedded page including resources and standalone PDF overhead.
      final single = pw.Document();
      _addPage(single, page, jpeg);
      final size = (await single.save()).length;
      if (size <= perPageLimit) {
        selected = jpeg;
        onPage(sizes.length + 1, size);
        break;
      }
    }
    if (selected == null) {
      throw FormatException(
        'Page ${sizes.length + 1} exceeds ${(perPageLimit / 1024).round()} KB at the minimum quality. Try a smaller scan.',
      );
    }
    if (sizes.length >= 200) {
      throw const FormatException('PDF exceeds the 200 page safety limit.');
    }
    sizes.add((width: page.width, height: page.height));
    _addPage(output, page, selected);
    if (cancelled()) throw const FormatException('Processing cancelled.');
  }
  if (sizes.isEmpty) throw const FormatException('No readable PDF pages.');
  if (expected != sizes.length) {
    throw const FormatException('Not all PDF pages rendered.');
  }
  final bytes = await output.save();
  if (bytes.length > limit) {
    throw const FormatException('PDF exceeds the 300 KB size limit.');
  }
  var count = 0;
  await for (final page in platform.pages(bytes, (_) {}, verify: true)) {
    if (cancelled() ||
        count >= sizes.length ||
        (page.width - sizes[count].width).abs() > 1 ||
        (page.height - sizes[count].height).abs() > 1) {
      throw const FormatException('PDF page verification failed.');
    }
    count++;
  }
  if (count != sizes.length) {
    throw const FormatException('PDF page count changed.');
  }
  return bytes;
}

Future<Uint8List> splitPanPdfToZip(
  Uint8List input, {
  required void Function(int) onCount,
  required void Function(int, int) onPage,
  required bool Function() cancelled,
}) async {
  final archive = Archive();
  var index = 0;
  await for (final page in platform.pages(input, onCount)) {
    if (cancelled()) throw const FormatException('Processing cancelled.');
    final jpeg = await page.encode(85);
    final single = pw.Document();
    _addPage(single, page, jpeg);
    final pdfBytes = await single.save();
    index++;
    archive.addFile(
      ArchiveFile('page_$index.pdf', pdfBytes.length, pdfBytes),
    );
    onPage(index, pdfBytes.length);
  }
  if (index == 0) throw const FormatException('No readable PDF pages.');
  final encoded = ZipEncoder().encode(archive);
  if (encoded == null) throw const FormatException('Failed to create ZIP.');
  return Uint8List.fromList(encoded);
}
