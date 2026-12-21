import 'package:get/get.dart';
import '../controllers/copies_bar_controller.dart';

class CopiesBarBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CopiesBarController>(() => CopiesBarController());
  }
}
