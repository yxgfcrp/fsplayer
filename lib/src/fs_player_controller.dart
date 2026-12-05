import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fsplayer/fsplayer.dart';

/// `fsplayer` 视频播放器核心控制器
///
/// 负责管理播放器生命周期、播放控制、音视频轨道切换、外挂字幕、画面特效及实时 PCM 音频流。
///
/// ### 渲染视图模式（[viewType]）选型提示：
/// * **[FsVideoViewType.textureView]（默认）**：外接纹理渲染，滑动列表与层级叠加性能最佳。
///   **注意（iOS 平台限制）**：该模式仅输出原始解码帧，不支持渲染外挂/内嵌字幕、色彩调节（亮度/饱和度/对比度）、画面旋转及特效截图。
/// * **[FsVideoViewType.platformView]**：原生视图渲染（Android 为 SurfaceView，iOS 为 UIKitView）。
///   **在 iOS 平台上使用字幕、色彩滤镜、画面旋转或特效截图时，必须指定此模式。**
class FsPlayerController extends ValueNotifier<FsPlayerValue> {
  FsPlayerController.network(
    Uri url, {
    this.autoPlay = true,
    this.options = const [],
    this.httpHeaders = const <String, String>{},
    this.viewType = FsVideoViewType.textureView,
  })  : dataSource = url.toString(),
        dataSourceType = FsDataSourceType.network,
        super(const FsPlayerValue.uninitialized());

  FsPlayerController.file(
    File file, {
    this.autoPlay = true,
    this.options = const [],
    this.viewType = FsVideoViewType.textureView,
    this.httpHeaders = const <String, String>{},
  })  : dataSource = Uri.file(file.absolute.path).toString(),
        dataSourceType = FsDataSourceType.file,
        super(const FsPlayerValue.uninitialized());

  FsPlayerController.contentUri(
    Uri contentUri, {
    this.autoPlay = true,
    this.options = const [],
    this.viewType = FsVideoViewType.textureView,
  })  : assert(
          defaultTargetPlatform == TargetPlatform.android,
          'FsPlayerController.contentUri 仅支持 Android 平台。',
        ),
        dataSource = contentUri.toString(),
        dataSourceType = FsDataSourceType.contentUri,
        httpHeaders = const <String, String>{},
        super(const FsPlayerValue.uninitialized());

  final bool autoPlay;
  final String dataSource;

  final List<FsOption> options;
  final FsVideoViewType viewType;

  final Map<String, String> httpHeaders;
  final FsDataSourceType dataSourceType;

  static const int kUninitializedPlayerId = -1;
  int _playerId = kUninitializedPlayerId;

  int get playerId => _playerId;

  Timer? _timer;

  bool _isSeeking = false;

  bool _isRecording = false;

  bool get isRecording => _isRecording;

  bool _isDisposed = false;
  Completer<void>? _creatingCompleter;
  Completer<void>? _initializingCompleter;

  StreamSubscription<FsAudioPcmEvent>? _audioPcmSub;
  StreamController<FsAudioPcmEvent>? _audioPcmController;
  StreamSubscription<FsVideoEvent>? _eventSubscription;

  // ========== 初始化 ==========

