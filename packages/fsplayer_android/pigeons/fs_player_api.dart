import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/fs_player_api.g.dart',
    kotlinOut:
        'android/src/main/kotlin/com/play/fsplayer_android/FsPlayerApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.play.fsplayer_android'),
  ),
)
enum FsSourceType { network, file, contentUri }

/// 播放状态，对应 FSPlayer 的 MP_STATE_*。
/// 注意：Android 的 playbackScheduleFromState() 里 MP_STATE_END(9) 会被
/// 归一化成 PLAYBACK_SCHEDULE_STOPPED(7)，对外通知里不会出现独立的 end。
/// 因此这里不保留 end，原生实现层用 FsPlaybackState.fromValue(9) → stopped。
enum FsPlaybackState {
  idle,
  initialized,
  preparing,
  prepared,
  started,
  paused,
  completed,
  stopped,
  error,
  unknown,
}

enum FsVideoViewType { textureView, platformView }

/// 轨道类型，对应 ITrackInfo 的 MEDIA_TRACK_TYPE_*。
enum FsTrackType { unknown, video, audio, subtitle, timedText, metadata }

/// 画面缩放模式，对应 FSPlayer 的 FS_SCALING_MODE_*。
enum FsScalingMode { aspectFit, aspectFill, fill }

/// 音频声道，对应 FSPlayer 的 AUDIO_CHANNEL_*。
enum FsAudioChannel { stereo, right, left }

/// 截屏类型，对应 FSPlayer 的 FS_SNAPSHOT_TYPE_*。
enum FsSnapshotType { origin, screen, effectOrigin, effectSubtitleOrigin }

/// 选项类别，和 Android 的 OPT_CATEGORY_* 对齐。
/// FORMAT=1, CODEC=2, SWS=3, PLAYER=4
enum FsOptionCategory { format, codec, sws, player }

class FsOption {
  FsOption({required this.category, required this.key, required this.value});

  String key;
  Object value;
  FsOptionCategory category;
}

/// 对齐 FSPlayer.java 的 EventHandler：
/// - MEDIA_PREPARED / MEDIA_PLAYBACK_COMPLETE / MEDIA_BUFFERING_UPDATE /
///   MEDIA_SEEK_COMPLETE / MEDIA_SET_VIDEO_SIZE / MEDIA_TIMED_TEXT /
///   MEDIA_ERROR / MEDIA_SET_VIDEO_SAR
/// - MEDIA_INFO 的 arg1 子类型：VIDEO_RENDERING_START / BUFFERING_START /
///   BUFFERING_END / PLAYBACK_STATE_CHANGED / AFTER_SEEK_FIRST_FRAME
enum FsVideoEventType {
  initialized, // MEDIA_PREPARED(1)
  completed, // MEDIA_PLAYBACK_COMPLETE(2)
  bufferingUpdate, // MEDIA_BUFFERING_UPDATE(3)
  seekComplete, // MEDIA_SEEK_COMPLETE(4)
  videoSizeChanged, // MEDIA_SET_VIDEO_SIZE(5) / MEDIA_SET_VIDEO_SAR(10001)
  timedText, // MEDIA_TIMED_TEXT(99)
  error, // MEDIA_ERROR(100)
  videoRenderingStart, // MEDIA_INFO + VIDEO_RENDERING_START
  bufferingStart, // MEDIA_INFO + BUFFERING_START
  bufferingEnd, // MEDIA_INFO + BUFFERING_END
  playbackStateChanged, // MEDIA_INFO + PLAYBACK_STATE_CHANGED
  afterSeekFirstFrame, // MEDIA_INFO + AFTER_SEEK_FIRST_FRAME
  unknown,
}

/// 字段与 FSPlayer.java EventHandler 的对应关系：
/// - initialized:           durationMs, loadState
/// - videoSizeChanged:      width/height（SIZE）或 sarNum/sarDen（SAR）
/// - bufferingUpdate:       percent（源码只给百分比，没有区间列表）
/// - bufferingStart/End:    loadState（LOAD_STATE_* 位掩码）
/// - playbackStateChanged:  playbackState
/// - videoRenderingStart:   firstFrameCostMs
/// - afterSeekFirstFrame:   seekFirstFrameCostMs
/// - timedText:             text
/// - error:                 what, extra
class FsVideoEvent {
  FsVideoEvent({
    required this.playerId,
    required this.eventType,
    this.durationMs,
    this.width,
    this.height,
    this.sarNum,
    this.sarDen,
    this.percent,
    this.playbackState,
    this.loadState,
    this.firstFrameCostMs,
    this.seekFirstFrameCostMs,
    this.text,
    this.what,
    this.extra,
  });

  int playerId;
  FsVideoEventType eventType;

  /// initialized 时有效，来自 getDuration()。
  int? durationMs;

