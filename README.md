# fsplayer

基于开源跨平台音视频内核 [debugly/fsplayer](https://github.com/debugly/fsplayer) 封装的 Flutter 视频播放插件。API 设计对齐官方 `video_player`，底层释放 FFmpeg 8 内核在硬件加速、4K/HDR、ASS 特效字幕及多协议上的能力。

## 平台支持

| Android |         iOS          | macOS |
| :---: |:--------------------:| :---: |
| ✅ 1.0.0 已支持（API 21+） | ✅ 1.0.0 已支持（IOS 13+） | 🚧 适配中 |

## 核心特性

* **强劲解码内核**：基于 `debugly/fsplayer`（FFmpeg 8.1.2），全面支持 4K、HDR、AV1、AVS3 编码及带透明通道（Alpha）的视频播放。
* **多端硬件加速**：Android 支持 Vulkan / OpenGL ES 3（原生适配 16 KB 内存页）；Apple 平台采用 Metal 零拷贝渲染，兼顾高画质与低功耗。
* **双模式渲染引擎**：支持 `textureView`（外接纹理）与 `platformView`（原生视图）灵活切换，适配列表滑动与复杂特效等不同业务场景。
* **全能字幕与音轨**：支持内嵌及外挂字幕（ASS/SRT/WebVTT/PGS）、动态样式调节、多音轨/字幕轨切换，以及音画与字幕的毫秒级延迟微调。
* **多协议与流媒体**：无缝支持 HTTP(S)、HLS、RTSP、RTMP、本地文件、`ContentUri`、SMB 局域网及蓝光 ISO/BDMV。
* **画面控制与音频流**：提供缩放模式、三轴空间旋转、色彩滤镜调节、逐帧步进、多类型截图，以及实时原始 PCM 音频采样流输出。

## 渲染视图模式说明（Texture vs PlatformView）

插件在初始化 `FsPlayerController` 时支持通过 `viewType` 指定渲染模式（默认为 `FsVideoViewType.textureView`）：

| 渲染模式 | 底层机制 | 适用场景与平台差异 |
| :--- | :--- | :--- |
| **`textureView`（默认）** | Flutter 外接纹理渲染 | 性能最佳，完美支持列表滑动、圆角裁剪及 Flutter 层级随意叠加。<br>**注意（iOS 限制）**：iOS 端在此模式下仅输出解码后的原始视频帧（`CVPixelBuffer`），**不支持**内嵌/外挂字幕渲染、色彩调节、画面三轴旋转及带特效截图。 |
| **`platformView`** | 原生视图嵌入（Android 为 `SurfaceView`，iOS 为 `UIKitView`） | **在 iOS 平台上使用字幕、色彩滤镜、画面旋转或特效截图时，必须使用此模式。** |

> [!NOTE]
> **关于 iOS 端 `platformView` 模式的说明**
> 本插件的 `platformView` 模式仅嵌入原生视频画面渲染层（`UIView` / Metal 渲染画布），**不包含任何原生自带的播放控制栏（HUD）、进度条或系统手势组件**。所有播放控制 UI（如进度条、全屏按钮、手势调节等）均完全交由开发者在 Flutter 层自由定制与叠加。


## 安装

```yaml
dependencies:
  fsplayer: ^1.0.0
```

## 📦 包体积说明与按需裁剪

为保证开箱即用的全格式播放体验，插件默认集成了包含完整 FFmpeg 编解码器的原生依赖，因此会增加一定的安装包体积。

如果您的业务场景仅需支持特定音视频格式，或对 App 安装包体积有严格限制，可前往 **[debugly/fsplayer](https://github.com/debugly/fsplayer/)** 参考官方编译文档，按需裁剪编解码器并编译生成精简版原生产物，随后通过本地引入替换默认依赖：

* **Android 端**：将自定义编译的 `.aar` 放入宿主项目或插件的 `android/libs/` 目录，并在 `build.gradle` 中替换为本地 AAR 依赖。
* **iOS / macOS 端**：将自定义编译的 `FSPlayer.xcframework` 放入 `ios/Frameworks/`（或 `macos/Frameworks/`）目录，在 `.podspec` 中切换为本地 Framework 引用。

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
                height: 250,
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

### 2. 常用 API 速查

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
| `firstFrameRendered` | `bool` | 首帧画面是否已渲染 |
| `seekCompleted` | `bool` | Seek 操作是否完成 |
| `afterSeekFirstFrame` | `bool` | Seek 后的首帧画面是否已渲染 |
| `subtitleText` | `String?` | 当前时间点的字幕文本 |
| `hasError` / `errorWhat` / `errorExtra` | `bool` / `int?` | 是否发生错误及底层错误码 |

## 致谢

* 底层内核基于 **[debugly/fsplayer](https://github.com)**，感谢原作者的开源贡献。
