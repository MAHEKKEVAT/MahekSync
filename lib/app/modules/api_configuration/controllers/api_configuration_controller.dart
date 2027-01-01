import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../../constant/collection_name.dart';
import '../../../constant/constants.dart';
import '../../../constant/toast_service.dart';

enum ApiStatus { working, failed, checking, missing, untested }

class ApiEntry {
  ApiEntry(this.name, this.document, this.field, {this.icon = 'key'});
  final String name;
  final String document;
  final String field;
  final String icon;
  final key = ''.obs;
  final savedKey = ''.obs;
  final status = ApiStatus.missing.obs;
  final lastTested = Rxn<DateTime>();
  final busy = false.obs;
  final visible = false.obs;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? subscription;
}

class ApiConfigurationController extends GetxController {
  final entries = <ApiEntry>[
    ApiEntry('Google AI Studio (Gemini API)', 'googleAiStudio', 'geminiKey'),
    ApiEntry('Google Maps API', 'googleMapApi', 'googleMapKey'),
  ].obs;
  final loading = true.obs;
  final error = ''.obs;
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _all;

  String get _owner {
    final id = _auth.currentUser?.uid;
    if (id == null ||
        id.isEmpty ||
        (MahekConstant.ownerModel != null &&
            MahekConstant.ownerModel?.id != id)) {
      throw StateError('Owner session required');
    }
    return id;
  }

  @override
  void onInit() {
    super.onInit();
    try {
      _owner;
      _all = _db
          .collection(CollectionName.secrets)
          .snapshots()
          .listen(
            (snapshot) {
              if (_auth.currentUser == null) return;
              final known = entries.map((e) => e.document).toSet();
              for (final doc in snapshot.docs) {
                if (known.contains(doc.id)) continue;
                final data = doc.data();
                final name = data['apiName'];
                final field = data['fieldName'];
                if (name is String &&
                    field is String &&
                    field.isNotEmpty &&
                    RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,63}$').hasMatch(field)) {
                  entries.add(ApiEntry(name, doc.id, field));
                  known.add(doc.id);
                }
              }
              for (final entry in entries) {
                final docs = snapshot.docs.where((d) => d.id == entry.document);
                if (docs.isEmpty) continue;
                final data = docs.first.data();
                final value = data[entry.field];
                if (value is! String) continue;
                entry.savedKey.value = value;
                if (!entry.busy.value && entry.key.value.isEmpty) {
                  entry.key.value = value;
                }
                if (entry.document == 'googleMapApi') {
                  MahekConstant.googleMapKey = value;
                }
                if (entry.document == 'googleAiStudio') {
                  MahekConstant.geminiApiKey = value;
                }
                final tested = data['lastTestedAt'];
                entry.lastTested.value = tested is Timestamp
                    ? tested.toDate()
                    : null;
                if (entry.status.value == ApiStatus.missing ||
                    entry.status.value == ApiStatus.untested) {
                  entry.status.value = value.isEmpty
                      ? ApiStatus.missing
                      : ApiStatus.untested;
                }
              }
              loading.value = false;
              error.value = '';
            },
            onError: (_) {
              loading.value = false;
              error.value =
                  'Unable to load API configuration. Check owner access and your connection.';
            },
          );
    } catch (_) {
      loading.value = false;
      error.value = 'Owner session required.';
    }
  }

  Future<void> save(ApiEntry entry) async {
    if (entry.busy.value || entry.key.value.trim() == entry.savedKey.value) {
      return;
    }
    try {
      _owner;
      entry.busy.value = true;
      final value = entry.key.value.trim();
      if (value.isEmpty) throw const FormatException('Enter an API key.');
      await _db.collection(CollectionName.secrets).doc(entry.document).set({
        entry.field: value,
        'lastTestedAt': FieldValue.delete(),
      }, SetOptions(merge: true));
      entry.savedKey.value = value;
      entry.status.value = ApiStatus.untested;
      entry.lastTested.value = null;
      if (entry.document == 'googleMapApi') MahekConstant.googleMapKey = value;
      if (entry.document == 'googleAiStudio') {
        MahekConstant.geminiApiKey = value;
      }
      ToastService().showSuccessToast('API key saved.');
    } catch (_) {
      ToastService().showErrorToast(
        'Unable to save API key. Check owner access and your connection.',
      );
    } finally {
      entry.busy.value = false;
    }
  }

  Future<void> add(
    String name,
    String document,
    String field,
    String key,
  ) async {
    try {
      _owner;
      name = name.trim();
      document = document.trim();
      field = field.trim();
      key = key.trim();
      if (name.isEmpty ||
          key.isEmpty ||
          !RegExp(r'^[A-Za-z][A-Za-z0-9_-]{0,63}$').hasMatch(document) ||
          !RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,63}$').hasMatch(field) ||
          entries.any((e) => e.document == document)) {
        throw const FormatException('Check the API name, document and field.');
      }
      final reference = _db.collection(CollectionName.secrets).doc(document);
      await _db.runTransaction((transaction) async {
        if ((await transaction.get(reference)).exists) {
          throw const FormatException('Document already exists.');
        }
        transaction.set(reference, {
          'apiName': name,
          'fieldName': field,
          field: key,
        });
      });
      if (!entries.any((entry) => entry.document == document)) {
        final entry = ApiEntry(name, document, field);
        entry.key.value = key;
        entry.savedKey.value = key;
        entries.add(entry);
      }
      ToastService().showSuccessToast('API configuration added.');
    } catch (_) {
      ToastService().showErrorToast('Unable to add API configuration.');
      rethrow;
    }
  }

  Future<void> test(ApiEntry entry) async {
    if (entry.busy.value || entry.savedKey.value.isEmpty) return;
    entry.busy.value = true;
    entry.status.value = ApiStatus.checking;
    try {
      _owner;
      http.Response response;
      if (entry.document == 'googleAiStudio') {
        response = await http
            .get(
              Uri.https('generativelanguage.googleapis.com', '/v1beta/models'),
              headers: {'x-goog-api-key': entry.savedKey.value},
            )
            .timeout(const Duration(seconds: 15));
      } else if (entry.document == 'googleMapApi') {
        response = await http
            .post(
              Uri.https('places.googleapis.com', '/v1/places:searchText'),
              headers: {
                'X-Goog-Api-Key': entry.savedKey.value,
                'X-Goog-FieldMask': 'places.id',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'textQuery': 'New Delhi, India',
                'pageSize': 1,
              }),
            )
            .timeout(const Duration(seconds: 15));
      } else {
        entry.status.value = ApiStatus.untested;
        return;
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        entry.status.value = ApiStatus.working;
        entry.lastTested.value = DateTime.now();
        await _db.collection(CollectionName.secrets).doc(entry.document).set({
          'lastTestedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        ToastService().showSuccessToast('Connection working.');
      } else {
        entry.status.value = ApiStatus.failed;
        ToastService().showErrorToast(
          'Connection test failed. Check the key and API access.',
        );
      }
    } catch (_) {
      entry.status.value = ApiStatus.failed;
      ToastService().showErrorToast(
        'Connection test failed. Check your network and API access.',
      );
    } finally {
      entry.busy.value = false;
    }
  }

  @override
  void onClose() {
    _all?.cancel();
    super.onClose();
  }
}
