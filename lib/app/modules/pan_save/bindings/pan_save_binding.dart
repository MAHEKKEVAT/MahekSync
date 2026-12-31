import 'package:get/get.dart';
import '../controllers/pan_save_controller.dart';

class PanSaveBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<PanSaveController>(() => PanSaveController());
}
