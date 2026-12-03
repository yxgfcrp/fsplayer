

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

enum FsLogLevel {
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

enum FsTrackType { unknown, video, audio, subtitle, timedText, metadata }

enum FsScalingMode { aspectFit, aspectFill, fill }

enum FsAudioChannel { stereo, right, left }

enum FsSnapshotType { origin, screen, effectOrigin, effectSubtitleOrigin }

enum FsOptionCategory { format, codec, sws, player }

class FsOption {
  FsOption({required this.category, required this.key, required this.value});

  String key;
  Object value;
  FsOptionCategory category;
}

enum FsVideoEventType {
  initialized,
  completed,
  bufferingUpdate,
  seekComplete,
  videoSizeChanged,
  timedText,
  error,
  videoRenderingStart,
  bufferingStart,
  bufferingEnd,
  playbackStateChanged,
  afterSeekFirstFrame,
  unknown,
}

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
  int? durationMs;
  int? width;
  int? height;
  int? sarNum;
  int? sarDen;
  int? percent;
  FsPlaybackState? playbackState;
  int? loadState;
  int? firstFrameCostMs;
  int? seekFirstFrameCostMs;
  String? text;
  int? what;
  int? extra;
}

class FsAudioPcmEvent {
  FsAudioPcmEvent({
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

class FsRotateDegrees {
  FsRotateDegrees({required this.x, required this.y, required this.z});

  double x;
  double y;
  double z;
}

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

@HostApi()
abstract class FsPlayerApi {
  int? create(FsCreateRequest request);

  void dispose(int playerId);

  void play(int playerId);

  void pause(int playerId);

  void stop(int playerId);

  void seekTo(int playerId, int positionMs);

  void setVolume(int playerId, double left, double right);

  void setLooping(int playerId, bool looping);

  void setPlaybackSpeed(int playerId, double speed);

  void setOption(int playerId, FsOption option);

  int getCurrentPosition(int playerId);

  int getDuration(int playerId);

  int getPlayableDuration(int playerId);

  List<FsTrackInfo> getTrackInfo(int playerId);

  void selectTrack(int playerId, int index);

  void deselectTrack(int playerId, int index);

  int getSelectedTrack(int playerId, int trackType);

  @async
  Uint8List? snapshot(int playerId, FsSnapshotType type);

  bool loadThenActiveSubtitle(int playerId, String path);

  int addOnlyExternalSubtitle(int playerId, String path);

  int addOnlyExternalSubtitles(int playerId, List<String> paths);

  void setAudioChannel(int playerId, FsAudioChannel channel);

  FsAudioChannel getAudioChannel(int playerId);

  double getSubtitleExtraDelay(int playerId);

  void setSubtitleExtraDelay(int playerId, double delay);

  double getAudioExtraDelay(int playerId);

  void setAudioExtraDelay(int playerId, double delay);

  void stepToNextFrame(int playerId);

  void setRotateDegrees(int playerId, double x, double y, double z);

  FsRotateDegrees getRotateDegrees(int playerId);

  void setScalingMode(int playerId, FsScalingMode mode);

  FsScalingMode getScalingMode(int playerId);

  void setColorPreference(
    int playerId,
    double brightness,
    double saturation,
    double contrast,
  );

  void setSubtitlePreference(int playerId, FsSubtitleConfig config);

  void setSurfaceSize(int playerId, int width, int height);

  void setLogLevel(int playerId, FsLogLevel level);

  void setAudioPcmEnabled(int playerId, bool enabled);
}

@EventChannelApi()
abstract class FsPlayerEventChannel {
  FsVideoEvent videoEvents();

  FsAudioPcmEvent audioPcmEvents();
}
