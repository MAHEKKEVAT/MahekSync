import 'package:get/get.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';

class YouthManagementBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<YouthManagementController>(
      () => YouthManagementController(),
    );
  }
}