  /// 初始化原生播放器实例并异步准备播放
  Future<void> initialize() async {
    if (_initializingCompleter != null) {
      return _initializingCompleter!.future;
    }

    _creatingCompleter = Completer<void>();
    _initializingCompleter = Completer<void>();

    final source = FsDataSource(
      uri: dataSource,
      sourceType: dataSourceType,
      httpHeaders: httpHeaders,
    );

    final creationOptions = FsCreationOptions(
      dataSource: source,
      options: options,
      autoPlay: autoPlay,
      viewType: viewType,
    );

    try {
      _playerId = (await FsPlayerPlatform.instance.create(creationOptions)) ??
          kUninitializedPlayerId;
    } catch (e, st) {
      _creatingCompleter!.completeError(e, st);
      _initializingCompleter!.completeError(e, st);
      rethrow;
    }

    _creatingCompleter!.complete();

    if (_playerId == kUninitializedPlayerId) {
      const err = FsPlayerException(what: -1, extra: -1);
      _initializingCompleter!.completeError(err);
      return _initializingCompleter!.future;
    }

    void eventListener(FsVideoEvent event) {
      if (_isDisposed) return;
      switch (event.eventType) {
        case FsVideoEventType.initialized:
          final Duration duration = event.durationMs != null
              ? Duration(milliseconds: event.durationMs!)
              : Duration.zero;
          final Size size = (event.width != null && event.height != null)
              ? Size(event.width!.toDouble(), event.height!.toDouble())
              : Size.zero;

          value = value.copyWith(
            duration: duration,
            size: size,
            isInitialized: true,
            isPlaying: autoPlay,
            isCompleted: false,
            clearError: true,
            firstFrameRendered: false,
            seekCompleted: false,
            afterSeekFirstFrame: false,
          );
          if (!_initializingCompleter!.isCompleted) {
            _initializingCompleter!.complete();
          }
          if (autoPlay) {
            _startPositionTimer();
          }

        case FsVideoEventType.completed:
          _timer?.cancel();
          _timer = null;
          value = value.copyWith(
            isPlaying: false,
            isCompleted: true,
            position: value.duration,
          );

        case FsVideoEventType.bufferingStart:
          value = value.copyWith(isBuffering: true);

        case FsVideoEventType.bufferingEnd:
          value = value.copyWith(isBuffering: false);

        case FsVideoEventType.videoSizeChanged:
          if (event.width != null && event.height != null) {
            value = value.copyWith(
              size: Size(event.width!.toDouble(), event.height!.toDouble()),
            );
          }

        case FsVideoEventType.playbackStateChanged:
          if (event.playbackState != null) {
            value = value.copyWith(playbackState: event.playbackState);
          }

        case FsVideoEventType.videoRenderingStart:
          value = value.copyWith(firstFrameRendered: true);

        case FsVideoEventType.seekComplete:
          _isSeeking = false;
          value = value.copyWith(seekCompleted: true);

        case FsVideoEventType.afterSeekFirstFrame:
          value = value.copyWith(afterSeekFirstFrame: true);

        case FsVideoEventType.timedText:
          value = value.copyWith(subtitleText: event.text);

        case FsVideoEventType.error:
          _isSeeking = false;
          _timer?.cancel();
          _timer = null;
          value = value.copyWith(
            errorWhat: event.what,
            errorExtra: event.extra,
            isBuffering: false,
            isPlaying: false,
          );
          if (!_initializingCompleter!.isCompleted) {
            _initializingCompleter!.completeError(
              FsPlayerException(what: event.what, extra: event.extra),
            );
          }

        case FsVideoEventType.unknown:
          break;
      }
    }

    void errorListener(Object obj) {
      if (_isDisposed) return;
      _timer?.cancel();
      _timer = null;
      value = value.copyWith(
        errorWhat: obj is FsPlayerException ? obj.what : null,
        errorExtra: obj is FsPlayerException ? obj.extra : null,
        isBuffering: false,
        isPlaying: false,
      );
      if (!_initializingCompleter!.isCompleted) {
        _initializingCompleter!.completeError(obj);
      }
    }

    _eventSubscription = FsPlayerPlatform.instance
        .videoEventsFor(_playerId)
        .listen(eventListener, onError: errorListener);

    return _initializingCompleter!.future;
  }

