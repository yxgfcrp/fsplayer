
import 'fsplayer_android_platform_interface.dart';

class FsplayerAndroid {
  Future<String?> getPlatformVersion() {
    return FsplayerAndroidPlatform.instance.getPlatformVersion();
  }
}
