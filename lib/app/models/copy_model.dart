import 'package:cloud_firestore/cloud_firestore.dart';

class CopyModel {
  String? id;
  String? ownerId;
  String title;
  String? description;
  String link;
  String categoryId;
  String categoryName;
  Timestamp? createdAt;

  CopyModel({
    this.id,
    this.ownerId,
    required this.title,
    this.description,
    required this.link,
    required this.categoryId,
    required this.categoryName,
    this.createdAt,
  });

  factory CopyModel.fromJson(Map<String, dynamic> json) {
    return CopyModel(
      id: json['id'] as String?,
      ownerId: json['ownerId'] as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      link: json['link'] as String? ?? '',
      categoryId: json['categoryId'] as String? ?? '',
      categoryName: json['categoryName'] as String? ?? '',
      createdAt: json['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'title': title,
        'description': description,
        'link': link,
        'categoryId': categoryId,
        'categoryName': categoryName,
        'createdAt': createdAt ?? Timestamp.now(),
      };
}

class CopyCategoryModel {
  String? id;
  String? ownerId;
  String name;
  Timestamp? createdAt;

  CopyCategoryModel({this.id, this.ownerId, required this.name, this.createdAt});

  factory CopyCategoryModel.fromJson(Map<String, dynamic> json) {
    return CopyCategoryModel(
      id: json['id'] as String?,
      ownerId: json['ownerId'] as String?,
      name: json['name'] as String? ?? '',
      createdAt: json['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'name': name,
        'createdAt': createdAt ?? Timestamp.now(),
      };
}
