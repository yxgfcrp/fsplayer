import 'package:flutter/foundation.dart';
import 'fs_enums.dart';


@immutable
class FsDataSource {

  const FsDataSource({
    required this.uri,
    required this.sourceType,
    this.httpHeaders = const <String, String>{},
  });

  /// 媒体地址或本地路径
  final String uri;

  /// 数据源类型
  final FsDataSourceType sourceType;

  /// 网络请求自定义 HTTP 头（仅在 [sourceType] 为 [FsDataSourceType.network] 时生效）
  final Map<String, String> httpHeaders;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is FsDataSource &&
              uri == other.uri &&
              sourceType == other.sourceType &&
              mapEquals(httpHeaders, other.httpHeaders);

  @override
  int get hashCode =>
      Object.hash(uri, sourceType, Object.hashAllUnordered(httpHeaders.entries));
}

@immutable
class FsOption {

  const FsOption(this.category, this.key, this.value);

  /// 创建解封装格式（Format）分类配置项
  const FsOption.format(String key, Object value)
      : this(FsOptionCategory.format, key, value);

  /// 创建解码器（Codec）分类配置项
  const FsOption.codec(String key, Object value)
      : this(FsOptionCategory.codec, key, value);

  /// 创建图像转换（Sws）分类配置项
  const FsOption.sws(String key, Object value)
      : this(FsOptionCategory.sws, key, value);

  /// 创建播放器核心（Player）分类配置项
  const FsOption.player(String key, Object value)
      : this(FsOptionCategory.player, key, value);

  /// 参数所属分类
  final FsOptionCategory category;

  /// 参数键名
  final String key;

  /// 参数值（支持 [int] 或 [String]）
  final Object value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is FsOption &&
              category == other.category &&
              key == other.key &&
              value == other.value;

  @override
  int get hashCode => Object.hash(category, key, value);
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is FsCreationOptions &&
              dataSource == other.dataSource &&
              autoPlay == other.autoPlay &&
              listEquals(options, other.options) &&
              viewType == other.viewType;

  @override
  int get hashCode =>
      Object.hash(dataSource, autoPlay, Object.hashAll(options), viewType);
}


@immutable
class FsVideoViewOptions {

  const FsVideoViewOptions({
    required this.playerId,
    this.viewType = FsVideoViewType.textureView,
  });

  /// 原生播放器唯一标识 ID
  final int playerId;

  /// 画面渲染视图类型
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
    this.percent,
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

  /// 缓冲进度百分比（`0` ~ `100`）
  final int? percent;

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
