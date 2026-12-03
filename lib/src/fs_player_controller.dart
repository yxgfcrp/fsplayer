import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fsplayer/fsplayer.dart';

class FsPlayerController extends ValueNotifier<FsPlayerValue> {
  FsPlayerController.network(
    Uri url, {
    this.autoPlay = true,
    this.options = const [],
    this.httpHeaders = const <String, String>{},
    this.viewType = FsVideoViewType.textureView,
  }) : dataSource = url.toString(),
       dataSourceType = FsDataSourceType.network,
       super(const FsPlayerValue.uninitialized());

  FsPlayerController.file(
    File file, {
    this.autoPlay = true,
    this.options = const [],
    this.viewType = FsVideoViewType.textureView,
    this.httpHeaders = const <String, String>{},
  }) : dataSource = Uri.file(file.absolute.path).toString(),
       dataSourceType = FsDataSourceType.file,
       super(const FsPlayerValue.uninitialized());

  FsPlayerController.contentUri(
    Uri contentUri, {
    this.autoPlay = true,
    this.options = const [],
    this.viewType = FsVideoViewType.textureView,
  }) : assert(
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
  bool _isDisposed = false;
  Completer<void>? _creatingCompleter;
  Completer<void>? _initializingCompleter;
  StreamSubscription<FsAudioPcmEvent>? _audioPcmSub;
  StreamController<FsAudioPcmEvent>? _audioPcmController;
  StreamSubscription<FsVideoEvent>? _eventSubscription;

  // ========== 初始化 ==========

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
      _playerId =
          (await FsPlayerPlatform.instance.create(creationOptions)) ??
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

        case FsVideoEventType.bufferingUpdate:
          value = value.copyWith(bufferingPercent: event.percent ?? 0);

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
          value = value.copyWith(seekCompleted: true);

        case FsVideoEventType.afterSeekFirstFrame:
          value = value.copyWith(afterSeekFirstFrame: true);

        case FsVideoEventType.timedText:
          value = value.copyWith(subtitleText: event.text);

        case FsVideoEventType.error:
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
      try {
        final pos = await FsPlayerPlatform.instance.getPosition(_playerId);
        if (_isDisposed || !value.isPlaying) return;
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

  Future<void> play() async {
    if (_isDisposedOrNotInitialized) return;

    if (value.duration > Duration.zero && value.position >= value.duration) {
      await seekTo(Duration.zero);
    }

    if (value.isPlaying) return;

    value = value.copyWith(isPlaying: true, isCompleted: false);
    await FsPlayerPlatform.instance.play(_playerId);
    _startPositionTimer();
  }

  Future<void> pause() async {
    if (_isDisposedOrNotInitialized) return;
    if (!value.isPlaying) return;

    _timer?.cancel();
    _timer = null;
    value = value.copyWith(isPlaying: false);
    await FsPlayerPlatform.instance.pause(_playerId);
  }

  Future<void> playOrPause() async {
    if (_isDisposedOrNotInitialized) return;
    if (value.isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> seekTo(Duration position) async {
    if (_isDisposedOrNotInitialized) return;
    if (value.duration > Duration.zero && position > value.duration) {
      position = value.duration;
    } else if (position < Duration.zero) {
      position = Duration.zero;
    }
    value = value.copyWith(seekCompleted: false, afterSeekFirstFrame: false);
    await FsPlayerPlatform.instance.seekTo(_playerId, position);
    _updatePosition(position);
  }

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    value = value.copyWith(volume: clamped);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setVolume(_playerId, clamped);
  }

  Future<void> setLooping(bool looping) async {
    value = value.copyWith(isLooping: looping);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setLooping(_playerId, looping);
  }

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

  // ========== 外挂字幕与延迟 ==========
  Future<bool> loadThenActiveSubtitle(String path) async {
    if (_isDisposedOrNotInitialized) return false;
    return FsPlayerPlatform.instance.loadThenActiveSubtitle(_playerId, path);
  }

  Future<int> addOnlyExternalSubtitle(String path) async {
    if (_isDisposedOrNotInitialized) return -1;
    return FsPlayerPlatform.instance.addOnlyExternalSubtitle(_playerId, path);
  }

  Future<int> addOnlyExternalSubtitles(List<String> paths) async {
    if (_isDisposedOrNotInitialized) return -1;
    return FsPlayerPlatform.instance.addOnlyExternalSubtitles(_playerId, paths);
  }

  Future<void> setSubtitleExtraDelay(double delay) async {
    value = value.copyWith(subtitleExtraDelay: delay);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setSubtitleExtraDelay(_playerId, delay);
  }

  Future<double> getSubtitleExtraDelay() async {
    if (_isDisposedOrNotInitialized) return 0.0;
    return FsPlayerPlatform.instance.getSubtitleExtraDelay(_playerId);
  }

  // ========== 声道与音频延迟 ==========
  Future<void> setAudioChannel(FsAudioChannel channel) async {
    value = value.copyWith(audioChannel: channel);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setAudioChannel(_playerId, channel);
  }

  Future<FsAudioChannel> getAudioChannel() async {
    if (_isDisposedOrNotInitialized) return FsAudioChannel.stereo;
    return FsPlayerPlatform.instance.getAudioChannel(_playerId);
  }

  Future<void> setAudioExtraDelay(double delay) async {
    value = value.copyWith(audioExtraDelay: delay);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setAudioExtraDelay(_playerId, delay);
  }

  Future<double> getAudioExtraDelay() async {
    if (_isDisposedOrNotInitialized) return 0.0;
    return FsPlayerPlatform.instance.getAudioExtraDelay(_playerId);
  }

  Future<void> setAudioPcmEnabled(bool enabled) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setAudioPcmEnabled(_playerId, enabled);
  }

  Future<Uint8List?> snapshot({
    FsSnapshotType type = FsSnapshotType.screen,
  }) async {
    if (_isDisposedOrNotInitialized) return null;
    return FsPlayerPlatform.instance.snapshot(_playerId, type);
  }

  Future<void> stepToNextFrame() async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.stepToNextFrame(_playerId);
  }

  Future<void> setScalingMode(FsScalingMode mode) async {
    value = value.copyWith(scalingMode: mode);
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setScalingMode(_playerId, mode);
  }

  Future<FsScalingMode> getScalingMode() async {
    if (_isDisposedOrNotInitialized) return FsScalingMode.aspectFit;
    return FsPlayerPlatform.instance.getScalingMode(_playerId);
  }

  Future<void> setRotateDegrees(double x, double y, double z) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setRotateDegrees(_playerId, x, y, z);
  }

