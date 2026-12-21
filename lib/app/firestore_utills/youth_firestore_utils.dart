import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:maheksync/app/constant/collection_name.dart';
import 'package:maheksync/app/constant/constants.dart';
import 'package:maheksync/app/models/youth_model.dart';

class YouthFirestoreUtils {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = CollectionName.youths;

  static Future<bool> addYouth(YouthModel youth) async {
    try {
      final youthId = MahekConstant.getUuid();
      youth.id = youthId;

      await _firestore
          .collection(_collectionName)
          .doc(youthId)
          .set(youth.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> updateYouth(YouthModel youth) async {
    try {
      await _firestore
          .collection(_collectionName)
          .doc(youth.id)
          .update(youth.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> deleteYouth(String youthId) async {
    try {
      await _firestore.collection(_collectionName).doc(youthId).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Partial update so pinning never clobbers other concurrently-edited fields.
  static Future<bool> setPinned(
    String youthId, {
    required bool isPinned,
    Timestamp? pinnedAt,
  }) async {
    try {
      await _firestore.collection(_collectionName).doc(youthId).update({
        'isPinned': isPinned,
        'pinnedAt': pinnedAt,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  static Stream<List<YouthModel>> getUserYouths(String ownerId) {
    return _firestore
        .collection(_collectionName)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final youths =
          snapshot.docs.map((doc) => YouthModel.fromJson(doc.data())).toList();
      return youths;
    });
  }

  static Future<YouthModel?> getYouth(String youthId) async {
    try {
      final doc =
          await _firestore.collection(_collectionName).doc(youthId).get();
      if (doc.exists) {
        return YouthModel.fromJson(doc.data()!);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ── Custom statuses (youth_statuses collection) ────────────────────

  static Future<bool> addCustomStatus(YouthCustomStatus status) async {
    try {
      final statusId = MahekConstant.getUuid();
      status.id = statusId;
      status.createdAt = Timestamp.now();

      await _firestore
          .collection(CollectionName.youthStatuses)
          .doc(statusId)
          .set(status.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }

  static Stream<List<YouthCustomStatus>> getUserCustomStatuses(
      String ownerId) {
    return _firestore
        .collection(CollectionName.youthStatuses)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final statuses = snapshot.docs
          .map((doc) => YouthCustomStatus.fromJson(doc.data()))
          .toList();
      statuses.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return statuses;
    });
  }

  // ── Managed addresses (youth_addresses collection) ──────────────

  static Future<bool> addAddress(AddressModel address) async {
    try {
      final addressId = MahekConstant.getUuid();
      address.id = addressId;

      await _firestore
          .collection(CollectionName.youthAddresses)
          .doc(addressId)
          .set(address.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> deleteAddress(String addressId) async {
    try {
      await _firestore
          .collection(CollectionName.youthAddresses)
          .doc(addressId)
          .delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  static Stream<List<AddressModel>> getUserAddresses(String ownerId) {
    return _firestore
        .collection(CollectionName.youthAddresses)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final addresses = snapshot.docs
          .map((doc) => AddressModel.fromJson(doc.data()))
          .toList();
      addresses.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return addresses;
    });
  }
}
