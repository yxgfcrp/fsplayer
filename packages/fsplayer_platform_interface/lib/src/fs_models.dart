import 'package:flutter/foundation.dart';

import 'dart:typed_data';

import 'fs_enums.dart';

@immutable
class FsDataSource {
  const FsDataSource({
    required this.uri,
    required this.sourceType,
    this.httpHeaders = const <String, String>{},
  });

  final String uri;
  final FsDataSourceType sourceType;
  final Map<String, String> httpHeaders;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FsDataSource &&
        other.uri == uri &&
        other.sourceType == sourceType &&
        mapEquals(other.httpHeaders, httpHeaders);
  }

  @override
  int get hashCode => Object.hash(
        uri,
        sourceType,
        Object.hashAllUnordered(
          httpHeaders.entries.map((e) => Object.hash(e.key, e.value)),
        ),
      );
}

@immutable
class FsRotateDegrees {
  const FsRotateDegrees({this.x = 0.0, this.y = 0.0, this.z = 0.0});

  /// 无旋转（默认状态）
  static const FsRotateDegrees zero = FsRotateDegrees();

  /// X 轴旋转角度（上下翻转透视）
  final double x;

  /// Y 轴旋转角度（左右镜像翻转透视）
  final double y;

  /// Z 轴旋转角度（平面顺时针旋转，如 90° / 180° / 270°）
  final double z;

  FsRotateDegrees copyWith({double? x, double? y, double? z}) {
    return FsRotateDegrees(x: x ?? this.x, y: y ?? this.y, z: z ?? this.z);
  }
}

@immutable
class FsOption {
  const FsOption(this.category, this.key, this.value);

  const FsOption.format(String key, Object value)
      : this(FsOptionCategory.format, key, value);

  const FsOption.codec(String key, Object value)
      : this(FsOptionCategory.codec, key, value);

  const FsOption.sws(String key, Object value)
      : this(FsOptionCategory.sws, key, value);

  const FsOption.player(String key, Object value)
      : this(FsOptionCategory.player, key, value);

  /// 参数所属分类
  final FsOptionCategory category;

  /// 参数键名
  final String key;

  /// 参数值（支持 [int] 或 [String]）
  final Object value;
}

@immutable
class FsCreationOptions {
  const FsCreationOptions({
    required this.dataSource,
    this.autoPlay = false,
    this.options = const [],
    this.viewType = FsVideoViewType.textureView,
  });

  /// 媒体数据源
  final FsDataSource dataSource;

  /// 准备完成后是否自动开始播放
  final bool autoPlay;

  /// 初始化前注入的底层配置项列表
  final List<FsOption> options;

  /// 画面渲染视图类型（默认使用 [FsVideoViewType.textureView]）
  final FsVideoViewType viewType;
}

