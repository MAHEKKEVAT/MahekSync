import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../../../constant/toast_service.dart';
import '../../../firestore_utills/pan_save_firestore_utils.dart';
import '../../../models/pan_save_model.dart';

class PanSaveController extends GetxController {
  PanSaveController({Stream<User?>? sessions}) : _sessions = sessions;
  final Stream<User?>? _sessions;

  final aiFilledFields = <String>{};

  final applicants = <PanSaveModel>[].obs;
  final search = ''.obs;
  final grid = true.obs;
  final loading = true.obs;
  final busy = false.obs;
  final error = ''.obs;
  StreamSubscription<User?>? _auth;
  StreamSubscription<List<PanSaveModel>>? _records;
  Timer? _timeout;

  @override
  void onInit() {
    super.onInit();
    _auth = (_sessions ?? FirebaseAuth.instance.authStateChanges()).listen(
      (_) => reload(),
    );
  }

  List<PanSaveModel> get results {
    final q = search.value.trim().toLowerCase();
    if (q.isEmpty) return applicants.toList();
    return applicants
        .where(
          (a) => [
            a.fullName,
            [
              a.lastName,
              a.firstName,
              a.middleName,
            ].where((s) => s.isNotEmpty).join(" "),
            a.nameAsPerAadhaar,
            a.emailId,
            a.phoneNumber,
          ].any((v) => v.toLowerCase().contains(q)),
        )
        .toList();
  }

  void reload() {
    _records?.cancel();
    applicants.clear();
    search.value = '';
    error.value = '';
    loading.value = true;
    _timeout?.cancel();
    _timeout = Timer(
      const Duration(seconds: 15),
      () => _failure(TimeoutException('Offline')),
    );
    try {
      _records = PanSaveFirestoreUtils.watch().listen((items) {
        _timeout?.cancel();
        applicants.value = items;
        error.value = '';
        loading.value = false;
      }, onError: _failure);
    } catch (e) {
      _failure(e);
    }
  }

  void _failure(Object e) {
    _timeout?.cancel();
    applicants.clear();
    error.value = message(e);
    loading.value = false;
    ToastService().showErrorToast(error.value);
  }

  String message(Object error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Access denied. Check your account and Firestore permissions.';
    }
    if (error is TimeoutException ||
        error is FirebaseException && error.code == 'unavailable') {
      return 'Connection unavailable. Check your network and retry.';
    }
    return 'Unable to access applicant data. Please try again.';
  }

  Future<bool> submit(PanSaveModel model, {bool delete = false}) async {
    if (busy.value) return false;
    busy.value = true;
    try {
      if (delete) {
        await PanSaveFirestoreUtils.delete(model);
      } else {
        await PanSaveFirestoreUtils.save(model);
      }
      ToastService().showSuccessToast(
        delete
            ? 'Applicant deleted'
            : model.id == null
            ? 'Applicant added'
            : 'Applicant updated',
      );
      return true;
    } catch (e) {
      ToastService().showErrorToast(message(e));
      return false;
    } finally {
      busy.value = false;
    }
  }

  @override
  void onClose() {
    aiFilledFields.clear();
    _auth?.cancel();
    _records?.cancel();
    _timeout?.cancel();
    super.onClose();
  }
}
