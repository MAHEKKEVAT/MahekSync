import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import '../../../constant/collection_name.dart';
import '../../../constant/constants.dart';
import 'pan_fields.dart';
import 'pan_native.dart' if (dart.library.js_interop) 'pan_web.dart' as files;
import 'pan_reader_native.dart'
    if (dart.library.js_interop) 'pan_reader_web.dart'
    as platform;
import 'pan_extraction.dart';

const extensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];
const maxSelection = 32 * 1024 * 1024;
const maxFiles = 6;

enum PanDocType {
  aadhaar('Aadhaar Card'),
  pan('PAN Card'),
  passport('Passport');

  const PanDocType(this.label);
  final String label;
}

const _panOnlyKeys = {
  'panNumber',
  'fatherLastName',
  'fatherFirstName',
  'fatherMiddleName',
  'motherLastName',
  'motherFirstName',
  'motherMiddleName',
};

const _passportOnlyKeys = {
  'passportNumber',
  'taxpayerIdentificationNumber',
};

class PanDocument {
  PanDocument(this.name, this.bytes) {
    final ext = name.split('.').last.toLowerCase();
    if (!extensions.contains(ext) ||
        bytes.length < 12 ||
        bytes.length > maxSelection) {
      throw const FormatException(
        'Select a PDF, JPEG, PNG or WEBP within 32 MB.',
      );
    }
    if (pdf) {
      if (!String.fromCharCodes(bytes.take(8)).startsWith('%PDF-'))
        throw const FormatException('Invalid PDF.');
    } else {
      final decoder = switch (ext) {
        'webp' => img.WebPDecoder(),
        'png' => img.PngDecoder(),
        _ => img.JpegDecoder(),
      };
      final info = decoder.startDecode(bytes);
      if (info == null ||
          info.width <= 0 ||
          info.height <= 0 ||
          info.width * info.height > 24000000) {
        throw const FormatException(
          'Select a valid image up to 24 megapixels.',
        );
      }
    }
  }
  final String name;
  final Uint8List bytes;
  bool get pdf => name.toLowerCase().endsWith('.pdf');
  void release() => bytes.fillRange(0, bytes.length, 0);
}

Future<List<PanDocument>> pickPanDocuments({
  required bool multiple,
  required bool Function() cancelled,
}) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: extensions,
    allowMultiple: multiple,
    withData: false,
    withReadStream: true,
  );
  if (result == null) return [];
  final documents = <PanDocument>[];
  try {
    if (result.files.length > maxFiles ||
        result.files.fold<int>(0, (sum, f) => sum + f.size) > maxSelection) {
      throw const FormatException('Select up to six files totalling 32 MB.');
    }
    for (final file in result.files) {
      final buffer = BytesBuilder(copy: false);
      if (file.readStream != null) {
        await for (final chunk in file.readStream!) {
          if (cancelled()) throw const FormatException(cancelledPanDocument);
          if (buffer.length + chunk.length > maxSelection)
            throw const FormatException('File is too large.');
          buffer.add(chunk);
        }
      } else if (file.bytes != null) {
        buffer.add(Uint8List.fromList(file.bytes!));
      }
      final data = buffer.takeBytes();
      try {
        documents.add(PanDocument(file.name, data));
      } catch (_) {
        data.fillRange(0, data.length, 0);
        rethrow;
      }
    }
    return documents;
  } catch (_) {
    for (final doc in documents) {
      doc.release();
    }
    rethrow;
  } finally {
    for (final file in result.files) {
      try {
        await files.releaseSelection(file);
      } catch (_) {
        for (final doc in documents) {
          doc.release();
        }
        rethrow;
      }
    }
  }
}

typedef DropHandler = void Function(String, Uint8List, bool);
void Function() watchPanDrop(DropHandler receive) =>
    platform.watchDrop(receive);

class PanReadJob {
  static int _next = 0;
  final id = ++_next;
  final _stop = Completer<void>();
  bool get cancelled => _stop.isCompleted;
  void cancel() {
    if (cancelled) return;
    _stop.complete();
    platform.stopReader(id);
  }

  Future<List<PanExtraction>> run(
    List<PanDocument> files,
    String language,
    void Function(String) stage, {
    PanDocType docType = PanDocType.aadhaar,
    void Function(double)? onProgress,
  }) async {
    try {
      return await Future.any([
        _run(files, language, stage, docType, onProgress),
        _stop.future.then<List<PanExtraction>>(
          (_) => throw const FormatException(cancelledPanDocument),
        ),
      ]).timeout(const Duration(minutes: 3));
    } on TimeoutException {
      throw const FormatException(
        'Document processing timed out. Try fewer pages.',
      );
    } finally {
      cancel();
    }
  }

  static Future<String> _resolveGeminiApiKey() async {
    if (MahekConstant.geminiApiKey.isNotEmpty) {
      return MahekConstant.geminiApiKey;
    }
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    if (envKey.isNotEmpty) {
      MahekConstant.geminiApiKey = envKey;
      return envKey;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection(CollectionName.secrets)
          .doc('googleAiStudio')
          .get();
      final key = doc.data()?['geminiKey']?.toString().trim() ?? '';
      if (key.isNotEmpty) {
        MahekConstant.geminiApiKey = key;
        return key;
      }
    } catch (_) {}
    return '';
  }

