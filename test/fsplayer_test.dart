import 'package:flutter_test/flutter_test.dart';
import 'package:fsplayer/fsplayer.dart';
import 'package:fsplayer/fsplayer_platform_interface.dart';
import 'package:fsplayer/fsplayer_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockFsplayerPlatform
    with MockPlatformInterfaceMixin
    implements FsplayerPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final FsplayerPlatform initialPlatform = FsplayerPlatform.instance;

  test('$MethodChannelFsplayer is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelFsplayer>());
  });

  test('getPlatformVersion', () async {
    Fsplayer fsplayerPlugin = Fsplayer();
    MockFsplayerPlatform fakePlatform = MockFsplayerPlatform();
    FsplayerPlatform.instance = fakePlatform;

    expect(await fsplayerPlugin.getPlatformVersion(), '42');
  });
}
