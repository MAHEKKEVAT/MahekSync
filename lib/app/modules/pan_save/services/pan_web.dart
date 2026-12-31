import 'package:file_picker/file_picker.dart';
import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;
import 'pan_compression_service.dart';

@JS('panTools.image')
external JSPromise<JSUint8Array> _image(
  JSUint8Array data,
  int width,
  int height,
  int limit,
  bool cover,
  double x,
  double y,
  double zoom,
);
@JS('panTools.load')
external JSPromise<_Document> _load(JSUint8Array data);
extension type _Document(JSObject _) implements JSObject {
  external int get numPages;
  external JSPromise<_Page> render(int index, bool verify);
  external JSPromise<JSAny?> destroy();
}
extension type _Page(JSObject _) implements JSObject {
  external double get width;
  external double get height;
  external JSPromise<JSUint8Array> jpeg(int quality);
  external void release();
}

Future<Uint8List> imageBytes(
  Uint8List source,
  PanFile type,
  CropSettings crop,
) async {
  final data = await _image(
    source.toJS,
    type.width,
    type.height,
    type.kb * 1024,
    type == PanFile.photo,
    crop.x,
    crop.y,
    crop.zoom,
  ).toDart;
  return data.toDart;
}

Stream<PanPage> pages(
  Uint8List bytes,
  void Function(int) onCount, {
  bool verify = false,
}) async* {
  final doc = await _load(bytes.toJS).toDart;
  try {
    onCount(doc.numPages);
    for (int i = 1; i <= doc.numPages; i++) {
      final page = await doc.render(i, verify).toDart;
      try {
        yield (
          width: page.width,
          height: page.height,
          encode: (int quality) async =>
              (await page.jpeg(quality).toDart).toDart,
        );
      } finally {
        page.release();
      }
    }
  } finally {
    await doc.destroy().toDart;
  }
}

Future<void> releaseSelection(PlatformFile file) async {
  // Browser selections are streams. Drop a fallback byte buffer if provided.
  if (file.bytes != null) {
    file.bytes!.fillRange(0, file.bytes!.length, 0);
  }
}

Future<void> download(
  PanFile type,
  Uint8List bytes, {
  String? filename,
}) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(
      type: type == PanFile.pdf ? 'application/pdf' : 'image/jpeg',
    ),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = (filename != null && filename.isNotEmpty)
        ? filename
        : type.filename;
  try {
    web.document.body!.appendChild(anchor);
    anchor.click();
  } finally {
    anchor.remove();
    Timer(const Duration(seconds: 1), () => web.URL.revokeObjectURL(url));
  }
}
