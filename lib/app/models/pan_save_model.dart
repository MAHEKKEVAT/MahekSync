import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class PanSaveModel {
  PanSaveModel({
    this.id,
    this.ownerId,
    this.lastName = '',
    this.firstName = '',
    this.middleName = '',
    this.nameAsPerAadhaar = '',
    this.dateOfBirth = '',
    this.emailId = '',
    this.phoneNumber = '',
    this.fatherLastName = '',
    this.fatherFirstName = '',
    this.fatherMiddleName = '',
    this.motherLastName = '',
    this.motherFirstName = '',
    this.motherMiddleName = '',
    this.aadhaarLastFourDigits = '',
    this.aadhaarFirstEightDigits = '',
    this.flatDoorBuilding = '',
    this.roadStreetBlockSector = '',
    this.postOffice = '',
    this.areaLocalityTownCity = '',
    this.district = '',
    this.pinCode = '',
    this.panNumber = '',
    this.passportNumber = '',
    this.taxpayerIdentificationNumber = '',
    this.place = '',
    this.designation = '',
    this.currentDate,
  }) {
    if (aadhaarLastFourDigits.isNotEmpty &&
        !RegExp(r'^\d{4}$').hasMatch(aadhaarLastFourDigits)) {
      throw const FormatException('Enter only the last four digits.');
    }
    if (aadhaarFirstEightDigits.isNotEmpty &&
        !RegExp(r'^\d{8}$').hasMatch(aadhaarFirstEightDigits)) {
      throw const FormatException('Enter only the first eight digits.');
    }
  }

  final String? id, ownerId;
  final String lastName;
  final String firstName;
  final String middleName;
  final String nameAsPerAadhaar;
  final String dateOfBirth;
  final String emailId;
  final String phoneNumber;
  final String fatherLastName;
  final String fatherFirstName;
  final String fatherMiddleName;
  final String motherLastName;
  final String motherFirstName;
  final String motherMiddleName;
  final String aadhaarLastFourDigits;
  final String aadhaarFirstEightDigits;
  final String flatDoorBuilding;
  final String roadStreetBlockSector;
  final String postOffice;
  final String areaLocalityTownCity;
  final String district;
  final String pinCode;
  final String panNumber;
  final String passportNumber;
  final String taxpayerIdentificationNumber;
  final String place;
  final String designation;
  final Timestamp? currentDate;

  String get fullName =>
      [firstName, middleName, lastName].where((s) => s.isNotEmpty).join(' ');
  String get displayName => fullName.isNotEmpty
      ? fullName
      : nameAsPerAadhaar.isNotEmpty
      ? nameAsPerAadhaar
      : 'Unnamed applicant';

  factory PanSaveModel.fromJson(Map<String, dynamic> data) {
    String read(String key) => data[key]?.toString() ?? '';
    final digits = read('aadhaarLastFourDigits');
    final firstEight = read('aadhaarFirstEightDigits');
    return PanSaveModel(
      id: data['id'] as String?,
      ownerId: data['ownerId'] as String?,
      lastName: read('lastName'),
      firstName: read('firstName'),
      middleName: read('middleName'),
      nameAsPerAadhaar: read('nameAsPerAadhaar'),
      dateOfBirth: read('dateOfBirth'),
      emailId: read('emailId'),
      phoneNumber: read('phoneNumber'),
      fatherLastName: read('fatherLastName'),
      fatherFirstName: read('fatherFirstName'),
      fatherMiddleName: read('fatherMiddleName'),
      motherLastName: read('motherLastName'),
      motherFirstName: read('motherFirstName'),
      motherMiddleName: read('motherMiddleName'),
      aadhaarLastFourDigits: RegExp(r'^\d{4}$').hasMatch(digits) ? digits : '',
      aadhaarFirstEightDigits: RegExp(r'^\d{8}$').hasMatch(firstEight)
          ? firstEight
          : '',
      flatDoorBuilding: read('flatDoorBuilding'),
      roadStreetBlockSector: read('roadStreetBlockSector'),
      postOffice: read('postOffice'),
      areaLocalityTownCity: read('areaLocalityTownCity'),
      district: read('district'),
      pinCode: read('pinCode'),
      panNumber: read('panNumber'),
      passportNumber: read('passportNumber'),
      taxpayerIdentificationNumber: read('taxpayerIdentificationNumber'),
      place: read('place'),
      designation: read('designation'),
      currentDate: data['currentDate'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerId': ownerId,
      'lastName': lastName,
      'firstName': firstName,
      'middleName': middleName,
      'nameAsPerAadhaar': nameAsPerAadhaar,
      'dateOfBirth': dateOfBirth,
      'emailId': emailId,
      'phoneNumber': phoneNumber,
      'fatherLastName': fatherLastName,
      'fatherFirstName': fatherFirstName,
      'fatherMiddleName': fatherMiddleName,
      'motherLastName': motherLastName,
      'motherFirstName': motherFirstName,
      'motherMiddleName': motherMiddleName,
      'aadhaarLastFourDigits': aadhaarLastFourDigits,
      'aadhaarFirstEightDigits': aadhaarFirstEightDigits,
      'flatDoorBuilding': flatDoorBuilding,
      'roadStreetBlockSector': roadStreetBlockSector,
      'postOffice': postOffice,
      'areaLocalityTownCity': areaLocalityTownCity,
      'district': district,
      'pinCode': pinCode,
      'panNumber': panNumber,
      'passportNumber': passportNumber,
      'taxpayerIdentificationNumber': taxpayerIdentificationNumber,
      'place': place,
      'designation': designation,
      'currentDate': currentDate,
    };
  }

  PanSaveModel copyWith({
    String? id,
    String? ownerId,
    String? lastName,
    String? firstName,
    String? middleName,
    String? nameAsPerAadhaar,
    String? dateOfBirth,
    String? emailId,
    String? phoneNumber,
    String? fatherLastName,
    String? fatherFirstName,
    String? fatherMiddleName,
    String? motherLastName,
    String? motherFirstName,
    String? motherMiddleName,
    String? aadhaarLastFourDigits,
    String? aadhaarFirstEightDigits,
    String? flatDoorBuilding,
    String? roadStreetBlockSector,
    String? postOffice,
    String? areaLocalityTownCity,
    String? district,
    String? pinCode,
    String? panNumber,
    String? passportNumber,
    String? taxpayerIdentificationNumber,
    String? place,
    String? designation,
    Timestamp? currentDate,
  }) => PanSaveModel(
    id: id ?? this.id,
    ownerId: ownerId ?? this.ownerId,
    lastName: lastName ?? this.lastName,
    firstName: firstName ?? this.firstName,
    middleName: middleName ?? this.middleName,
    nameAsPerAadhaar: nameAsPerAadhaar ?? this.nameAsPerAadhaar,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    emailId: emailId ?? this.emailId,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    fatherLastName: fatherLastName ?? this.fatherLastName,
    fatherFirstName: fatherFirstName ?? this.fatherFirstName,
    fatherMiddleName: fatherMiddleName ?? this.fatherMiddleName,
    motherLastName: motherLastName ?? this.motherLastName,
    motherFirstName: motherFirstName ?? this.motherFirstName,
    motherMiddleName: motherMiddleName ?? this.motherMiddleName,
    aadhaarLastFourDigits: aadhaarLastFourDigits ?? this.aadhaarLastFourDigits,
    aadhaarFirstEightDigits:
        aadhaarFirstEightDigits ?? this.aadhaarFirstEightDigits,
    flatDoorBuilding: flatDoorBuilding ?? this.flatDoorBuilding,
    roadStreetBlockSector: roadStreetBlockSector ?? this.roadStreetBlockSector,
    postOffice: postOffice ?? this.postOffice,
    areaLocalityTownCity: areaLocalityTownCity ?? this.areaLocalityTownCity,
    district: district ?? this.district,
    pinCode: pinCode ?? this.pinCode,
    panNumber: panNumber ?? this.panNumber,
    passportNumber: passportNumber ?? this.passportNumber,
    taxpayerIdentificationNumber:
        taxpayerIdentificationNumber ?? this.taxpayerIdentificationNumber,
    place: place ?? this.place,
    designation: designation ?? this.designation,
    currentDate: currentDate ?? this.currentDate,
  );
}

String panDate(DateTime date) =>
    DateFormat('dd/MM/yyyy').format(date.toLocal());
