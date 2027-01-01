import 'package:get/get.dart';
import '../controllers/api_configuration_controller.dart';

class ApiConfigurationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ApiConfigurationController>(() => ApiConfigurationController());
  }
}