  Future<List<PanExtraction>> _run(
    List<PanDocument> files,
    String language,
    void Function(String) stage,
    PanDocType docType,
    void Function(double)? onProgress,
  ) async {
    void progress(String value, [double? pct]) {
      if (!cancelled) {
        stage(value);
        if (pct != null) onProgress?.call(pct.clamp(0.0, 1.0));
      }
    }

    final allowedKeys = switch (docType) {
      PanDocType.pan => _panOnlyKeys,
      PanDocType.passport => _passportOnlyKeys,
      PanDocType.aadhaar =>
        applicantKeys.where((k) => !_panOnlyKeys.contains(k)).toSet(),
    };

    final apiKey = await _resolveGeminiApiKey();
    if (apiKey.isNotEmpty) {
      progress('Preparing ${docType.label} for Gemini AI', 0.15);
      final geminiResult = await _extractWithGemini(
        files,
        allowedKeys,
        apiKey,
        onProgress: (p) => progress('Analyzing ${docType.label} with Gemini AI', p),
      );
      if (geminiResult != null && geminiResult.values.isNotEmpty) {
        progress('Validating extracted details', 1.0);
        return [geminiResult];
      }
    }

    final results = <PanExtraction>[];

    for (final (i, file) in files.indexed) {
      if (cancelled) throw const FormatException(cancelledPanDocument);
      progress('Reading document · ${i + 1} of ${files.length}');
      final pages = await platform.readPages(id, file, language, (
        phase,
        page,
        total,
      ) {
        progress(
          '${phase == 1 ? 'Checking document quality' : 'Extracting text'} · ${i + 1}/${files.length} · Page $page of $total',
        );
      }, () => cancelled);
      if (cancelled) throw const FormatException(cancelledPanDocument);
      progress('Identifying applicant information');
      for (final page in pages) {
        final result = extractPanPage(page.text);
        if (result.values.isNotEmpty) {
          results.add(
            PanExtraction.checked(result.values, {
              ...result.uncertain,
              if (page.skipped) 'ocr',
            }),
          );
        } else if (pages.length == 1) {
          throw const FormatException(emptyPanDocument);
        }
      }
    }
    progress('Validating extracted details');
    if (results.isEmpty) throw const FormatException(emptyPanDocument);
    return results;
  }

  Future<PanExtraction?> _extractWithGemini(
    List<PanDocument> files,
    Set<String> allowedKeys,
    String apiKey, {
    void Function(double)? onProgress,
  }) async {
    onProgress?.call(0.35);
    final parts = <Map<String, dynamic>>[
      {
        'text':
            'Extract Indian applicant details in English from these document(s) '
            '(PAN card, Aadhaar card, or Passport). Return ONLY a valid JSON object '
            'with any of these exact keys that are clearly visible (omit missing ones): '
            '${allowedKeys.join(', ')}. '
            'Rules: dateOfBirth must be DD/MM/YYYY; phoneNumber 10 digits; '
            'pinCode 6 digits; panNumber 10-character PAN (e.g. ABCDE1234F); '
            'aadhaarLastFourDigits last 4 digits of Aadhaar; '
            'aadhaarFirstEightDigits first 8 digits of Aadhaar; '
            'translate any non-English text to English and use UPPERCASE.',
      },
      for (final file in files)
        {
          'inlineData': {
            'mimeType': _mimeType(file.name),
            'data': base64Encode(file.bytes),
          },
        },
    ];
    const models = [
      'gemini-flash-latest',
      'gemini-flash-lite-latest',
      'gemini-3.5-flash-lite',
    ];
    http.Response? response;
    for (final model in models) {
      response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {'parts': parts},
          ],
          'generationConfig': {'responseMimeType': 'application/json'},
        }),
      );
      if (response.statusCode == 200) break;
      if (response.statusCode != 400 &&
          response.statusCode != 404 &&
          response.statusCode != 429 &&
          response.statusCode != 503) {
        break;
      }
    }
    if (response == null || response.statusCode != 200) {
      String? msg;
      if (response != null) {
        try {
          final err = jsonDecode(response.body) as Map<String, dynamic>;
          msg = err['error']?['message']?.toString();
        } catch (_) {}
      }
      throw FormatException(
        msg != null && msg.isNotEmpty
            ? 'Gemini AI error: $msg'
            : 'Gemini AI request failed (${response?.statusCode ?? 'unknown'}).',
      );
    }
    onProgress?.call(0.85);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = body['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;
    final text =
        candidates.first['content']?['parts']?.first?['text'] as String?;
    if (text == null || text.trim().isEmpty) return null;
    final decoded = jsonDecode(text) as Map<String, dynamic>;
    final cleaned = <String, String>{};
    for (final key in allowedKeys) {
      final raw = decoded[key]?.toString();
      if (raw == null) continue;
      final value = cleanPanText(raw).toUpperCase();
      if (value.isEmpty || value.length > 180) continue;
      if (validatePanField(key, value) == null) {
        cleaned[key] = value;
      }
    }
    if (cleaned.isEmpty) return null;
    return PanExtraction.checked(cleaned);
  }

  static String _mimeType(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }
}

typedef PageText = ({String text, bool skipped});
