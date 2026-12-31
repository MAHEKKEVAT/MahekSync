import 'package:cloud_firestore/cloud_firestore.dart';
import '../constant/collection_name.dart';
import '../constant/constants.dart';
import '../models/pan_save_model.dart';
import '../modules/pan_save/services/pan_fields.dart';
import '../utils/fire_store_utils.dart';

class PanSaveFirestoreUtils {
  static CollectionReference<Map<String, dynamic>> get _records =>
      FireStoreUtils.fireStore.collection(CollectionName.panSave);

  static String get owner {
    final uid = FireStoreUtils.getCurrentUid();
    if (uid == null ||
        uid.isEmpty ||
        (MahekConstant.ownerModel != null &&
            MahekConstant.ownerModel?.id != uid)) {
      throw StateError('Sign in again to access applicants.');
    }
    return uid;
  }

  static Stream<List<PanSaveModel>> watch() {
    final uid = owner;
    return _records
        .where('ownerId', isEqualTo: uid)
        .snapshots(includeMetadataChanges: true)
        .where(
          (snapshot) =>
              !snapshot.metadata.isFromCache &&
              !snapshot.metadata.hasPendingWrites,
        )
        .map((snapshot) {
          if (owner != uid) {
            throw StateError('Session changed');
          }
          final rows = snapshot.docs
              .map(
                (doc) => PanSaveModel.fromJson(doc.data()).copyWith(id: doc.id),
              )
              .toList();
          rows.sort(
            (a, b) => (b.currentDate?.microsecondsSinceEpoch ?? 0).compareTo(
              a.currentDate?.microsecondsSinceEpoch ?? 0,
            ),
          );
          return rows;
        });
  }

  static Future<PanSaveModel> fetch(String id) async {
    final uid = owner;
    final doc = await _records
        .doc(id)
        .get(const GetOptions(source: Source.server));
    final data = doc.data();
    if (data == null || data['ownerId'] != uid || uid != owner) {
      throw StateError('Applicant unavailable');
    }
    return PanSaveModel.fromJson(data).copyWith(id: doc.id);
  }

  static Future<void> save(PanSaveModel model) async {
    final uid = owner;
    if (model.ownerId != uid) {
      throw StateError('Session changed');
    }
    final doc = _records.doc(model.id);
    final data = model.copyWith(id: doc.id).toJson();
    if (applicantKeys.every((key) => data[key].toString().trim().isEmpty) ||
        applicantKeys.any((key) => validatePanField(key, data[key]) != null)) {
      throw const FormatException('Check the applicant details.');
    }
    // Server-only transactions fail offline instead of queueing sensitive writes.
    await FireStoreUtils.fireStore.runTransaction((transaction) async {
      if (uid != owner) throw StateError('Session changed');
      if (model.id == null) {
        data['currentDate'] = FieldValue.serverTimestamp();
        transaction.set(doc, data);
      } else {
        final current = await transaction.get(doc);
        if (current.data()?['ownerId'] != uid || owner != uid) {
          throw StateError('Applicant unavailable');
        }
        data.remove('currentDate');
        data.remove('ownerId');
        data.remove('id');
        transaction.update(doc, data);
      }
    });
  }

  static Future<void> delete(PanSaveModel model) async {
    if (model.id == null || model.ownerId != owner) {
      throw StateError('Applicant unavailable');
    }
    final doc = _records.doc(model.id);
    await FireStoreUtils.fireStore.runTransaction((transaction) async {
      final current = await transaction.get(doc);
      if (model.ownerId != owner || current.data()?['ownerId'] != owner) {
        throw StateError('Applicant unavailable');
      }
      transaction.delete(doc);
    });
  }
}
