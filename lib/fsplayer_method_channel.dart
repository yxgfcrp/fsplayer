import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'fsplayer_platform_interface.dart';

/// An implementation of [FsplayerPlatform] that uses method channels.
class MethodChannelFsplayer extends FsplayerPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('fsplayer');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
