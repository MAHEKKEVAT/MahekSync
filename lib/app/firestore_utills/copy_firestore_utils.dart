import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:maheksync/app/constant/collection_name.dart';
import 'package:maheksync/app/constant/constants.dart';
import 'package:maheksync/app/models/copy_model.dart';

class CopyFirestoreUtils {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static String? get _ownerId => MahekConstant.ownerModel?.id;

  static Stream<List<CopyModel>> streamCopies() {
    final ownerId = _ownerId;
    if (ownerId == null) return Stream.value(const []);
    return _firestore
        .collection(CollectionName.copies)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final values = snapshot.docs
          .map((doc) => CopyModel.fromJson(doc.data()))
          .toList();
      values.sort((a, b) => (b.createdAt?.toDate() ?? DateTime(0))
          .compareTo(a.createdAt?.toDate() ?? DateTime(0)));
      return values;
    });
  }

  static Stream<List<CopyCategoryModel>> streamCategories() {
    final ownerId = _ownerId;
    if (ownerId == null) return Stream.value(const []);
    return _firestore
        .collection(CollectionName.copyCategories)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final values = snapshot.docs
          .map((doc) => CopyCategoryModel.fromJson(doc.data()))
          .toList();
      values.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return values;
    });
  }

  static Future<bool> saveCopy(CopyModel copy) async {
    try {
      final id = copy.id ?? MahekConstant.getUuid();
      copy.id = id;
      copy.ownerId = _ownerId;
      await _firestore.collection(CollectionName.copies).doc(id).set(copy.toJson());
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteCopy(String id) async {
    try {
      await _firestore.collection(CollectionName.copies).doc(id).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveCategory(CopyCategoryModel category) async {
    try {
      final id = category.id ?? MahekConstant.getUuid();
      category.id = id;
      category.ownerId = _ownerId;
      await _firestore
          .collection(CollectionName.copyCategories)
          .doc(id)
          .set(category.toJson());
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<int> countCopiesInCategory(String categoryId) async {
    final ownerId = _ownerId;
    if (ownerId == null) return 0;
    final result = await _firestore
        .collection(CollectionName.copies)
        .where('ownerId', isEqualTo: ownerId)
        .where('categoryId', isEqualTo: categoryId)
        .get();
    return result.docs.length;
  }

  static Future<bool> deleteCategory(String id) async {
    try {
      await _firestore.collection(CollectionName.copyCategories).doc(id).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> updateCategoryName(String categoryId, String name) async {
    try {
      final ownerId = _ownerId;
      if (ownerId == null) return false;
      final batch = _firestore.batch();
      batch.update(
        _firestore.collection(CollectionName.copyCategories).doc(categoryId),
        {'name': name},
      );
      final links = await _firestore
          .collection(CollectionName.copies)
          .where('ownerId', isEqualTo: ownerId)
          .where('categoryId', isEqualTo: categoryId)
          .get();
      for (final link in links.docs) {
        batch.update(link.reference, {'categoryName': name});
      }
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }
}
