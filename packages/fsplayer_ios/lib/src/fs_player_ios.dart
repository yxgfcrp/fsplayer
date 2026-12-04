import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fsplayer_platform_interface/fsplayer_platform_interface.dart';

/// `fsplayer` 的 iOS 平台实现类
class FsPlayerIos extends PigeonFsPlayerPlatform {
  FsPlayerIos._();

  static FsPlayerIos? _instance;

  static void registerWith() {
    _instance ??= FsPlayerIos._();
    FsPlayerPlatform.instance = _instance!;
  }

  @override
  Widget buildPlatformView(int playerId) {
    return IgnorePointer(
      child: UiKitView(
        key: ValueKey<int>(playerId),
        viewType: 'com.play.fsplayer/video_view',
        creationParams: playerId,
        creationParamsCodec: const StandardMessageCodec(),
        gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
      ),
    );
  }
}
