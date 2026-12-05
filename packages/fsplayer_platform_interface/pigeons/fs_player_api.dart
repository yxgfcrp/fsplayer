import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/fs_player_api.g.dart',
    kotlinOut:
        '../fsplayer_android/android/src/main/kotlin/com/play/fsplayer_android/FsPlayerApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.play.fsplayer_android'),
    swiftOut:
        '../fsplayer_ios/ios/fsplayer_ios/Sources/fsplayer_ios/FsPlayerApi.g.swift',
    swiftOptions: SwiftOptions(),
  ),
)
enum PlatformFsSourceType { file, contentUri, network }

enum PlatformFsLogLevel {
  unknown,
  defaultLevel,
  verbose,
  debug,
  info,
  warn,
  error,
  fatal,
  silent,
}

enum PlatformFsPlaybackState {
  unknown,
  idle,
  initialized,
  preparing,
  prepared,
  started,
  paused,
  completed,
  stopped,
  error,
}

enum PlatformFsVideoViewType { textureView, platformView }

enum PlatformFsTrackType {
  unknown,
  video,
  audio,
  timedText,
  subtitle,
  metadata,
}

enum PlatformFsScalingMode { aspectFit, aspectFill, fill }

enum PlatformFsAudioChannel { stereo, right, left }

enum PlatformFsSnapshotType {
  origin,
  screen,
  effectOrigin,
  effectSubtitleOrigin,
}

enum PlatformFsOptionCategory { format, codec, sws, player }

class PlatformFsOption {
  PlatformFsOption({
    required this.category,
    required this.key,
    required this.value,
  });

  String key;
  Object value;
  PlatformFsOptionCategory category;
}

enum PlatformFsVideoEventType {
  initialized,
  completed,
  bufferingStart,
  bufferingEnd,
  seekComplete,
  videoSizeChanged,
  playbackStateChanged,
  videoRenderingStart,
  afterSeekFirstFrame,
  timedText,
  error,
  unknown,
}

class PlatformFsVideoEvent {
  PlatformFsVideoEvent({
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
  PlatformFsVideoEventType eventType;
  int? durationMs;
  int? width;
  int? height;
  int? sarNum;
  int? sarDen;
  int? percent;
  PlatformFsPlaybackState? playbackState;
  int? loadState;
  int? firstFrameCostMs;
  int? seekFirstFrameCostMs;
  String? text;
  int? what;
  int? extra;
}

class PlatformFsAudioPcmEvent {
  PlatformFsAudioPcmEvent({
    required this.playerId,
    required this.bytes,
    required this.sampleRate,
    required this.channels,
    required this.isFlushed,
  });

  int playerId;
  Uint8List bytes;
  int sampleRate;
  int channels;
  bool isFlushed;
}

class PlatformFsPlaybackMetrics {
  PlatformFsPlaybackMetrics({
    required this.tcpSpeedBytesPerSec,
    required this.videoCachedDurationMs,
    required this.audioCachedDurationMs,
    required this.isHdrContent,
  });

  int tcpSpeedBytesPerSec;
  int videoCachedDurationMs;
  int audioCachedDurationMs;
  bool isHdrContent;
}

class PlatformFsCreateRequest {
  PlatformFsCreateRequest({
    required this.uri,
    required this.sourceType,
    this.autoPlay = false,
    this.options = const [],
    this.viewType = PlatformFsVideoViewType.textureView,
    this.httpHeaders = const <String, String>{},
  });

  String uri;
  bool autoPlay;
  List<PlatformFsOption> options;
  PlatformFsSourceType sourceType;
  PlatformFsVideoViewType viewType;
  Map<String, String> httpHeaders;
}

class PlatformFsSubtitleConfig {
  PlatformFsSubtitleConfig({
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

class PlatformFsRotateDegrees {
  PlatformFsRotateDegrees({required this.x, required this.y, required this.z});

  double x;
  double y;
  double z;
}

class PlatformFsTrackInfo {
  PlatformFsTrackInfo({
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
  String? language;
  String? codec;
  int? bitrate;
  int? width;
  int? height;
  double? frameRate;
  int? sampleRate;
  int? channelCount;
  PlatformFsTrackType trackType;
}

@HostApi()
abstract class FsPlayerApi {
  int? create(PlatformFsCreateRequest request);

  void dispose(int playerId);

  void play(int playerId);

  void pause(int playerId);

  void stop(int playerId);

  void seekTo(int playerId, int positionMs, bool accurate);

  void setVolume(int playerId, double left, double right);

  void setLooping(int playerId, bool looping);

  void setPlaybackSpeed(int playerId, double speed);

  void setOption(int playerId, PlatformFsOption option);

  int getCurrentPosition(int playerId);

  int getDuration(int playerId);

  int getPlayableDuration(int playerId);

  List<PlatformFsTrackInfo> getTrackInfo(int playerId);

  void selectTrack(int playerId, int index);

  void deselectTrack(int playerId, int index);

  int getSelectedTrack(int playerId, PlatformFsTrackType trackType);

  @async
  Uint8List? snapshot(int playerId, PlatformFsSnapshotType type);

  bool loadThenActiveSubtitle(int playerId, String path);

  int addOnlyExternalSubtitle(int playerId, String path);

  int addOnlyExternalSubtitles(int playerId, List<String> paths);

  void setAudioChannel(int playerId, PlatformFsAudioChannel channel);

  PlatformFsAudioChannel getAudioChannel(int playerId);

  double getSubtitleExtraDelay(int playerId);

  void setSubtitleExtraDelay(int playerId, double delay);

  double getAudioExtraDelay(int playerId);

  void setAudioExtraDelay(int playerId, double delay);

  void stepToNextFrame(int playerId);

  void setRotateDegrees(int playerId, double x, double y, double z);

  PlatformFsRotateDegrees getRotateDegrees(int playerId);

  void setScalingMode(int playerId, PlatformFsScalingMode mode);

  PlatformFsScalingMode getScalingMode(int playerId);

  void setColorPreference(
    int playerId,
    double brightness,
    double saturation,
    double contrast,
  );

  void setSubtitlePreference(int playerId, PlatformFsSubtitleConfig config);

  void setSurfaceSize(int playerId, int width, int height);

  void setLogLevel(int playerId, PlatformFsLogLevel level);

  void setAudioPcmEnabled(int playerId, bool enabled);

  void setBackgroundImage(int playerId, Uint8List? imageBytes);

  void setBackgroundBlur(int playerId, int iterations, double sigma);

  void setBackgroundColor(int playerId, int color);

  void httpHookReconnect(int playerId);

  int startFastRecord(int playerId, String path);

  int stopFastRecord(int playerId);

  PlatformFsPlaybackMetrics getPlaybackMetrics(int playerId);
}

@EventChannelApi()
abstract class FsPlayerEventChannel {
  PlatformFsVideoEvent videoEvents();

  PlatformFsAudioPcmEvent audioPcmEvents();
}
