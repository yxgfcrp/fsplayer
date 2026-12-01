import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'fsplayer_method_channel.dart';

abstract class FsplayerPlatform extends PlatformInterface {
  /// Constructs a FsplayerPlatform.
  FsplayerPlatform() : super(token: _token);

  static final Object _token = Object();

  static FsplayerPlatform _instance = MethodChannelFsplayer();

  /// The default instance of [FsplayerPlatform] to use.
  ///
  /// Defaults to [MethodChannelFsplayer].
  static FsplayerPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [FsplayerPlatform] when
  /// they register themselves.
  static set instance(FsplayerPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