  void _startPositionTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (timer) async {
      if (_isDisposed || !value.isPlaying) {
        timer.cancel();
        return;
      }
      if (_isSeeking) return; // 正在 Seek 过程中，忽略旧进度覆盖，防止进度条回弹
      try {
        final pos = await FsPlayerPlatform.instance.getPosition(_playerId);
        if (_isDisposed || !value.isPlaying || _isSeeking) return;
        _updatePosition(pos);
      } catch (_) {}
    });
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    final creating = _creatingCompleter;
    if (creating != null && !creating.isCompleted) {
      try {
        await creating.future;
      } catch (_) {}
    }
    if (_isDisposed) return;
    _isDisposed = true;

    if (_initializingCompleter != null &&
        !_initializingCompleter!.isCompleted) {
      _initializingCompleter!.completeError(
        StateError('FsPlayerController 在初始化完成前已被销毁。'),
      );
    }

    _timer?.cancel();
    _timer = null;
    await _audioPcmSub?.cancel();
    _audioPcmSub = null;
    await _audioPcmController?.close();
    _audioPcmController = null;
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    if (_playerId != kUninitializedPlayerId) {
      await FsPlayerPlatform.instance.dispose(_playerId);
      _playerId = kUninitializedPlayerId;
    }
    super.dispose();
  }

  // ========== 播放控制 ==========

  /// 开始或恢复播放
  Future<void> play() async {
    if (_isDisposedOrNotInitialized) return;
    if (value.isCompleted ||
        (value.duration > Duration.zero && value.position >= value.duration)) {
      await seekTo(Duration.zero);
    }
    if (value.isPlaying) return;
    value = value.copyWith(isPlaying: true, isCompleted: false);
    await FsPlayerPlatform.instance.play(_playerId);
    _startPositionTimer();
  }

  /// 暂停播放
  Future<void> pause() async {
    if (_isDisposedOrNotInitialized) return;
    if (!value.isPlaying) return;
    _timer?.cancel();
    _timer = null;
    value = value.copyWith(isPlaying: false);
    await FsPlayerPlatform.instance.pause(_playerId);
  }

  /// 切换播放与暂停状态
  Future<void> playOrPause() async {
    if (_isDisposedOrNotInitialized) return;
    if (value.isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  /// 停止播放并断开底层拉流与解码（保留播放器实例与渲染纹理）
  Future<void> stop() async {
    if (_isDisposedOrNotInitialized) return;
    _timer?.cancel();
    _timer = null;
    value = value.copyWith(isPlaying: false);
    await FsPlayerPlatform.instance.stop(_playerId);
  }

  ///跳转到指定播放位置 [accurate] 是否开启精准 Seek（默认 `false` 极速定位关键帧；`true` 逐帧解码精确到毫秒）。
  Future<void> seekTo(Duration position, {bool accurate = false}) async {
    if (_isDisposedOrNotInitialized) return;
    if (value.duration > Duration.zero && position > value.duration) {
      position = value.duration;
    } else if (position < Duration.zero) {
      position = Duration.zero;
    }
    _isSeeking = true;
    value = value.copyWith(seekCompleted: false, afterSeekFirstFrame: false);
    _updatePosition(position);
    try {
      await FsPlayerPlatform.instance.seekTo(
        _playerId,
        position,
        accurate: accurate,
      );
    } catch (_) {
      _isSeeking = false;
      rethrow;
    }
  }

  /// 设置播放器音量（范围 `0.0` ~ `1.0`）
  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    value = value.copyWith(volume: clamped);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setVolume(_playerId, clamped);
  }

  /// 设置是否开启循环播放
  Future<void> setLooping(bool looping) async {
    value = value.copyWith(isLooping: looping);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setLooping(_playerId, looping);
  }

  /// 设置播放倍速（必须大于 0）
  Future<void> setPlaybackSpeed(double speed) async {
    if (speed <= 0) throw ArgumentError.value(speed, 'speed', '倍速必须大于 0');
    value = value.copyWith(playbackSpeed: speed);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setPlaybackSpeed(_playerId, speed);
  }

  void _updatePosition(Duration position) {
    if (_isDisposed) return;
    if (value.duration > Duration.zero && position > value.duration) {
      position = value.duration;
    }
    if (position < Duration.zero) position = Duration.zero;
    value = value.copyWith(
      position: position,
      isCompleted: value.duration > Duration.zero && position >= value.duration,
    );
  }

  /// 获取当前已缓冲到的可播放时间位置
  Future<Duration> getPlayableDuration() async {
    if (_isDisposedOrNotInitialized) return Duration.zero;
    return FsPlayerPlatform.instance.getPlayableDuration(_playerId);
  }

// ========== 外挂字幕与延迟 ==========

  /// 加载并立即激活外挂字幕文件（支持本地路径或网络 URL）
  Future<bool> loadThenActiveSubtitle(String path) async {
    if (_isDisposedOrNotInitialized) return false;
    return FsPlayerPlatform.instance.loadThenActiveSubtitle(_playerId, path);
  }

  /// 仅挂载单个外挂字幕文件但不立即激活（返回分配的轨道索引）
  Future<int> addOnlyExternalSubtitle(String path) async {
    if (_isDisposedOrNotInitialized) return -1;
    return FsPlayerPlatform.instance.addOnlyExternalSubtitle(_playerId, path);
  }

  /// 批量挂载多个外挂字幕文件但不立即激活（返回实际添加成功的数量）
  Future<int> addOnlyExternalSubtitles(List<String> paths) async {
    if (_isDisposedOrNotInitialized) return -1;
    return FsPlayerPlatform.instance.addOnlyExternalSubtitles(_playerId, paths);
  }

  /// 设置字幕额外时间延迟（单位：秒，正数延后，负数提前）
  Future<void> setSubtitleExtraDelay(double delay) async {
    value = value.copyWith(subtitleExtraDelay: delay);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setSubtitleExtraDelay(_playerId, delay);
  }

  /// 获取当前字幕额外时间延迟（单位：秒）
  Future<double> getSubtitleExtraDelay() async {
    if (_isDisposedOrNotInitialized) return 0.0;
    return FsPlayerPlatform.instance.getSubtitleExtraDelay(_playerId);
  }

// ========== 声道与音频延迟 ==========

  /// 设置音频输出声道模式（立体声 / 左声道 / 右声道）
  Future<void> setAudioChannel(FsAudioChannel channel) async {
    value = value.copyWith(audioChannel: channel);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setAudioChannel(_playerId, channel);
  }

  /// 获取当前音频输出声道模式
  Future<FsAudioChannel> getAudioChannel() async {
    if (_isDisposedOrNotInitialized) return FsAudioChannel.stereo;
    return FsPlayerPlatform.instance.getAudioChannel(_playerId);
  }

  /// 设置音频额外时间延迟（单位：秒，正数延后，负数提前）
  Future<void> setAudioExtraDelay(double delay) async {
    value = value.copyWith(audioExtraDelay: delay);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setAudioExtraDelay(_playerId, delay);
  }

  /// 获取当前音频额外时间延迟（单位：秒）
  Future<double> getAudioExtraDelay() async {
    if (_isDisposedOrNotInitialized) return 0.0;
    return FsPlayerPlatform.instance.getAudioExtraDelay(_playerId);
  }

// ========== 画面与特效控制 ==========

  /// 开启或关闭底层 PCM 音频采样监听开关
  Future<void> setAudioPcmEnabled(bool enabled) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setAudioPcmEnabled(_playerId, enabled);
  }

  /// 截取当前视频画面并返回 PNG 字节数据
  Future<Uint8List?> snapshot({
    FsSnapshotType type = FsSnapshotType.screen,
  }) async {
    if (_isDisposedOrNotInitialized) return null;
    return FsPlayerPlatform.instance.snapshot(_playerId, type);
  }

  /// 逐帧步进到下一帧画面
  Future<void> stepToNextFrame() async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.stepToNextFrame(_playerId);
  }

  /// 设置视频画面填充缩放模式
  Future<void> setScalingMode(FsScalingMode mode) async {
    value = value.copyWith(scalingMode: mode);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setScalingMode(_playerId, mode);
  }

  /// 获取当前视频画面填充缩放模式
  Future<FsScalingMode> getScalingMode() async {
    if (_isDisposedOrNotInitialized) return FsScalingMode.aspectFit;
    return FsPlayerPlatform.instance.getScalingMode(_playerId);
  }

  /// 设置画面在 X / Y / Z 三轴上的旋转角度（单位：度）
  Future<void> setRotateDegrees(double x, double y, double z) async {
    value = value.copyWith(rotateDegrees: FsRotateDegrees(x: x, y: y, z: z));
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setRotateDegrees(_playerId, x, y, z);
  }

  /// 获取当前画面在 X / Y / Z 三轴上的旋转角度（单位：度）
  Future<FsRotateDegrees> getRotateDegrees() async {
    if (_isDisposedOrNotInitialized) return FsRotateDegrees.zero;
    final degrees = await FsPlayerPlatform.instance.getRotateDegrees(_playerId);
    value = value.copyWith(rotateDegrees: degrees);
    return degrees;
  }

  /// 调节视频画面色彩参数（亮度、饱和度、对比度）
  Future<void> setColorPreference({
    double brightness = 1.0,
    double saturation = 1.0,
    double contrast = 1.0,
  }) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setColorPreference(
      _playerId,
      brightness: brightness,
      saturation: saturation,
      contrast: contrast,
    );
  }

