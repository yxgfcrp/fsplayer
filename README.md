# fsplayer

基于开源跨平台音视频内核 [debugly/fsplayer](https://github.com/debugly/fsplayer) 封装的 Flutter 视频播放插件。API 设计对齐官方 `video_player`，底层释放 FFmpeg 8 内核在硬件加速、4K/HDR、ASS 特效字幕及多协议上的能力。

## 平台支持

| Android |         iOS          | macOS |
| :---: |:--------------------:| :---: |
| ✅ 1.0.0 已支持（API 21+） | ✅ 1.0.0 已支持（IOS 13+） | 🚧 适配中 |

## 核心特性

* **强劲内核**：基于 `debugly/fsplayer`（FFmpeg 8.1.2），支持 4K、HDR、AV1、AVS3 解码与透明视频。
* **硬件加速**：Android 支持 Vulkan / OpenGL ES 3（适配 16 KB 内存页）；Apple 平台采用 Metal 零拷贝渲染。
* **全能字幕与音轨**：支持内嵌/外挂字幕（ASS/SRT/WebVTT/PGS）、多轨道切换及音画/字幕延迟微调。
* **多协议支持**：支持 HTTP(S)、HLS、RTSP、RTMP、本地文件、`ContentUri`、SMB 局域网及蓝光 ISO/BDMV。
* **画面与控制**：支持缩放模式、三轴旋转、色彩调节、逐帧步进及实时截图。

## 安装

```yaml
dependencies:
  fsplayer: ^1.0.0
```

## ⚠️ 包体积优化（自定义编译引入）

默认内置全量编解码器会导致包体积相对较大。若对安装包体积有要求，可前往 **[debugly/fsplayer](https://github.com/debugly/fsplayer/)** 查阅文档自行按需编译对应端产物后引入：
* 下载Flutter版FsPlayer源码自行替换下面内容
* **Android**：将自行编译生成的 `.aar` 放入插件 `android/libs/` 目录，并在 `android/build.gradle` 中通过 AAR 方式引入。
* **iOS / macOS**：将自行编译生成的 `FSPlayer.xcframework` 放入 `ios/Frameworks/`（或 `macos/Frameworks/`）目录，通过 `xcframework` 方式引入。

## 快速上手

### 1. 基础播放示例

```dart
import 'package:flutter/material.dart';
import 'package:fsplayer/fsplayer.dart';

class FsVideoDemo extends StatefulWidget {
  const FsVideoDemo({super.key});

  @override
  State<FsVideoDemo> createState() => _FsVideoDemoState();
}

class _FsVideoDemoState extends State<FsVideoDemo> {
  late final FsPlayerController _controller;

  @override
  void initState() {
    super.initState();
    // 支持 .network() / .file() / .contentUri()
    _controller = FsPlayerController.network(
      Uri.parse('https://example.com'),
      autoPlay: true,
    )..initialize().then((_) {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _controller.value.isInitialized
            ? FsPlayer(
                _controller,
                width: MediaQuery.of(context).size.width,
                height: 240,
              )
            : const CircularProgressIndicator(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _controller.playOrPause(),
        child: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
      ),
    );
  }
}
```

### 2. 常用高级 API 速查

```dart
// 播放控制
await _controller.seekTo(const Duration(seconds: 30)); // 跳转
await _controller.setPlaybackSpeed(1.5);               // 倍速
await _controller.setVolume(0.8);                      // 音量 (0.0~1.0)
await _controller.setLooping(true);                    // 循环播放
await _controller.stepToNextFrame();                   // 单帧步进

// 字幕与多轨道
await _controller.loadThenActiveSubtitle('/path/to/sub.ass'); // 加载外挂字幕
final tracks = await _controller.getTrackInfo();              // 获取音/字幕轨道
await _controller.selectTrack(streamIndex);                   // 切换轨道
await _controller.setSubtitleExtraDelay(0.5);                 // 字幕延迟微调(秒)
await _controller.setAudioExtraDelay(-0.2);                   // 音频延迟微调(秒)

// 画面调节与截图
await _controller.setScalingMode(FsScalingMode.aspectFit);    // 缩放模式
await _controller.setRotateDegrees(0, 0, 90);                 // 三轴旋转
await _controller.setColorPreference(brightness: 1.1);        // 亮度/饱和度/对比度
final Uint8List? img = await _controller.snapshot();          // 实时截图
```

### 3. `FsPlayerValue` 核心状态属性一览

通过 `_controller.value` 或 `ValueListenableBuilder` 可随时读取以下播放器状态：

| 属性 | 类型 | 说明 |
| :--- | :--- | :--- |
| `isInitialized` | `bool` | 播放器内核是否已初始化就绪 |
| `isPlaying` | `bool` | 是否正在播放 |
| `isBuffering` | `bool` | 是否处于缓冲中 |
| `isCompleted` | `bool` | 是否已播放结束 |
| `duration` / `position` | `Duration` | 视频总时长 / 当前播放进度 |
| `size` / `aspectRatio` | `Size` / `double` | 视频原始像素尺寸 / 宽高比 |
| `bufferingPercent` | `int` | 当前缓冲进度百分比（`0~100`） |
| `firstFrameRendered` | `bool` | 首帧画面是否已渲染 |
| `seekCompleted` | `bool` | Seek 操作是否完成 |
| `afterSeekFirstFrame` | `bool` | Seek 后的首帧画面是否已渲染 |
| `subtitleText` | `String?` | 当前时间点的字幕文本 |
| `hasError` / `errorWhat` / `errorExtra` | `bool` / `int?` | 是否发生错误及底层错误码 |

## 致谢与协议

* 底层内核基于 **[debugly/fsplayer](https://github.com)**，感谢原作者的开源贡献。
* 底层 `FSPlayer` 内核遵循 **LGPL-2.1-or-later** 开源协议。
