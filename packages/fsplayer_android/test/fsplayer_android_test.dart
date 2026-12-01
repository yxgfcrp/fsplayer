import 'package:flutter_test/flutter_test.dart';
import 'package:fsplayer_android/fsplayer_android.dart';
import 'package:fsplayer_android/fsplayer_android_platform_interface.dart';
import 'package:fsplayer_android/fsplayer_android_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockFsplayerAndroidPlatform
    with MockPlatformInterfaceMixin
    implements FsplayerAndroidPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final FsplayerAndroidPlatform initialPlatform = FsplayerAndroidPlatform.instance;

  test('$MethodChannelFsplayerAndroid is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelFsplayerAndroid>());
  });

  test('getPlatformVersion', () async {
    FsplayerAndroid fsplayerAndroidPlugin = FsplayerAndroid();
    MockFsplayerAndroidPlatform fakePlatform = MockFsplayerAndroidPlatform();
    FsplayerAndroidPlatform.instance = fakePlatform;

    expect(await fsplayerAndroidPlugin.getPlatformVersion(), '42');
  });
}
