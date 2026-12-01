
import 'fsplayer_platform_interface.dart';

class Fsplayer {
  Future<String?> getPlatformVersion() {
    return FsplayerPlatform.instance.getPlatformVersion();
  }
}
