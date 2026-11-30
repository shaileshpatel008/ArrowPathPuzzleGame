import 'package:get/get.dart';

import '../../album/controllers/album_controller.dart';
import '../../daily/controllers/daily_controller.dart';
import '../../home/controllers/home_controller.dart';
import '../../levels/controllers/levels_controller.dart';
import '../../profile/controllers/profile_controller.dart';
import '../../settings/controllers/settings_controller.dart';
import '../controllers/shell_controller.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(ShellController.new, fenix: true);
    Get.lazyPut(HomeController.new, fenix: true);
    Get.lazyPut(LevelsController.new, fenix: true);
    Get.lazyPut(AlbumController.new, fenix: true);
    Get.lazyPut(ProfileController.new, fenix: true);
    Get.lazyPut(DailyController.new, fenix: true);
    Get.lazyPut(SettingsController.new, fenix: true);
  }
}

/// Daily and Settings open as pages on top of the shell.
class DailyBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(DailyController.new, fenix: true);
}

class SettingsBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(SettingsController.new, fenix: true);
}
