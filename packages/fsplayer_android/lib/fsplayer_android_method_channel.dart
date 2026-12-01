import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'fsplayer_android_platform_interface.dart';

/// An implementation of [FsplayerAndroidPlatform] that uses method channels.
class MethodChannelFsplayerAndroid extends FsplayerAndroidPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('fsplayer_android');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
