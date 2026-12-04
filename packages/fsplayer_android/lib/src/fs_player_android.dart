import 'package:flutter/widgets.dart';
import 'package:fsplayer_android/src/platform_view_player.dart';
import 'package:fsplayer_platform_interface/fsplayer_platform_interface.dart';

/// `fsplayer` 的 Android 平台实现类
class FsPlayerAndroid extends PigeonFsPlayerPlatform {
  FsPlayerAndroid._();

  static FsPlayerAndroid? _instance;

  static void registerWith() {
    _instance ??= FsPlayerAndroid._();
    FsPlayerPlatform.instance = _instance!;
  }

  @override
  Widget buildPlatformView(int playerId) {
    return PlatformViewPlayer(key: ValueKey<int>(playerId), playerId: playerId);
  }
}