// ========== 轨道与样式配置 ==========

  /// 获取当前媒体的所有音视频及字幕轨道列表
  Future<List<FsTrackInfo>> getTrackInfo() async {
    if (_isDisposedOrNotInitialized) return const [];
    return FsPlayerPlatform.instance.getTrackInfo(_playerId);
  }

  /// 激活并切换到指定索引 [streamIndex] 的轨道
  Future<void> selectTrack(int streamIndex) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.selectTrack(_playerId, streamIndex);
  }

  /// 关闭或取消选中指定索引 [streamIndex] 的轨道
  Future<void> deselectTrack(int streamIndex) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.deselectTrack(_playerId, streamIndex);
  }

  /// 查询指定类型 [trackType] 当前选中的轨道索引（未选中返回 -1）
  Future<int> getSelectedTrack(FsTrackType trackType) async {
    if (_isDisposedOrNotInitialized) return -1;
    return FsPlayerPlatform.instance.getSelectedTrack(_playerId, trackType);
  }

  /// 设置字幕渲染样式偏好
  Future<void> setSubtitleStyle(FsSubtitleConfig config) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setSubtitlePreference(_playerId, config);
  }

  /// 设置底层播放器内核日志输出级别
  Future<void> setLogLevel(FsLogLevel level) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setLogLevel(_playerId, level);
  }

  /// 开始无损录制当前播放的音视频流到本地 [path]（推荐 `.mp4` 或 `.mkv` 后缀）
  ///
  /// - 支持直播流（RTMP / HLS / HTTP-FLV）及点播流片段截取；
  /// - [path] 必须传入 App 可写的私有沙盒路径；
  /// - 返回 `0` 表示启动成功，负数表示失败。
  Future<int> startFastRecord(String path) async {
    if (_isDisposedOrNotInitialized || _isRecording) return -1;
    final ret =
        await FsPlayerPlatform.instance.startFastRecord(_playerId, path);
    if (ret == 0) _isRecording = true;
    return ret;
  }

  /// 停止录制并完成文件封装（必须在销毁播放器前调用，否则生成的视频可能无法播放）
  ///
  /// 返回 `0` 表示停止成功。
  Future<int> stopFastRecord() async {
    if (_isDisposedOrNotInitialized || !_isRecording) return -1;
    final ret = await FsPlayerPlatform.instance.stopFastRecord(_playerId);
    _isRecording = false;
    return ret;
  }

  /// - 实时 PCM 音频采样数据流
  /// - 首个订阅者 .listen() 时自动开启底层 PCM 采样；
  /// - 最后一个订阅者 .cancel() 后自动关闭底层采样以节省资源。
  Stream<FsAudioPcmEvent> get onAudioPcm {
    if (_isDisposedOrNotInitialized) {
      return const Stream.empty();
    }
    _audioPcmController ??= StreamController.broadcast(
      onListen: () {
        if (_isDisposedOrNotInitialized) return;
        FsPlayerPlatform.instance.setAudioPcmEnabled(_playerId, true);
        _audioPcmSub =
            FsPlayerPlatform.instance.audioPcmEventsFor(_playerId).listen(
          (event) {
            if (!(_audioPcmController?.isClosed ?? true)) {
              _audioPcmController?.add(event);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!(_audioPcmController?.isClosed ?? true)) {
              _audioPcmController?.addError(error, stackTrace);
            }
          },
        );
      },
      onCancel: () async {
        await _audioPcmSub?.cancel();
        _audioPcmSub = null;
        if (!_isDisposedOrNotInitialized) {
          await FsPlayerPlatform.instance.setAudioPcmEnabled(_playerId, false);
        }
      },
    );
    return _audioPcmController!.stream;
  }

  /// 断流或弱网切换（如 Wi-Fi 切 5G）时主动触发底层网络重连
  Future<void> httpHookReconnect() async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.httpHookReconnect(_playerId);
  }

  /// 获取当前实时网络速度、音视频缓冲时长及 HDR 内容标识快照
  Future<FsPlaybackMetrics> getPlaybackMetrics() async {
    if (_isDisposedOrNotInitialized) return const FsPlaybackMetrics();
    return FsPlayerPlatform.instance.getPlaybackMetrics(_playerId);
  }

  /// 设置高斯模糊背景图（用于填充 AspectFit 模式下的黑边留白，传 `null` 清除）
  ///
  /// 通常传入视频封面图或音频专辑封面的字节数据（PNG / JPEG / WebP）。
  Future<void> setBackgroundImage(Uint8List? imageBytes) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setBackgroundImage(_playerId, imageBytes);
  }

  /// 设置背景高斯模糊参数
  ///
  /// - [iterations]：高斯模糊迭代次数（默认 `3`，至少为 `1`，值越大越平滑）；
  /// - [sigma]：单次高斯模糊半径（默认 `30.0`，必须大于 `0`，值越大越模糊）。
  Future<void> setBackgroundBlur({
    int iterations = 3,
    double sigma = 30.0,
  }) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setBackgroundBlur(
      _playerId,
      iterations: iterations < 1 ? 1 : iterations,
      sigma: sigma <= 0 ? 30.0 : sigma,
    );
  }

  /// 设置无视频区域（黑边）的纯色背景（默认纯黑）
  ///
  /// 注意：若同时设置了 [setBackgroundImage] 高斯模糊背景图，黑边将由背景图填满，此颜色不会显示。
  Future<void> setBackgroundColor(Color color) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setBackgroundColor(_playerId, color);
  }

  bool get _isDisposedOrNotInitialized => _isDisposed || !value.isInitialized;
}

class FsPlayerException implements Exception {
  const FsPlayerException({this.what, this.extra});

  final int? what;
  final int? extra;

  @override
  String toString() => 'FsPlayerException(what: $what, extra: $extra)';
}
