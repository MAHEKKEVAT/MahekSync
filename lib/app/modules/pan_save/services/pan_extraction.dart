import 'pan_fields.dart';

const unclearPanDocument = 'Document is unclear. Please upload a clearer copy.';
const emptyPanDocument = 'No readable applicant information found.';
const failedPanDocument = 'Unable to process the document. Please try again.';
const cancelledPanDocument = 'Document processing cancelled.';

/// A page carries only validated, allow-listed text. Never retain OCR transcripts.
class PanExtraction {
  PanExtraction._(this.values, this.uncertain);

  final Map<String, String> values;
  final Set<String> uncertain;

  factory PanExtraction.checked(
    Map<String, String> input, [
    Set<String> uncertain = const {},
  ]) {
    final checked = <String, String>{};
    for (final e in input.entries) {
      if (!applicantKeys.contains(e.key) ||
          e.value.length > 180 ||
          e.value.isEmpty ||
          validatePanField(e.key, e.value) != null) {
        throw const FormatException(failedPanDocument);
      }
      checked[e.key] = e.value;
    }
    return PanExtraction._(
      Map.unmodifiable(checked),
      Set.unmodifiable(uncertain),
    );
  }
  Map<String, Object?> toJson() => {
    'documentReadable': true,
    for (final key in applicantKeys) key: values[key],
  };
}

const _labels = <String, List<String>>{
  'lastName': ['last name', 'surname', 'family name', 'applicant last name'],
  'firstName': ['first name', 'applicant first name'],
  'middleName': ['middle name', 'applicant middle name'],
  'nameAsPerAadhaar': [
    'name as per aadhaar',
    'name as per aadhar',
    'applicant name',
    "applicant's name",
    'full name',
    'name',
    'नाम',
    'पूरा नाम',
    'નામ',
    'પૂરું નામ',
  ],
  'dateOfBirth': [
    'dob',
    'd.o.b.',
    'date of birth',
    'birth date',
    'जन्म तिथि',
    'जन्म तिथी',
    'जन्म तारीख',
    'જન્મ તારીખ',
    'જન્મતારીખ',
  ],
  'emailId': ['email', 'email id', 'e-mail', 'email address', 'ईमेल', 'ઈમેલ'],
  'phoneNumber': [
    'phone number',
    'phone',
    'mobile',
    'mobile number',
    'mobile no.',
    'mobile no',
    'contact number',
    'मोबाइल',
    'मोबाइल नंबर',
    'મોબાઇલ નંબર',
  ],
  'aadhaarLastFourDigits': [
    'aadhaar',
    'aadhar',
    'aadhaar number',
    'aadhaar no',
    'aadhaar no.',
    'last four digits of aadhaar',
    'aadhaar last four digits',
    'आधार',
    'आधार संख्या',
    'આધાર',
    'આધાર નંબર',
  ],
  'flatDoorBuilding': [
    'flat/door/building',
    'flat',
    'flat no',
    'house no',
    'house number',
    'building',
    'door no',
    'मकान संख्या',
    'મકાન નંબર',
  ],
  'roadStreetBlockSector': [
    'road/street/block/sector',
    'road',
    'street',
    'block',
    'sector',
    'सड़क',
    'રોડ',
  ],
  'postOffice': ['post office', 'po', 'p.o.', 'डाकघर', 'પોસ્ટ ઓફિસ'],
  'areaLocalityTownCity': [
    'area/locality/town/city',
    'area',
    'locality',
    'town',
    'city',
    'village',
    'vtc',
    'गांव',
    'शहर',
    'ગામ',
    'શહેર',
  ],
  'district': ['district', 'dist', 'dist.', 'जिला', 'ज़िला', 'જિલ્લો'],
  'pinCode': [
    'pin code',
    'pin',
    'pincode',
    'postal code',
    'पिन कोड',
    'પિન કોડ',
    'પિનકોડ',
  ],
  'passportNumber': ['passport number', 'passport no', 'passport no.'],
  'taxpayerIdentificationNumber': [
    'taxpayer identification number',
    'tin',
    'tax identification number',
  ],
  'place': ['place', 'place of declaration', 'स्थान', 'સ્થળ'],
  'designation': ['designation', 'पदनाम', 'હોદ્દો'],
};
final _names = RegExp(r'^[\p{L}\p{M} ]+$', unicode: true);
final _uid = RegExp(
  r'(?:^|[^\d])(?:\d{4}|[xX*]{4})[ -]?(?:\d{4}|[xX*]{4})[ -]?(\d{4})(?!\d)',
);
final _dob = RegExp(
  r'^(?:DOB|Date of Birth|જન્મ તારીખ|जन्म तिथि)\s*[:\-]?\s*\d{1,2}[/.-]\d{1,2}[/.-]\d{4}$',
  caseSensitive: false,
);
final _aliases = <String, String>{
  for (final row in _labels.entries)
    for (final alias in row.value) alias: row.key,
  for (final (parent, offset) in [('father', 7), ('mother', 10)])
    for (final (i, part) in ['last', 'first', 'middle'].indexed)
      for (final possessive in [parent, "$parent's"])
        '$possessive $part name': panKeys[offset + i],
  "father's surname": 'fatherLastName',
  "mother's surname": 'motherLastName',
};
final _labelsPattern = RegExp(
  '(^|[,;] ?| {2,})(' +
      (_aliases.keys.toList()..sort((a, b) => b.length.compareTo(a.length)))
          .map(RegExp.escape)
          .join('|') +
      r')(?= *[:：\-]| +|$) *[:：\-]? *',
  caseSensitive: false,
);

