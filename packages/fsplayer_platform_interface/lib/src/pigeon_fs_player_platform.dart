import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:fsplayer_platform_interface/fsplayer_platform_interface.dart';

/// 基于 Pigeon 通信的跨平台播放器公共基类
///
/// 封装了所有通用的接口调用、EventChannel 事件流分发与数据类型转换，
/// 子类（如 Android / iOS）仅需实现 [buildPlatformView] 提供原生视图即可。
abstract class PigeonFsPlayerPlatform extends FsPlayerPlatform {
  final _api = FsPlayerApi();

  late final Stream<PlatformFsVideoEvent> _rawEventStream = videoEvents();

  late final Stream<PlatformFsAudioPcmEvent> _rawPcmStream = audioPcmEvents();

  /// 存储每个播放器对应的异步事件流控制器（playerId -> StreamController）
  final _controllers = <int, StreamController<FsVideoEvent>>{};

  /// 存储每个播放器对应的 Pigeon 原始事件订阅（playerId -> StreamSubscription）
  final _subscriptions = <int, StreamSubscription<dynamic>>{};

  /// 记录每个播放器创建时选用的渲染视图模式（playerId -> FsVideoViewType）
  final _viewTypes = <int, FsVideoViewType>{};

  final _pcmSubscriptions = <int, StreamSubscription<dynamic>>{};
  final _pcmControllers = <int, StreamController<FsAudioPcmEvent>>{};

  // ==================== 生命周期 ====================

  @override
  Future<void> dispose(int playerId) async {
    _viewTypes.remove(playerId);
    await _subscriptions.remove(playerId)?.cancel();
    await _controllers.remove(playerId)?.close();
    await _pcmSubscriptions.remove(playerId)?.cancel();
    await _pcmControllers.remove(playerId)?.close();
    await _api.dispose(playerId);
  }

  // ==================== 创建与事件监听 ====================

  @override
  Future<int?> create(FsCreationOptions options) async {
    final request = PlatformFsCreateRequest(
      sourceType: _toPigeonSourceType(options.dataSource.sourceType),
      uri: options.dataSource.uri,
      autoPlay: options.autoPlay,
      httpHeaders: options.dataSource.httpHeaders,
      options: options.options.map(_toPigeonOption).toList(),
      viewType: _toPigeonViewType(options.viewType),
    );

    final id = await _api.create(request);
    if (id != null) {
      _viewTypes[id] = options.viewType;
      _listen(id);
    }
    return id;
  }

