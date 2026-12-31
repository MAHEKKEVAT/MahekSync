import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:printing/printing.dart';
import 'pan_document_reader.dart';
import 'pan_extraction.dart';

const _recognizer = MethodChannel('maheksync/pan_reader');
void Function() watchDrop(DropHandler receive) => () {};
void stopReader(int id) {
  if (Platform.isAndroid || Platform.isIOS) {
    unawaited(_recognizer.invokeMethod<void>('cancel', id).catchError((_) {}));
  }
}

Uint8List _prepare((Uint8List, int, int) source) {
  final (bytes, w, h) = source;
  final image = w > 0
      ? img.Image.fromBytes(
          width: w,
          height: h,
          numChannels: 4,
          bytes: bytes.buffer,
          bytesOffset: bytes.offsetInBytes,
        )
      : img.decodeImage(bytes, frame: 0);
  if (image == null) throw const FormatException(unclearPanDocument);
  final oriented = img.bakeOrientation(image);
  final longest = math.max(oriented.width, oriented.height);
  if (longest < 480 ||
      math.min(oriented.width, oriented.height) < 190 ||
      longest > 10000 ||
      oriented.width * oriented.height > 24000000) {
    throw const FormatException(unclearPanDocument);
  }
  final scaled = longest > 2200
      ? img.copyResize(
          oriented,
          width: (oriented.width * 2200 / longest).round(),
        )
      : oriented;
  final canvas = img.fill(
    img.Image(width: scaled.width, height: scaled.height),
    color: img.ColorRgb8(255, 255, 255),
  );
  img.compositeImage(canvas, scaled);
  final small = img.copyResize(
    canvas,
    width: (canvas.width * math.min(1, 1050 / longest)).round().clamp(
      1,
      canvas.width,
    ),
  );
  final grey = img.grayscale(small);
  double sharpness = 0, brightness = 0;
  int edges = 0, border = 0;
  for (int y = 1; y < grey.height - 1; y++) {
    for (int x = 1; x < grey.width - 1; x++) {
      final value = grey.getPixel(x, y).r;
      final delta =
          (4 * value -
                  grey.getPixel(x - 1, y).r -
                  grey.getPixel(x + 1, y).r -
                  grey.getPixel(x, y - 1).r -
                  grey.getPixel(x, y + 1).r)
              .abs();
      brightness += value;
      sharpness += delta * delta;
      if (delta > 45) {
        edges++;
        if (x <= 2 || y <= 2 || x >= grey.width - 3 || y >= grey.height - 3)
          border++;
      }
    }
  }
  final size = (grey.width - 2) * (grey.height - 2);
  if (brightness / size < 30 ||
      brightness / size > 254.85 ||
      edges < 90 ||
      sharpness / size < 14 ||
      border > math.max(45, edges * 0.07)) {
    throw const FormatException(unclearPanDocument);
  }
  return img.encodePng(canvas, level: 1);
}

Future<List<PageText>> readPages(
  int id,
  PanDocument file,
  String language,
  void Function(int, int, int) progress,
  bool Function() cancelled,
) async {
  if (!Platform.isAndroid && !Platform.isIOS)
    throw const FormatException('Open the document reader on mobile or web.');
  final pages = <PageText>[];
  Future<void> process(
    Uint8List data,
    int w,
    int h,
    int index,
    int count,
    String? embedded,
  ) async {
    progress(1, index, count);
    final png = await compute(_prepare, (data, w, h));
    try {
      if (cancelled()) throw const FormatException(cancelledPanDocument);
      progress(2, index, count);
      if (embedded != null &&
          embedded.trim().length >= 8 &&
          !embedded.contains('�')) {
        pages.add((text: embedded, skipped: false));
        return;
      }
      final text = await _recognizer.invokeMethod<String>('recognize', {
        'id': id,
        'bytes': png,
        'language': language,
      });
      if (text == null ||
          RegExp(r'[\p{L}0-9]', unicode: true).allMatches(text).length < 5) {
        throw const FormatException(unclearPanDocument);
      }
      pages.add((text: text, skipped: text.contains('�')));
    } finally {
      png.fillRange(0, png.length, 0);
    }
  }

  if (!file.pdf) {
    await process(file.bytes, 0, 0, 1, 1, null);
  } else {
    final embedded = await _recognizer.invokeListMethod<String>('pdf', {
      'id': id,
      'bytes': file.bytes,
    });
    if (embedded == null || embedded.isEmpty || embedded.length > 12) {
      throw const FormatException('Choose an unlocked PDF with 1–12 pages.');
    }
    for (final (i, text) in embedded.indexed) {
      if (cancelled()) throw const FormatException(cancelledPanDocument);
      final frame = await Printing.raster(
        file.bytes,
        pages: [i],
        dpi: 150,
      ).single;
      try {
        await process(
          frame.pixels,
          frame.width,
          frame.height,
          i + 1,
          embedded.length,
          text,
        );
      } finally {
        frame.pixels.fillRange(0, frame.pixels.length, 0);
      }
    }
  }
  return pages;
}
