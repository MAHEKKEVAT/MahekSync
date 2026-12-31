import 'package:intl/intl.dart';

const panSections = {
  'Applicant Name': [
    'Last Name',
    'First Name',
    'Middle Name',
    'Name as Per Aadhaar',
  ],
  'Applicant Information': ['Date of Birth', 'Email ID', 'Phone Number'],
  'Applicant Father Name': [
    "Father's Last Name",
    "Father's First Name",
    "Father's Middle Name",
  ],
  'Applicant Mother Name': [
    "Mother's Last Name",
    "Mother's First Name",
    "Mother's Middle Name",
  ],
  'Aadhaar Number (Only for Individual)': [
    'Enter last four digits of Aadhaar',
    'Enter First eight digits of the Aadhar',
  ],
  'Residence Address': [
    'Flat/Door/Building',
    'Road/Street/Block/Sector',
    'Post Office',
    'Area/Locality/Town/City',
    'District',
    'Pin Code',
  ],
  'PAN Card Details': ['PAN Card Number'],
  'TIN and PASSPORT DETAILS': [
    'Passport Number',
    'Taxpayer Identification Number',
  ],
  'Verification & Declaration': ['Place', 'Date', 'Designation'],
};
const panKeys = [
  'lastName',
  'firstName',
  'middleName',
  'nameAsPerAadhaar',
  'dateOfBirth',
  'emailId',
  'phoneNumber',
  'fatherLastName',
  'fatherFirstName',
  'fatherMiddleName',
  'motherLastName',
  'motherFirstName',
  'motherMiddleName',
  'aadhaarLastFourDigits',
  'aadhaarFirstEightDigits',
  'flatDoorBuilding',
  'roadStreetBlockSector',
  'postOffice',
  'areaLocalityTownCity',
  'district',
  'pinCode',
  'panNumber',
  'passportNumber',
  'taxpayerIdentificationNumber',
  'place',
  'today',
  'designation',
];

String cleanPanText(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

String? validatePanField(String key, String input) {
  final value = cleanPanText(input);
  final length = const {
    'phoneNumber': 10,
    'aadhaarLastFourDigits': 4,
    'aadhaarFirstEightDigits': 8,
    'pinCode': 6,
  }[key];
  if (value.isEmpty) return null;
  if (containsFullId(value)) return 'Enter only the last four Aadhaar digits';
  if (length != null) {
    if (!RegExp(r'^[0-9]+$').hasMatch(input.trim()) || value.length != length) {
      return 'Enter exactly $length digits';
    }
  } else if (key.toLowerCase().contains('name') ||
      key == 'place' ||
      key == 'designation') {
    if (!RegExp(r'^[\p{L}\p{M} ]+$', unicode: true).hasMatch(value)) {
      return 'Use letters and spaces only';
    }
  } else if (key == 'emailId') {
    if (!RegExp(
      r"^[\w!#$%&'*+/=?^_`{|}~-]+(?:\.[\w!#$%&'*+/=?^_`{|}~-]+)*@[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?)+$",
    ).hasMatch(value)) {
      return 'Enter a valid email address';
    }
  } else if (key == 'dateOfBirth') {
    try {
      if (!RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(value)) {
        return 'Use DD/MM/YYYY';
      }
      if (DateFormat('dd/MM/yyyy').parseStrict(value).isAfter(DateTime.now())) {
        return 'Select a past date or today';
      }
    } on FormatException {
      return 'Use DD/MM/YYYY';
    }
  } else if (key == 'panNumber') {
    if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(value.toUpperCase())) {
      return 'Enter a valid 10-character PAN (e.g. ABCDE1234F)';
    }
  } else if (key == 'passportNumber' || key == 'taxpayerIdentificationNumber') {
    if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value)) {
      return 'Use letters and digits only';
    }
  } else if (!RegExp(
    r"^[\p{L}\p{M}0-9 .,/#&()'’:\-]+$",
    unicode: true,
  ).hasMatch(value)) {
    return 'Enter a valid address';
  }
  return null;
}

final panLabels = Map<String, String>.unmodifiable(
  Map.fromIterables(panKeys, panSections.values.expand((labels) => labels)),
);
final applicantKeys = panKeys
    .where((key) => key != 'today')
    .toList(growable: false);

bool containsFullId(String value) => RegExp(
  r'(?:^|[^0-9])[0-9]{4}[ -]?[0-9]{4}[ -]?[0-9]{4}(?:$|[^0-9])',
).hasMatch(value);