  void _listen(int playerId) {
    if (_subscriptions.containsKey(playerId)) return;

    final controller = _controllers.putIfAbsent(
      playerId,
      () => StreamController<FsVideoEvent>.broadcast(),
    );

    _subscriptions[playerId] =
        _rawEventStream.where((event) => event.playerId == playerId).listen(
      (pigeonEvent) {
        if (!controller.isClosed) {
          controller.add(_fromPigeonEvent(pigeonEvent));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      },
    );
  }

  @override
  Stream<FsVideoEvent> videoEventsFor(int playerId) =>
      _controllers[playerId]?.stream ?? const Stream.empty();

  // ==================== 实时 PCM 输出 ====================

  @override
  Future<void> setAudioPcmEnabled(int playerId, bool enabled) {
    return _api.setAudioPcmEnabled(playerId, enabled);
  }

  @override
  Stream<FsAudioPcmEvent> audioPcmEventsFor(int playerId) {
    if (!_viewTypes.containsKey(playerId)) {
      return const Stream.empty();
    }

    return _pcmControllers
        .putIfAbsent(
          playerId,
          () => StreamController<FsAudioPcmEvent>.broadcast(
            onListen: () => _startListenPcm(playerId),
            onCancel: () => _stopListenPcm(playerId),
          ),
        )
        .stream;
  }

  void _startListenPcm(int playerId) {
    if (_pcmSubscriptions.containsKey(playerId)) return;

    final controller = _pcmControllers[playerId];
    if (controller == null || controller.isClosed) return;

    _pcmSubscriptions[playerId] =
        _rawPcmStream.where((event) => event.playerId == playerId).listen(
      (pigeonEvent) {
        if (!controller.isClosed) {
          controller.add(_fromPigeonPcmEvent(pigeonEvent));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      },
    );
  }

  Future<void> _stopListenPcm(int playerId) async {
    await _pcmSubscriptions.remove(playerId)?.cancel();
  }

  // ==================== 视图构建 ====================

  @override
  Widget buildView(int playerId) {
    final viewType = _viewTypes[playerId] ?? FsVideoViewType.textureView;
    switch (viewType) {
      case FsVideoViewType.textureView:
        return Texture(textureId: playerId);
      case FsVideoViewType.platformView:
        return buildPlatformView(playerId);
    }
  }

  @protected
  Widget buildPlatformView(int playerId);

  @override
  Future<void> setSurfaceSize(int playerId, int width, int height) async {
    await _api.setSurfaceSize(playerId, width, height);
  }

  // ==================== 播放控制 ====================

  @override
  Future<void> play(int playerId) => _api.play(playerId);

  @override
  Future<void> pause(int playerId) => _api.pause(playerId);

  @override
  Future<void> stop(int playerId) => _api.stop(playerId);

  @override
  Future<void> seekTo(
    int playerId,
    Duration position, {
    bool accurate = false,
  }) =>
      _api.seekTo(playerId, position.inMilliseconds, accurate);

  @override
  Future<void> setVolume(int playerId, double volume) =>
      _api.setVolume(playerId, volume, volume);

  @override
  Future<void> setLooping(int playerId, bool looping) =>
      _api.setLooping(playerId, looping);

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) =>
      _api.setPlaybackSpeed(playerId, speed);

  @override
  Future<void> setOption(int playerId, FsOption option) =>
      _api.setOption(playerId, _toPigeonOption(option));

  // ==================== 状态查询 ====================

  @override
  Future<Duration> getPosition(int playerId) async =>
      Duration(milliseconds: await _api.getCurrentPosition(playerId));

  @override
  Future<Duration> getDuration(int playerId) async =>
      Duration(milliseconds: await _api.getDuration(playerId));

  @override
  Future<Duration> getPlayableDuration(int playerId) async =>
      Duration(milliseconds: await _api.getPlayableDuration(playerId));

  @override
  Future<void> setLogLevel(int playerId, FsLogLevel level) =>
      _api.setLogLevel(playerId, PlatformFsLogLevel.values[level.index]);

  // ==================== 轨道与声道 ====================

  @override
  Future<List<FsTrackInfo>> getTrackInfo(int playerId) async {
    final list = await _api.getTrackInfo(playerId);
    return list
        .map(
          (p) => FsTrackInfo(
            index: p.index,
            trackType: _fromPigeonTrackType(p.trackType),
            language: p.language,
            codec: p.codec,
            bitrate: p.bitrate,
            width: p.width,
            height: p.height,
            frameRate: p.frameRate,
            sampleRate: p.sampleRate,
            channelCount: p.channelCount,
          ),
        )
        .toList();
  }

  @override
  Future<void> selectTrack(int playerId, int index) =>
      _api.selectTrack(playerId, index);

  @override
  Future<void> deselectTrack(int playerId, int index) =>
      _api.deselectTrack(playerId, index);

  @override
  Future<int> getSelectedTrack(int playerId, FsTrackType trackType) =>
      _api.getSelectedTrack(playerId, _toPigeonTrackType(trackType));

  @override
  Future<void> setAudioChannel(int playerId, FsAudioChannel channel) =>
      _api.setAudioChannel(playerId, _toPigeonAudioChannel(channel));

  @override
  Future<FsAudioChannel> getAudioChannel(int playerId) async {
    final p = await _api.getAudioChannel(playerId);
    return _fromPigeonAudioChannel(p);
  }

  // ==================== fsplayer 专有功能 ====================

  @override
  Future<Uint8List?> snapshot(int playerId, FsSnapshotType type) =>
      _api.snapshot(playerId, _toPigeonSnapshotType(type));

  @override
  Future<void> stepToNextFrame(int playerId) => _api.stepToNextFrame(playerId);

  @override
  Future<void> setRotateDegrees(int playerId, double x, double y, double z) =>
      _api.setRotateDegrees(playerId, x, y, z);

  @override
  Future<FsRotateDegrees> getRotateDegrees(int playerId) async {
    final p = await _api.getRotateDegrees(playerId);
    return FsRotateDegrees(x: p.x, y: p.y, z: p.z);
  }

  @override
  Future<int> startFastRecord(int playerId, String path) =>
      _api.startFastRecord(playerId, path);

  @override
  Future<int> stopFastRecord(int playerId) => _api.stopFastRecord(playerId);

  @override
  Future<void> setScalingMode(int playerId, FsScalingMode mode) =>
      _api.setScalingMode(playerId, _toPigeonScalingMode(mode));

  @override
  Future<FsScalingMode> getScalingMode(int playerId) async {
    final p = await _api.getScalingMode(playerId);
    return _fromPigeonScalingMode(p);
  }

  @override
  Future<void> setColorPreference(
    int playerId, {
    required double brightness,
    required double saturation,
    required double contrast,
  }) =>
      _api.setColorPreference(playerId, brightness, saturation, contrast);

  @override
  Future<void> setBackgroundImage(int playerId, Uint8List? imageBytes) =>
      _api.setBackgroundImage(playerId, imageBytes);

  @override
  Future<void> setBackgroundBlur(
    int playerId, {
    int iterations = 3,
    double sigma = 30.0,
  }) =>
      _api.setBackgroundBlur(playerId, iterations, sigma);

  @override
  Future<void> setBackgroundColor(int playerId, Color color) =>
      _api.setBackgroundColor(playerId, color.toARGB32());

  @override
  Future<void> httpHookReconnect(int playerId) =>
      _api.httpHookReconnect(playerId);

  @override
  Future<FsPlaybackMetrics> getPlaybackMetrics(int playerId) async {
    final raw = await _api.getPlaybackMetrics(playerId);
    return FsPlaybackMetrics(
      tcpSpeedBytesPerSec: raw.tcpSpeedBytesPerSec,
      videoCachedDurationMs: raw.videoCachedDurationMs,
      audioCachedDurationMs: raw.audioCachedDurationMs,
      isHdrContent: raw.isHdrContent,
    );
  }

  // ==================== 字幕与音画延迟 ====================

  @override
  Future<bool> loadThenActiveSubtitle(int playerId, String path) =>
      _api.loadThenActiveSubtitle(playerId, path);

  @override
  Future<int> addOnlyExternalSubtitle(int playerId, String path) =>
      _api.addOnlyExternalSubtitle(playerId, path);

  @override
  Future<int> addOnlyExternalSubtitles(int playerId, List<String> paths) =>
      _api.addOnlyExternalSubtitles(playerId, paths);

  @override
  Future<void> setSubtitlePreference(int playerId, FsSubtitleConfig config) =>
      _api.setSubtitlePreference(
        playerId,
        PlatformFsSubtitleConfig(
          scale: config.scale,
          bottomMargin: config.bottomMargin,
          forceOverride: config.forceOverride,
          fontName: config.fontName,
          primaryColour: config.primaryColour,
          secondaryColour: config.secondaryColour,
          backColour: config.backColour,
          outlineColour: config.outlineColour,
          outline: config.outline,
          fontsDir: config.fontsDir,
        ),
      );

  @override
  Future<void> setSubtitleExtraDelay(int playerId, double delay) =>
      _api.setSubtitleExtraDelay(playerId, delay);

  @override
  Future<double> getSubtitleExtraDelay(int playerId) =>
      _api.getSubtitleExtraDelay(playerId);

  @override
  Future<void> setAudioExtraDelay(int playerId, double delay) =>
      _api.setAudioExtraDelay(playerId, delay);

  @override
  Future<double> getAudioExtraDelay(int playerId) =>
      _api.getAudioExtraDelay(playerId);

  // ==================== 类型转换辅助方法 ====================
  FsAudioPcmEvent _fromPigeonPcmEvent(PlatformFsAudioPcmEvent e) {
    final Int16List pcm16;
    if (e.isFlushed || e.bytes.isEmpty) {
      pcm16 = Int16List(0);
    } else if (e.bytes.offsetInBytes.isEven) {
      pcm16 = e.bytes.buffer.asInt16List(
        e.bytes.offsetInBytes,
        e.bytes.lengthInBytes ~/ 2,
      );
    } else {
      pcm16 = Uint8List.fromList(e.bytes).buffer.asInt16List();
    }
    return FsAudioPcmEvent(
      playerId: e.playerId,
      samples: pcm16,
      sampleRate: e.sampleRate,
      channels: e.channels,
      isFlushed: e.isFlushed,
    );
  }

  PlatformFsVideoViewType _toPigeonViewType(FsVideoViewType type) =>
      switch (type) {
        FsVideoViewType.textureView => PlatformFsVideoViewType.textureView,
        FsVideoViewType.platformView => PlatformFsVideoViewType.platformView,
      };

  PlatformFsOption _toPigeonOption(FsOption o) => PlatformFsOption(
        category: _toPigeonCategory(o.category),
        key: o.key,
        value: o.value,
      );

  PlatformFsOptionCategory _toPigeonCategory(FsOptionCategory c) => switch (c) {
        FsOptionCategory.format => PlatformFsOptionCategory.format,
        FsOptionCategory.codec => PlatformFsOptionCategory.codec,
        FsOptionCategory.sws => PlatformFsOptionCategory.sws,
        FsOptionCategory.player => PlatformFsOptionCategory.player,
      };

  PlatformFsSourceType _toPigeonSourceType(FsDataSourceType type) =>
      switch (type) {
        FsDataSourceType.network => PlatformFsSourceType.network,
        FsDataSourceType.file => PlatformFsSourceType.file,
        FsDataSourceType.contentUri => PlatformFsSourceType.contentUri,
      };

  PlatformFsTrackType _toPigeonTrackType(FsTrackType type) => switch (type) {
        FsTrackType.unknown => PlatformFsTrackType.unknown,
        FsTrackType.video => PlatformFsTrackType.video,
        FsTrackType.audio => PlatformFsTrackType.audio,
        FsTrackType.timedText => PlatformFsTrackType.timedText,
        FsTrackType.subtitle => PlatformFsTrackType.subtitle,
        FsTrackType.metadata => PlatformFsTrackType.metadata,
      };

  FsTrackType _fromPigeonTrackType(PlatformFsTrackType type) => switch (type) {
        PlatformFsTrackType.unknown => FsTrackType.unknown,
        PlatformFsTrackType.video => FsTrackType.video,
        PlatformFsTrackType.audio => FsTrackType.audio,
        PlatformFsTrackType.timedText => FsTrackType.timedText,
        PlatformFsTrackType.subtitle => FsTrackType.subtitle,
        PlatformFsTrackType.metadata => FsTrackType.metadata,
      };

  PlatformFsSnapshotType _toPigeonSnapshotType(FsSnapshotType t) => switch (t) {
        FsSnapshotType.origin => PlatformFsSnapshotType.origin,
        FsSnapshotType.screen => PlatformFsSnapshotType.screen,
        FsSnapshotType.effectOrigin => PlatformFsSnapshotType.effectOrigin,
        FsSnapshotType.effectSubtitleOrigin =>
          PlatformFsSnapshotType.effectSubtitleOrigin,
      };

  PlatformFsScalingMode _toPigeonScalingMode(FsScalingMode m) => switch (m) {
        FsScalingMode.aspectFit => PlatformFsScalingMode.aspectFit,
        FsScalingMode.aspectFill => PlatformFsScalingMode.aspectFill,
        FsScalingMode.fill => PlatformFsScalingMode.fill,
      };

  FsScalingMode _fromPigeonScalingMode(PlatformFsScalingMode m) => switch (m) {
        PlatformFsScalingMode.aspectFit => FsScalingMode.aspectFit,
        PlatformFsScalingMode.aspectFill => FsScalingMode.aspectFill,
        PlatformFsScalingMode.fill => FsScalingMode.fill,
      };

  PlatformFsAudioChannel _toPigeonAudioChannel(FsAudioChannel c) => switch (c) {
        FsAudioChannel.stereo => PlatformFsAudioChannel.stereo,
        FsAudioChannel.right => PlatformFsAudioChannel.right,
        FsAudioChannel.left => PlatformFsAudioChannel.left,
      };

  FsAudioChannel _fromPigeonAudioChannel(PlatformFsAudioChannel c) =>
      switch (c) {
        PlatformFsAudioChannel.stereo => FsAudioChannel.stereo,
        PlatformFsAudioChannel.right => FsAudioChannel.right,
        PlatformFsAudioChannel.left => FsAudioChannel.left,
      };

  FsVideoEvent _fromPigeonEvent(PlatformFsVideoEvent e) {
    return FsVideoEvent(
      playerId: e.playerId,
      eventType: _fromPigeonEventType(e.eventType),
      durationMs: e.durationMs,
      width: e.width,
      height: e.height,
      sarNum: e.sarNum,
      sarDen: e.sarDen,
      playbackState: e.playbackState != null
          ? _fromPigeonPlaybackState(e.playbackState!)
          : null,
      loadState: e.loadState,
      firstFrameCostMs: e.firstFrameCostMs,
      seekFirstFrameCostMs: e.seekFirstFrameCostMs,
      text: e.text,
      what: e.what,
      extra: e.extra,
    );
  }

  FsVideoEventType _fromPigeonEventType(PlatformFsVideoEventType type) =>
      switch (type) {
        PlatformFsVideoEventType.initialized => FsVideoEventType.initialized,
        PlatformFsVideoEventType.completed => FsVideoEventType.completed,
        PlatformFsVideoEventType.seekComplete => FsVideoEventType.seekComplete,
        PlatformFsVideoEventType.videoSizeChanged =>
          FsVideoEventType.videoSizeChanged,
        PlatformFsVideoEventType.timedText => FsVideoEventType.timedText,
        PlatformFsVideoEventType.error => FsVideoEventType.error,
        PlatformFsVideoEventType.videoRenderingStart =>
          FsVideoEventType.videoRenderingStart,
        PlatformFsVideoEventType.bufferingStart =>
          FsVideoEventType.bufferingStart,
        PlatformFsVideoEventType.bufferingEnd => FsVideoEventType.bufferingEnd,
        PlatformFsVideoEventType.playbackStateChanged =>
          FsVideoEventType.playbackStateChanged,
        PlatformFsVideoEventType.afterSeekFirstFrame =>
          FsVideoEventType.afterSeekFirstFrame,
        PlatformFsVideoEventType.unknown => FsVideoEventType.unknown,
      };

  FsPlaybackState _fromPigeonPlaybackState(PlatformFsPlaybackState state) =>
      switch (state) {
        PlatformFsPlaybackState.idle => FsPlaybackState.idle,
        PlatformFsPlaybackState.initialized => FsPlaybackState.initialized,
        PlatformFsPlaybackState.preparing => FsPlaybackState.preparing,
        PlatformFsPlaybackState.prepared => FsPlaybackState.prepared,
        PlatformFsPlaybackState.started => FsPlaybackState.started,
        PlatformFsPlaybackState.paused => FsPlaybackState.paused,
        PlatformFsPlaybackState.completed => FsPlaybackState.completed,
        PlatformFsPlaybackState.stopped => FsPlaybackState.stopped,
        PlatformFsPlaybackState.error => FsPlaybackState.error,
        PlatformFsPlaybackState.unknown => FsPlaybackState.unknown,
      };
}
