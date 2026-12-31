import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:printing/printing.dart';
import 'package:file_picker/file_picker.dart';
import 'pan_compression_service.dart';

Future<void> releaseSelection(PlatformFile file) async {
  if (file.path == null || !(Platform.isIOS || Platform.isAndroid)) return;
  final selected = File(file.path!);
  if (selected.path.contains('/../') || selected.path.contains('/./')) return;
  final cache = await getTemporaryDirectory();
  final pickerDir = Directory('${cache.path}/file_picker');
  final temp = Directory.systemTemp;
  // Only the selected picker copy may be removed. Never clear the shared cache.
  final androidCopy =
      Platform.isAndroid &&
      selected.parent.parent.path == pickerDir.path &&
      RegExp(r'^\d+$').hasMatch(
        selected.parent.uri.pathSegments.where((p) => p.isNotEmpty).last,
      );
  final iosCopy = Platform.isIOS && selected.path.startsWith('${temp.path}/');
  if ((androidCopy || iosCopy) && await selected.exists()) {
    // Skip links and paths that resolve outside the picker directory.
    if (await selected.resolveSymbolicLinks() == selected.path) {
      await selected.delete();
    }
  }
}

Future<void> download(
  PanFile type,
  Uint8List bytes, {
  String? filename,
}) async {
  final saved = await FilePicker.platform.saveFile(
    fileName: (filename != null && filename.isNotEmpty)
        ? filename
        : type.filename,
    bytes: bytes,
    type: FileType.custom,
    allowedExtensions: [type.filename.split('.').last],
  );
  if (saved == null) throw const FormatException('Save cancelled.');
}

Future<Uint8List> imageBytes(
  Uint8List source,
  PanFile type,
  CropSettings crop,
) => compute(_encode, (source, type, crop));

Uint8List _encode((Uint8List, PanFile, CropSettings) request) {
  final (source, type, crop) = request;
  final image = img.decodeImage(source, frame: 0);
  if (image == null) throw const FormatException('Invalid image.');
  final input = img.bakeOrientation(image);
  final w = type.width, h = type.height;
  final photo = type == PanFile.photo;
  final fit = photo
      ? math.max(w / input.width, h / input.height) * crop.zoom
      : math.min(w / input.width, h / input.height);
  final cw = photo ? (w / fit).round().clamp(1, input.width) : input.width;
  final ch = photo ? (h / fit).round().clamp(1, input.height) : input.height;
  final region = photo
      ? img.copyCrop(
          input,
          x: ((input.width - cw) * crop.x).round(),
          y: ((input.height - ch) * crop.y).round(),
          width: cw,
          height: ch,
        )
      : input;
  final white = img.fill(
    img.Image(width: cw, height: ch),
    color: img.ColorRgb8(255, 255, 255),
  );
  img.compositeImage(white, region.convert(format: img.Format.uint8));
  final tw = photo ? w : (cw * fit).round().clamp(1, w);
  final th = photo ? h : (ch * fit).round().clamp(1, h);
  final canvas = img.fill(
    img.Image(width: w, height: h),
    color: img.ColorRgb8(255, 255, 255),
  );
  img.compositeImage(
    canvas,
    img.copyResize(
      white,
      width: tw,
      height: th,
      interpolation: img.Interpolation.average,
    ),
    dstX: (w - tw) ~/ 2,
    dstY: (h - th) ~/ 2,
  );
  for (var quality = 96; quality >= 36; quality -= 5) {
    final jpg = img.encodeJpg(canvas, quality: quality);
    if (jpg.length <= type.kb * 1024) return jpg;
  }
  throw const FormatException('Image exceeds the size limit.');
}

Uint8List _pageJpeg((int, int, Uint8List, int) args) {
  final (w, h, pixels, quality) = args;
  final image = img.Image.fromBytes(
    width: w,
    height: h,
    bytes: pixels.buffer,
    bytesOffset: pixels.offsetInBytes,
    numChannels: 4,
  );
  final white = img.fill(
    img.Image(width: w, height: h),
    color: img.ColorRgb8(255, 255, 255),
  );
  img.compositeImage(white, image);
  return img.encodeJpg(white, quality: quality);
}

Stream<PanPage> pages(
  Uint8List bytes,
  void Function(int) onCount, {
  bool verify = false,
}) async* {
  // Count at thumbnail resolution. Request one full-size frame at a time
  // so the renderer cannot queue all pages while a JPEG is being encoded.
  final pages = <({double width, double height})>[];
  await for (final frame in Printing.raster(
    bytes,
    dpi: 36,
  ).timeout(const Duration(seconds: 30))) {
    if (frame.width <= 0 ||
        frame.height <= 0 ||
        frame.width * frame.height > 1000000) {
      throw const FormatException('Page too large to process safely.');
    }
    pages.add((width: frame.width * 2.0, height: frame.height * 2.0));
  }
  onCount(pages.length);
  for (final (index, size) in pages.indexed) {
    if (verify) {
      yield (
        width: size.width,
        height: size.height,
        encode: (_) => throw StateError('Verification pass'),
      );
      continue;
    }
    final frame = await Printing.raster(
      bytes,
      pages: [index],
      dpi: 144,
    ).single.timeout(const Duration(seconds: 30));
    yield (
      width: frame.width / 2,
      height: frame.height / 2,
      encode: (int quality) => compute(_pageJpeg, (
        frame.width,
        frame.height,
        frame.pixels,
        quality,
      )),
    );
  }
}
