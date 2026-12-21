import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:maheksync/app/utils/app_colors.dart';

class YouthStatus {
  static const String regular = 'Regular';
  static const String unRegular = 'UnRegular';
  static const String fresh = 'NEW';
  static const String notCome = 'Not Come';
  static const String notAvailable = 'Not Available';

  static const List<String> values = [
    regular,
    unRegular,
    fresh,
    notCome,
    notAvailable,
  ];

  /// Colors of user-created statuses, registered from the Firestore stream
  /// so every consumer (table, form, PDF) resolves custom colors the same way.
  static final Map<String, Color> _customColors = {};

  static void registerCustomStatuses(List<YouthCustomStatus> statuses) {
    _customColors
      ..clear()
      ..addEntries(
        statuses.map((s) => MapEntry(s.name, s.colorValue)),
      );
  }

  /// Returns the raw status name; only null/blank falls back to [regular].
  static String label(String? status) {
    if (status == null || status.trim().isEmpty) return regular;
    return status;
  }

  static bool isRegular(String? status) => status == regular;
  static bool isUnRegular(String? status) => status == unRegular;
  static bool isNew(String? status) => status == fresh;
  static bool isNotCome(String? status) => status == notCome;
  static bool isNotAvailable(String? status) => status == notAvailable;

  static Color colorOf(String? status) {
    switch (status) {
      case regular:
        return AppThemeData.success500;
      case unRegular:
        return AppThemeData.secondary4;
      case fresh:
        return AppThemeData.neonBlue;
      case notCome:
        return AppThemeData.danger400;
      case notAvailable:
        return AppThemeData.neonPurple;
      default:
        if (status != null && _customColors.containsKey(status)) {
          return _customColors[status]!;
        }
        return AppThemeData.grey6;
    }
  }

  static IconData iconOf(String? status) {
    switch (status) {
      case regular:
        return Icons.check_circle_rounded;
      case unRegular:
        return Icons.schedule_rounded;
      case fresh:
        return Icons.star_rounded;
      case notCome:
        return Icons.cancel_rounded;
      case notAvailable:
        return Icons.block_rounded;
      default:
        if (status != null && _customColors.containsKey(status)) {
          return Icons.label_rounded;
        }
        return Icons.help_outline_rounded;
    }
  }
}

/// User-created status stored in Firestore (`youth_statuses` collection).
class YouthCustomStatus {
  String? id;
  String? ownerId;
  String name;
  int color;
  Timestamp? createdAt;

  YouthCustomStatus({
    this.id,
    this.ownerId,
    required this.name,
    required this.color,
    this.createdAt,
  });

  factory YouthCustomStatus.fromJson(Map<String, dynamic> json) {
    return YouthCustomStatus(
      id: json['id'] as String?,
      ownerId: json['ownerId'] as String?,
      name: json['name'] as String? ?? '',
      color: json['color'] as int? ?? AppThemeData.grey6.toARGB32(),
      createdAt: json['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'color': color,
      'createdAt': createdAt ?? Timestamp.now(),
    };
  }

  Color get colorValue => Color(color);
}

enum YouthAgeBand { below16, between16And30, above30 }

class YouthModel {
  String? id;
  String? ownerId;
  String? name;
  String? mobileNumber;
  String? address;
  DateTime? birthDate;
  String? status;
  bool isPinned;
  Timestamp? pinnedAt;

  YouthModel({
    this.id,
    this.ownerId,
    this.name,
    this.mobileNumber,
    this.address,
    this.birthDate,
    this.status = YouthStatus.regular,
    this.isPinned = false,
    this.pinnedAt,
  });

  factory YouthModel.fromJson(Map<String, dynamic> json) {
    return YouthModel(
      id: json['id'] as String?,
      ownerId: json['ownerId'] as String?,
      name: json['name'] as String?,
      mobileNumber: json['mobileNumber'] as String?,
      address: json['address'] as String?,
      birthDate: _parseDateTime(json['birthDate']),
      status: json['status'] as String? ?? YouthStatus.regular,
      isPinned: (json['isPinned'] as bool?) ?? false,
      pinnedAt: json['pinnedAt'] as Timestamp?,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'mobileNumber': mobileNumber,
      'address': address,
      'birthDate':
          birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'status': status,
      'isPinned': isPinned,
      'pinnedAt': pinnedAt,
    };
  }

  YouthModel copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? mobileNumber,
    String? address,
    DateTime? birthDate,
    String? status,
    bool? isPinned,
    Timestamp? pinnedAt,
  }) {
    return YouthModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      address: address ?? this.address,
      birthDate: birthDate ?? this.birthDate,
      status: status ?? this.status,
      isPinned: isPinned ?? this.isPinned,
      pinnedAt: pinnedAt ?? this.pinnedAt,
    );
  }

  /// Calculates completed years from [birthDate], correctly accounting for
  /// whether this year's birthday has already occurred.
  static int calculateAge(DateTime birthDate, {DateTime? on}) {
    final now = on ?? DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  /// Age derived dynamically from [birthDate] — never stored.
  int get age {
    if (birthDate == null) return 0;
    return calculateAge(birthDate!);
  }

  YouthAgeBand get ageBand {
    final a = age;
    if (a < 16) return YouthAgeBand.below16;
    if (a <= 30) return YouthAgeBand.between16And30;
    return YouthAgeBand.above30;
  }

  bool get isInAge16To30 => age >= 16 && age <= 30;

  /// Completed months since the last birthday (0–11), calendar-accurate.
  int get ageMonths {
    if (birthDate == null) return 0;
    final now = DateTime.now();
    final years = calculateAge(birthDate!);
    // Day-of-month overflow (e.g. 29 Feb) is normalised by DateTime.
    final lastBirthday =
        DateTime(birthDate!.year + years, birthDate!.month, birthDate!.day);
    int months =
        (now.year - lastBirthday.year) * 12 + (now.month - lastBirthday.month);
    if (now.day < lastBirthday.day) months--;
    return months < 0 ? 0 : months;
  }

  /// e.g. '22 Years 11 Months' — matches the reference examples.
  String get formattedAge => '$age Years $ageMonths Months';

  String get formattedBirthDate {
    if (birthDate == null) return 'N/A';
    return DateFormat('dd/MM/yyyy').format(birthDate!);
  }

  String get formattedMobileNumber {
    final number = mobileNumber?.trim() ?? '';
    return number.isEmpty ? '—' : number;
  }

  /// Trimmed address, or 'Not Available' when empty/missing — used by the
  /// view popup and as the group-by-address bucket label.
  String get addressLabel {
    final value = address?.trim() ?? '';
    return value.isEmpty ? 'Not Available' : value;
  }

  String get statusLabel => YouthStatus.label(status);
}

/// Managed address entry stored in Firestore (`youth_addresses` collection).
/// Youth documents keep the denormalized `address` string; this list only
/// drives the Add/Edit dropdown and the delete-guard in Manage Addresses.
class AddressModel {
  String? id;
  String? ownerId;
  String name;

  AddressModel({
    this.id,
    this.ownerId,
    required this.name,
  });

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: json['id'] as String?,
      ownerId: json['ownerId'] as String?,
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
    };
  }
}