@immutable
class FsTrackInfo {
  const FsTrackInfo({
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

  /// 轨道在媒体流中的索引号（用于切换或关闭轨道）
  final int index;

  /// 轨道类型
  final FsTrackType trackType;

  /// 语言代码（如 `eng`、`chi`、`jpn`）
  final String? language;

  /// 编解码器名称（如 `h264`、`hevc`、`aac`、`ass`）
  final String? codec;

  /// 码率（单位：bps）
  final int? bitrate;

  /// 视频轨宽度（单位：像素）
  final int? width;

  /// 视频轨高度（单位：像素）
  final int? height;

  /// 视频轨帧率（单位：fps）
  final double? frameRate;

  /// 音频轨采样率（单位：Hz，如 `44100`、`48000`）
  final int? sampleRate;

  /// 音频轨声道数（如 `2` 表示双声道，`6` 表示 5.1 声道）
  final int? channelCount;
}

@immutable
class FsSubtitleConfig {
  const FsSubtitleConfig({
    this.scale = 1.0,
    this.bottomMargin = 0.05,
    this.forceOverride = 0,
    this.fontName = '',
    this.primaryColour = 0xFFFFFFFF,
    this.secondaryColour = 0xFFFFFFFF,
    this.backColour = 0x00000000,
    this.outlineColour = 0xFF000000,
    this.outline = 1.0,
    this.fontsDir = '',
  });

  /// 字幕整体缩放比例（默认 `1.0`）
  final double scale;

  /// 字幕距离底部的边距比例（默认 `0.05`）
  final double bottomMargin;

  /// 是否强制覆盖 ASS 字幕自带样式（`0` 不覆盖，`1` 强制覆盖）
  final int forceOverride;

  /// 指定渲染字体名称
  final String fontName;

  /// 主字体颜色（ARGB 格式，默认纯白 `0xFFFFFFFF`）
  final int primaryColour;

  /// 次字体颜色（ARGB 格式，用于卡拉 OK 效果）
  final int secondaryColour;

  /// 字幕背景阴影颜色（ARGB 格式）
  final int backColour;

  /// 字幕描边颜色（ARGB 格式，默认纯黑 `0xFF000000`）
  final int outlineColour;

  /// 字幕描边宽度（默认 `1.0`）
  final double outline;

  /// 自定义字体文件目录路径
  final String fontsDir;
}

@immutable
class FsVideoEvent {
  const FsVideoEvent({
    required this.playerId,
    required this.eventType,
    this.durationMs,
    this.width,
    this.height,
    this.sarNum,
    this.sarDen,
    this.playbackState,
    this.loadState,
    this.firstFrameCostMs,
    this.seekFirstFrameCostMs,
    this.text,
    this.what,
    this.extra,
  });

  /// 触发事件的播放器 ID
  final int playerId;

  /// 事件类型
  final FsVideoEventType eventType;

  /// 视频总时长（毫秒）
  final int? durationMs;

  /// 视频画面宽度（像素）
  final int? width;

  /// 视频画面高度（像素）
  final int? height;

  /// 像素宽高比分子（Sample Aspect Ratio Num）
  final int? sarNum;

  /// 像素宽高比分母（Sample Aspect Ratio Den）
  final int? sarDen;

  /// 底层播放器最新状态
  final FsPlaybackState? playbackState;

  /// 网络加载状态位掩码
  final int? loadState;

  /// 首帧渲染耗时（毫秒）
  final int? firstFrameCostMs;

  /// Seek 跳转后首帧渲染耗时（毫秒）
  final int? seekFirstFrameCostMs;

  /// 内嵌文本字幕内容
  final String? text;

  /// 错误主码（[FsVideoEventType.error] 时有效）
  final int? what;

  /// 错误附加码（[FsVideoEventType.error] 时有效）
  final int? extra;
}


@immutable
class FsPlaybackMetrics {
  const FsPlaybackMetrics({
    this.tcpSpeedBytesPerSec = 0,
    this.videoCachedDurationMs = 0,
    this.audioCachedDurationMs = 0,
    this.isHdrContent = false,
  });

  /// 当前实时网络下载速度（字节/秒）
  final int tcpSpeedBytesPerSec;

  /// 视频缓冲区已缓存时长（毫秒）
  final int videoCachedDurationMs;

  /// 音频缓冲区已缓存时长（毫秒）
  final int audioCachedDurationMs;

  /// 当前视频流是否为 HDR（BT.2020）内容
  final bool isHdrContent;

  /// 格式化为人类可读的实时网速字符串（如 "520 KB/s" 或 "1.5 MB/s"）
  String get formattedTcpSpeed {
    if (tcpSpeedBytesPerSec <= 0) return '0 KB/s';
    if (tcpSpeedBytesPerSec < 1024 * 1024) {
      return '${(tcpSpeedBytesPerSec / 1024).toStringAsFixed(0)} KB/s';
    }
    return '${(tcpSpeedBytesPerSec / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  }

  @override
  String toString() =>
      'FsPlaybackMetrics(speed: $formattedTcpSpeed, vCache: ${videoCachedDurationMs}ms, '
          'aCache: ${audioCachedDurationMs}ms, hdr: $isHdrContent)';
}

@immutable
class FsAudioPcmEvent {
  const FsAudioPcmEvent({
    required this.playerId,
    required this.samples,
    required this.sampleRate,
    required this.channels,
    this.isFlushed = false,
  });

  /// 触发该 PCM 数据块的播放器 ID。
  ///
  /// 用于在多播放器实例场景下区分数据来源。
  final int playerId;

  /// PCM 采样数据，按声道交错排列（interleaved）。
  ///
  /// - 原生侧回调为 **PCM S16（16 位有符号整数）**，取值 `-32768 ~ 32767`；
  /// - 使用 [Int16List] 零拷贝映射原生字节流，避免 `List<int>` 装箱带来的 GC 卡顿；
  /// - 长度 = 采样点数 × [channels]，例如 1024 个采样点、双声道时为 2048；
  /// - 当 [isFlushed] 为 `true` 时，此数组为空（长度为 0）。
  final Int16List samples;

  /// 采样率，单位 Hz（每秒采样点数），例如 `44100`、`48000`。
  final int sampleRate;

  /// 声道数。
  ///
  /// - `1`：单声道；
  /// - `2`：立体声（左右交错，`samples[0]` 为左、`samples[1]` 为右，依此类推）。
  final int channels;

  /// 是否为音频缓冲区清空信号（对应原生侧 `samples == null`）。
  ///
  /// 通常在 Seek 跳转或切换音轨时触发，收到后外部波形图应清空历史缓存。
  final bool isFlushed;
}