  /// videoSizeChanged（SIZE）时有效。
  int? width;
  int? height;

  /// videoSizeChanged（SAR）时有效。
  int? sarNum;
  int? sarDen;

  /// bufferingUpdate 时有效，百分比 0~100。
  int? percent;

  /// playbackStateChanged 时有效，PLAYBACK_SCHEDULE_*。
  FsPlaybackState? playbackState;

  /// bufferingStart / bufferingEnd / initialized 时有效，LOAD_STATE_* 位掩码。
  int? loadState;

  /// videoRenderingStart 时有效，首帧耗时 ms。
  int? firstFrameCostMs;

  /// afterSeekFirstFrame 时有效，seek 后首帧耗时 ms。
  int? seekFirstFrameCostMs;

  /// timedText 时有效，字幕文本。
  String? text;

  /// error 时有效，MEDIA_ERROR 的 what / extra。
  int? what;
  int? extra;
}

class FsCreateRequest {
  FsCreateRequest({
    required this.uri,
    required this.sourceType,
    this.autoPlay = false,
    this.options = const [],
    this.viewType = FsVideoViewType.textureView,
    this.httpHeaders = const <String, String>{},
  });

  String uri;
  bool autoPlay;
  List<FsOption> options;
  FsSourceType sourceType;
  FsVideoViewType viewType;
  Map<String, String> httpHeaders;
}

class FsSubtitleConfig {
  FsSubtitleConfig({
    this.scale = 1.0,
    this.bottomMargin = 0.025,
    this.forceOverride = 0,
    this.fontName = '',
    this.primaryColour = 0xFFFFFF00,
    this.secondaryColour = 0x00FFFF00,
    this.backColour = 0x00000080,
    this.outlineColour = 0,
    this.outline = 1.0,
    this.fontsDir = '',
  });

  double scale;
  double bottomMargin;
  int forceOverride;
  String fontName;
  int primaryColour;
  int secondaryColour;
  int backColour;
  int outlineColour;
  double outline;
  String fontsDir;
}

/// 轨道信息。
class FsTrackInfo {
  FsTrackInfo({
    required this.index,
    required this.trackType,
    this.language,

    this.codec,
    this.bitrate,
    this.width,
    this.height,
    this.frameRate,
    this.sampleRate,
    this.channelCount,
  });

  int index;
  FsTrackType trackType;
  String? language;
  String? codec;
  int? bitrate;
  int? width;
  int? height;
  double? frameRate;
  int? sampleRate;
  int? channelCount;
}

/// fsplayer 控制接口。
@HostApi()
abstract class FsPlayerApi {
  // ---------- 生命周期 ----------
  int? create(FsCreateRequest request);

  void dispose(int playerId);

  // ---------- 播放控制 ----------
  void play(int playerId);

  void pause(int playerId);

  void stop(int playerId);

  void seekTo(int playerId, int positionMs);

  void setVolume(int playerId, double left, double right);

  void setLooping(int playerId, bool looping);

  void setPlaybackSpeed(int playerId, double speed);

  void setScreenOnWhilePlaying(int playerId, bool screenOn);

  void setOption(int playerId, FsOption option);

  // ---------- 状态查询 ----------
  int getCurrentPosition(int playerId);

  int getDuration(int playerId);

  bool isPlaying(int playerId);

  bool isPreparing(int playerId);

  // ---------- 轨道信息 ----------
  List<FsTrackInfo> getTrackInfo(int playerId);

  void selectTrack(int playerId, int stream);

  void deselectTrack(int playerId, int stream);

  int getSelectedTrack(int playerId, int trackType);

  // ---------- fsplayer 专有 ----------
  @async
  Uint8List? snapshot(int playerId, FsSnapshotType type);

  bool loadThenActiveSubtitle(int playerId, String path);

  int addOnlyExternalSubtitle(int playerId, String path);

  void setAudioChannel(int playerId, FsAudioChannel channel);

  FsAudioChannel getAudioChannel(int playerId);

  double getSubtitleExtraDelay(int playerId);

  void setSubtitleExtraDelay(int playerId, double delay);

  double getAudioExtraDelay(int playerId);

  void setAudioExtraDelay(int playerId, double delay);

  void stepToNextFrame(int playerId);

  void setRotateDegrees(int playerId, double x, double y, double z);

  void setScalingMode(int playerId, FsScalingMode mode);

  FsScalingMode getScalingMode(int playerId);

  void setColorPreference(
    int playerId,
    double brightness,
    double saturation,
    double contrast,
  );

  int getPlayableDuration(int playerId);

  void setSubtitlePreference(int playerId, FsSubtitleConfig config);

  void setSurfaceSize(int playerId, int width, int height);
}

/// 事件通道。
@EventChannelApi()
abstract class FsVideoEventChannel {
  FsVideoEvent videoEvents();
}
