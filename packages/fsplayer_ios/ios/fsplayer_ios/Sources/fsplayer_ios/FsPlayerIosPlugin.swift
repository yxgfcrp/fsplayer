import FSPlayer
import Flutter
import UIKit

public final class FsPlayerIosPlugin: NSObject, FlutterPlugin, FsPlayerApi {
    private let registrar: FlutterPluginRegistrar
    private var players: [Int64: FsVideoPlayer] = [:]
    private let queuingSink = QueuingPigeonEventSink<PlatformFsVideoEvent>()
    private let pcmQueuingSink = QueuingPigeonEventSink<
        PlatformFsAudioPcmEvent
    >()
    private var nextPlatformViewId: Int64 = -2

    init(registrar: FlutterPluginRegistrar) {
        self.registrar = registrar
        super.init()
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = FsPlayerIosPlugin(registrar: registrar)
        FsPlayerApiSetup.setUp(
            binaryMessenger: registrar.messenger(),
            api: instance
        )

        registrar.register(
            FsPlayerViewFactory(playerProvider: { [weak instance] id in
                instance?.getVideoPlayer(id)
            }),
            withId: "com.play.fsplayer/video_view"
        )

        VideoEventsStreamHandler.register(
            with: registrar.messenger(),
            streamHandler: VideoEventsHandler(sink: instance.queuingSink)
        )

        AudioPcmEventsStreamHandler.register(
            with: registrar.messenger(),
            streamHandler: AudioPcmEventsHandler(plugin: instance)
        )
    }

    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        for (_, vp) in players {
            vp.dispose()
        }
        players.removeAll()
        queuingSink.setDelegate(nil)
        pcmQueuingSink.setDelegate(nil)
    }

    func getVideoPlayer(_ playerId: Int64) -> FsVideoPlayer? {
        return players[playerId]
    }

    // ========== 生命周期 ==========

    func create(request: PlatformFsCreateRequest) throws -> Int64? {
        let vp: FsVideoPlayer
        switch request.viewType {
        case .platformView:
            let id = nextPlatformViewId
            nextPlatformViewId -= 1
            vp = FsVideoPlatformViewPlayer(
                playerId: id,
                queuingSink: queuingSink,
                pcmQueuingSink: pcmQueuingSink,
                request: request
            )
        case .textureView:
            vp = FsVideoTexturePlayer(
                registrar: registrar,
                queuingSink: queuingSink,
                pcmQueuingSink: pcmQueuingSink,
                request: request
            )
        }
        players[vp.playerId] = vp
        return vp.playerId
    }

    func dispose(playerId: Int64) throws {
        players.removeValue(forKey: playerId)?.dispose()
    }

    // ========== 播放控制 ==========

    func play(playerId: Int64) throws { players[playerId]?.player.play() }
    func pause(playerId: Int64) throws { players[playerId]?.player.pause() }
    func stop(playerId: Int64) throws { players[playerId]?.player.stop() }

    func seekTo(playerId: Int64, positionMs: Int64) throws {
        players[playerId]?.player.currentPlaybackTime =
            TimeInterval(positionMs) / 1000.0
    }

    func setVolume(playerId: Int64, left: Double, right: Double) throws {
        players[playerId]?.player.playbackVolume = Float((left + right) / 2.0)
    }

    func setLooping(playerId: Int64, looping: Bool) throws {
        players[playerId]?.player.playbackLoop = looping ? 0 : 1
    }

    func setPlaybackSpeed(playerId: Int64, speed: Double) throws {
        players[playerId]?.player.playbackRate = Float(speed)
    }

    func setOption(playerId: Int64, option: PlatformFsOption) throws {
        players[playerId]?.applyOption(option)
    }

    // ========== 视频时间 ==========

    func getCurrentPosition(playerId: Int64) throws -> Int64 {
        guard let sec = players[playerId]?.player.currentPlaybackTime,
            sec.isFinite, sec > 0
        else { return 0 }
        return Int64(sec * 1000.0)
    }

    func getDuration(playerId: Int64) throws -> Int64 {
        guard let sec = players[playerId]?.player.duration,
            sec.isFinite, sec > 0
        else { return 0 }
        return Int64(sec * 1000.0)
    }

    func getPlayableDuration(playerId: Int64) throws -> Int64 {
        guard let sec = players[playerId]?.player.playableDuration,
            sec.isFinite, sec > 0
        else { return 0 }
        return Int64(sec * 1000.0)
    }

    // ========== 轨道信息 ==========

    func getTrackInfo(playerId: Int64) throws -> [PlatformFsTrackInfo] {
        return players[playerId]?.getTrackInfo() ?? []
    }

    func selectTrack(playerId: Int64, index: Int64) throws {
        players[playerId]?.player.exchangeSelectedStream(Int32(index))
    }

    func deselectTrack(playerId: Int64, index: Int64) throws {
        players[playerId]?.deselectTrack(index: Int32(index))
    }

    func getSelectedTrack(playerId: Int64, trackType: PlatformFsTrackType)
        throws -> Int64
    {
        return players[playerId]?.getSelectedTrack(trackType: trackType) ?? -1
    }

    // ========== fsplayer 专有 ==========

    @MainActor
    func snapshot(playerId: Int64, type: PlatformFsSnapshotType) async throws
        -> FlutterStandardTypedData?
    {
        return players[playerId]?.takeSnapshot(type: type)
    }

    func stepToNextFrame(playerId: Int64) throws {
        players[playerId]?.player.stepToNextFrame()
    }

    func setLogLevel(playerId: Int64, level: PlatformFsLogLevel) throws {
        let nativeLevel: FSLogLevel
        switch level {
        case .unknown: nativeLevel = FS_LOG_UNKNOWN
        case .defaultLevel: nativeLevel = FS_LOG_DEFAULT
        case .verbose: nativeLevel = FS_LOG_VERBOSE
        case .debug: nativeLevel = FS_LOG_DEBUG
        case .info: nativeLevel = FS_LOG_INFO
        case .warn: nativeLevel = FS_LOG_WARN
        case .error: nativeLevel = FS_LOG_ERROR
        case .fatal: nativeLevel = FS_LOG_FATAL
        case .silent: nativeLevel = FS_LOG_SILENT
        }
        FSPlayer.setLogLevel(nativeLevel)
    }

    func setAudioPcmEnabled(playerId: Int64, enabled: Bool) throws {
        players[playerId]?.setAudioPcmEnabled(enabled)
    }

    func setRotateDegrees(playerId: Int64, x: Double, y: Double, z: Double)
        throws
    {
        guard let view = players[playerId]?.renderView else { return }
        view.xRotateDegrees = Float(x)
        view.yRotateDegrees = Float(y)
        view.zRotateDegrees = Float(z)
    }

    func getRotateDegrees(playerId: Int64) throws -> PlatformFsRotateDegrees {
        let view = players[playerId]?.renderView
        return PlatformFsRotateDegrees(
            x: Double(view?.xRotateDegrees ?? 0),
            y: Double(view?.yRotateDegrees ?? 0),
            z: Double(view?.zRotateDegrees ?? 0)
        )
    }

    func setScalingMode(playerId: Int64, mode: PlatformFsScalingMode) throws {
        players[playerId]?.setScalingMode(mode)
    }

    func getScalingMode(playerId: Int64) throws -> PlatformFsScalingMode {
        return players[playerId]?.getScalingMode() ?? .aspectFit
    }

    func setColorPreference(
        playerId: Int64,
        brightness: Double,
        saturation: Double,
        contrast: Double
    ) throws {
        players[playerId]?.renderView?.colorPreference =
            FSColorConvertPreference(
                brightness: Float(brightness),
                saturation: Float(saturation),
                contrast: Float(contrast)
            )
    }

    func setSubtitleExtraDelay(playerId: Int64, delay: Double) throws {
        players[playerId]?.player.currentSubtitleExtraDelay = Float(delay)
    }

    func getSubtitleExtraDelay(playerId: Int64) throws -> Double {
        return Double(players[playerId]?.player.currentSubtitleExtraDelay ?? 0)
    }

    func setAudioExtraDelay(playerId: Int64, delay: Double) throws {
        players[playerId]?.player.currentAudioExtraDelay = Float(delay)
    }

    func getAudioExtraDelay(playerId: Int64) throws -> Double {
        return Double(players[playerId]?.player.currentAudioExtraDelay ?? 0)
    }

    func setSubtitlePreference(
        playerId: Int64,
        config: PlatformFsSubtitleConfig
    ) throws {
        players[playerId]?.setSubtitlePreference(config)
    }

    func setSurfaceSize(playerId: Int64, width: Int64, height: Int64) throws {
        players[playerId]?.setSurfaceSize(
            width: Int(width),
            height: Int(height)
        )
    }

    func loadThenActiveSubtitle(playerId: Int64, path: String) throws -> Bool {
        guard let url = toUrl(path) else { return false }
        return players[playerId]?.player.loadThenActiveSubtitle(url) ?? false
    }

    func addOnlyExternalSubtitle(playerId: Int64, path: String) throws -> Int64
    {
        guard let url = toUrl(path) else { return -1 }
        return (players[playerId]?.player.loadSubtitleOnly(url) ?? false)
            ? 0 : -1
    }

    func addOnlyExternalSubtitles(playerId: Int64, paths: [String]) throws
        -> Int64
    {
        let urls = paths.compactMap { toUrl($0) }
        return (players[playerId]?.player.loadSubtitlesOnly(urls) ?? false)
            ? Int64(urls.count) : 0
    }

    func setAudioChannel(playerId: Int64, channel: PlatformFsAudioChannel)
        throws
    {
        players[playerId]?.setAudioChannel(channel)
    }

    func getAudioChannel(playerId: Int64) throws -> PlatformFsAudioChannel {
        return players[playerId]?.getAudioChannel() ?? .stereo
    }

    private func toUrl(_ path: String) -> URL? {
        if path.hasPrefix("file://") {
            if let url = URL(string: path) { return url }
            let rawPath = String(path.dropFirst("file://".count))
            return URL(fileURLWithPath: rawPath)
        }
        if path.hasPrefix("http://") || path.hasPrefix("https://") {
            if let url = URL(string: path) { return url }
            if let encoded = path.addingPercentEncoding(
                withAllowedCharacters: .urlFragmentAllowed
            ) {
                return URL(string: encoded)
            }
            return nil
        }
        return URL(fileURLWithPath: path)
    }

    // ========== Stream Handlers ==========

    private final class VideoEventsHandler: VideoEventsStreamHandler {
        private let sink: QueuingPigeonEventSink<PlatformFsVideoEvent>
        init(sink: QueuingPigeonEventSink<PlatformFsVideoEvent>) {
            self.sink = sink
        }

        override func onListen(
            withArguments arguments: Any?,
            sink events: PigeonEventSink<PlatformFsVideoEvent>
        ) {
            sink.setDelegate(events)
        }
        override func onCancel(withArguments arguments: Any?) {
            sink.setDelegate(nil)
        }
    }

    private final class AudioPcmEventsHandler: AudioPcmEventsStreamHandler {
        private weak var plugin: FsPlayerIosPlugin?

        init(plugin: FsPlayerIosPlugin) { self.plugin = plugin }

        override func onListen(
            withArguments arguments: Any?,
            sink events: PigeonEventSink<PlatformFsAudioPcmEvent>
        ) {
            plugin?.pcmQueuingSink.setDelegate(events)
        }

        override func onCancel(withArguments arguments: Any?) {
            plugin?.pcmQueuingSink.setDelegate(nil)
            plugin?.players.values.forEach { $0.setAudioPcmEnabled(false) }
            plugin?.pcmQueuingSink.clearIf { _ in true }
        }
    }
}