String _asciiDigits(String text) => text.replaceAllMapped(
  RegExp('[०-९૦-૯]'),
  (m) => (m[0]!.codeUnitAt(0) - (m[0]!.codeUnitAt(0) >= 0xAE6 ? 0xAE6 : 0x966))
      .toString(),
);

String? _validated(String key, String raw) {
  var value = raw.trim();
  if (value.isEmpty || value.length > 180 || value.contains('�')) return null;
  if (key == 'dateOfBirth') {
    final parts = RegExp(
      r'^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$',
    ).firstMatch(_asciiDigits(value));
    if (parts == null) return null;
    value =
        "${parts[1]!.padLeft(2, '0')}/${parts[2]!.padLeft(2, '0')}/${parts[3]}";
  } else if (key == 'aadhaarLastFourDigits') {
    final digits = _asciiDigits(value);
    value = _uid.firstMatch(digits)?[1] ?? digits;
  } else if (key == 'phoneNumber' || key == 'pinCode') {
    value = _asciiDigits(value)
        .replaceAll(RegExp(r'^(?:\+91[ -]?)'), '')
        .replaceAll(RegExp(r'[\s-]'), '');
  }
  if (value.contains(RegExp(r'[<>{}|]')) ||
      validatePanField(key, value) != null)
    return null;
  return value;
}

PanExtraction extractPanPage(String raw) {
  if (raw.length > 100000) throw const FormatException(failedPanDocument);
  final result = <String, String>{};
  final uncertain = <String>{};
  final lines = raw
      .split(RegExp(r'[\r\n]+'))
      .map((line) => line.trim())
      .where((s) => s.isNotEmpty && s.length < 600)
      .toList();
  final aadhaar = RegExp(
    r'aadha+r|aadhar|government of india|भारत सरकार|આધાર|आधार|uidai',
    caseSensitive: false,
  ).hasMatch(raw);
  void add(String key, String rawValue) {
    if (uncertain.contains(key)) return;
    final value = _validated(key, rawValue);
    final existing = result[key];
    if (value == null ||
        (existing != null && existing.toLowerCase() != value.toLowerCase())) {
      result.remove(key);
      uncertain.add(key);
      return;
    }
    result[key] = value;
  }

  String? parent;
  for (final (index, line) in lines.indexed) {
    final heading = line.toLowerCase().replaceAll(RegExp(r"['’:]"), '');
    if ([
      'father name',
      'fathers name',
      'applicant father name',
      'father details',
    ].contains(heading)) {
      parent = 'father';
      continue;
    }
    if ([
      'mother name',
      'mothers name',
      'applicant mother name',
      'mother details',
    ].contains(heading)) {
      parent = 'mother';
      continue;
    }
    if (RegExp(
      r'^(applicant|address|residence|verification|aadhaar|tin)\b',
    ).hasMatch(heading))
      parent = null;
    // Only accept the single name directly above a labelled DOB on a government ID.
    if (aadhaar && index > 0 && _dob.hasMatch(line)) {
      final prior = lines[index - 1];
      if (_names.hasMatch(prior) &&
          !RegExp(
            r'government|india|authority|address|father|mother|birth|dob|नाम|भारत|સરકાર',
            caseSensitive: false,
          ).hasMatch(prior) &&
          prior.contains(' ')) {
        add('nameAsPerAadhaar', prior);
      }
    }
    final matches = _labelsPattern
        .allMatches(line.replaceAll('’', "'"))
        .toList();
    for (final (i, match) in matches.indexed) {
      final label = match[2]!.toLowerCase();
      var key = _aliases[label]!;
      if (parent != null &&
          ['lastName', 'firstName', 'middleName'].contains(key)) {
        key = parent + key[0].toUpperCase() + key.substring(1);
      } else if (!key.toLowerCase().startsWith('father') &&
          !key.toLowerCase().startsWith('mother')) {
        parent = null;
      }
      final end = i + 1 < matches.length ? matches[i + 1].start : line.length;
      final value = line.substring(match.end, end).trim();
      if (value.isEmpty) continue;
      if (key == 'nameAsPerAadhaar' &&
          label == 'name' &&
          !match[0]!.contains(':') &&
          !aadhaar)
        continue;
      add(key, value);
    }
    if (aadhaar) {
      for (final m in _uid.allMatches(_asciiDigits(line))) {
        add('aadhaarLastFourDigits', m[1]!);
      }
      if (RegExp(
            r'^(?:address|पता|સરનામું)\s*[:：]',
            caseSensitive: false,
          ).hasMatch(line) ||
          lines
              .take(index)
              .any(
                (s) => RegExp(
                  r'^(?:address|पता|સરનામું)\s*[:：]',
                  caseSensitive: false,
                ).hasMatch(s),
              )) {
        final endPin = RegExp(
          r'(?:^|[ ,\-])([0-9]{6})$',
        ).firstMatch(_asciiDigits(line));
        if (endPin != null) add('pinCode', endPin[1]!);
      }
    }
  }
  return PanExtraction.checked(result, uncertain);
}
