# fsplayer_platform_interface

Flutter版本[`fsplayer`](https://github.com/yxgfcrp/fsplayer) 插件的公共平台接口层（支持 Android iOS macos）提供统一的抽象接口、数据模型与事件协议定义，确保双端播放行为保持一致。



## 核心功能

* **统一平台接口 (`FsPlayerPlatform`)**：定义播放控制、进度跳转、音视频及字幕轨道管理、外挂字幕挂载、声道切换及画面缩放等标准方法。
* **完整数据模型**：提供数据源 (`FsDataSource`)、底层播放器参数 (`FsOption`)、轨道信息 (`FsTrackInfo`)、字幕样式 (`FsSubtitleConfig`) 及异步状态事件 (`FsVideoEvent`)。
* **实时 PCM 音频采样流**：通过 `audioPcmEventsFor` 与 `FsAudioPcmEvent` 定义底层原始 PCM 音频帧数据流及缓冲区清空（Flush）信号协议，支持音频可视化与二次处理。
* **双模式渲染协议**：通过 `FsVideoViewType` 支持外接纹理 (`textureView`) 与原生平台视图 (`platformView`) 渲染模式。

## 开始使用

普通业务开发者无需直接引入本包，请在项目中直接依赖主包 [`fsplayer`](https://github.com/yxgfcrp/fsplayer)。


## 更多信息

如在使用或开发过程中遇到问题，欢迎前往 [GitHub 仓库](https://github.com/yxgfcrp/fsplayer/issues) 提交 Issue 或 Pull Request。