  Future<FsRotateDegrees> getRotateDegrees() async {
    if (_isDisposedOrNotInitialized) return FsRotateDegrees.zero;
    final degrees = await FsPlayerPlatform.instance.getRotateDegrees(_playerId);
    value = value.copyWith(rotateDegrees: degrees);
    return degrees;
  }

  Future setColorPreference({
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

  Future<List<FsTrackInfo>> getTrackInfo() async {
    if (_isDisposedOrNotInitialized) return const [];
    return FsPlayerPlatform.instance.getTrackInfo(_playerId);
  }

  Future<void> selectTrack(int streamIndex) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.selectTrack(_playerId, streamIndex);
  }

  Future<void> deselectTrack(int streamIndex) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.deselectTrack(_playerId, streamIndex);
  }

  Future<int> getSelectedTrack(FsTrackType trackType) async {
    if (_isDisposedOrNotInitialized) return -1;
    return FsPlayerPlatform.instance.getSelectedTrack(_playerId, trackType);
  }

  Future<void> setSubtitleStyle(FsSubtitleConfig config) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setSubtitlePreference(_playerId, config);
  }

  Future<void> setLogLevel(FsLogLevel level) async {
    if (_isDisposedOrNotInitialized) return;
    await FsPlayerPlatform.instance.setLogLevel(_playerId, level);
  }

  /// 实时 PCM 音频采样数据流（返回系统原生 Stream，可直接 .listen 或接入 StreamBuilder）
  ///
  /// - 首个订阅者 `.listen()` 时自动开启底层 PCM 采样；
  /// - 最后一个订阅者 `.cancel()` 后自动关闭底层采样以节省资源。
  Stream<FsAudioPcmEvent> get onAudioPcm {
    if (_isDisposedOrNotInitialized) {
      return const Stream.empty();
    }
    _audioPcmController ??= StreamController<FsAudioPcmEvent>.broadcast(
      onListen: () {
        if (_isDisposedOrNotInitialized) return;
        FsPlayerPlatform.instance.setAudioPcmEnabled(_playerId, true);
        _audioPcmSub = FsPlayerPlatform.instance
            .audioPcmEventsFor(_playerId)
            .listen(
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

  bool get _isDisposedOrNotInitialized => _isDisposed || !value.isInitialized;
}

class FsPlayerException implements Exception {
  const FsPlayerException({this.what, this.extra});

  final int? what;
  final int? extra;

  @override
  String toString() => 'FsPlayerException(what: $what, extra: $extra)';
}
