import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'fsplayer_android_method_channel.dart';

abstract class FsplayerAndroidPlatform extends PlatformInterface {
  /// Constructs a FsplayerAndroidPlatform.
  FsplayerAndroidPlatform() : super(token: _token);

  static final Object _token = Object();

  static FsplayerAndroidPlatform _instance = MethodChannelFsplayerAndroid();

  /// The default instance of [FsplayerAndroidPlatform] to use.
  ///
  /// Defaults to [MethodChannelFsplayerAndroid].
  static FsplayerAndroidPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [FsplayerAndroidPlatform] when
  /// they register themselves.
  static set instance(FsplayerAndroidPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
