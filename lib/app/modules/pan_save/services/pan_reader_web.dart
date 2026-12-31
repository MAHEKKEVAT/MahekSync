import 'dart:convert';
import 'dart:js_interop';
import 'pan_document_reader.dart';
import 'pan_extraction.dart';

@JS('panReader.read')
external JSPromise<JSString> _read(
  int id,
  JSUint8Array data,
  bool pdf,
  String languages,
  JSFunction stage,
);
@JS('panReader.cancel')
external void stopReader(int id);
@JS('panReader.drop')
external JSFunction _watch(JSFunction handler);

void Function() watchDrop(DropHandler receive) {
  final dispose = _watch(
    ((JSString name, JSUint8Array bytes, JSBoolean last) {
      receive(name.toDart, bytes.toDart, last.toDart);
    }).toJS,
  );
  return () => dispose.callAsFunction();
}

Future<List<PageText>> readPages(
  int id,
  PanDocument file,
  String language,
  void Function(int, int, int) progress,
  bool Function() cancelled,
) async {
  final json = (await _read(
    id,
    file.bytes.toJS,
    file.pdf,
    language,
    progress.toJS,
  ).toDart).toDart;
  switch (json) {
    case 'unclear':
      throw const FormatException(unclearPanDocument);
    case 'password':
      throw const FormatException('Select an unlocked PDF.');
    case 'pages':
      throw const FormatException('Select a PDF with 1–12 pages.');
    case 'failed':
      throw const FormatException(failedPanDocument);
  }
  final data = jsonDecode(json) as List;
  return [
    for (final page in data)
      (text: page['text'] as String, skipped: page['skipped'] as bool),
  ];
}
