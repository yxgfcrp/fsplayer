package com.play.fsplayer_android

import android.content.Context
import com.play.fsplayer_android.croe.FsVideoPlayer
import com.play.fsplayer_android.croe.QueuingPigeonEventSink


import com.play.fsplayer_android.platformview.FsPlayerViewFactory
import com.play.fsplayer_android.platformview.FsVideoPlatformViewPlayer
import com.play.fsplayer_android.texture.FsVideoTexturePlayer

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.view.TextureRegistry
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.util.concurrent.ConcurrentHashMap

class FsPlayerAndroidPlugin : FlutterPlugin, FsPlayerApi {

    private lateinit var context: Context
    private lateinit var textureRegistry: TextureRegistry

    private val players = ConcurrentHashMap<Long, FsVideoPlayer>()
    private val queuingSink = QueuingPigeonEventSink<PlatformFsVideoEvent>()
    private val pcmQueuingSink = QueuingPigeonEventSink<PlatformFsAudioPcmEvent>()

    private var nextPlatformViewId = 100_000L

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        textureRegistry = binding.textureRegistry
        FsPlayerApi.setUp(binding.binaryMessenger, this)

        binding.platformViewRegistry.registerViewFactory(
            "com.play.fsplayer/video_view",
            FsPlayerViewFactory(this)
        )

        VideoEventsStreamHandler.register(
            binding.binaryMessenger,
            object : VideoEventsStreamHandler() {
                override fun onListen(p0: Any?, sink: PigeonEventSink<PlatformFsVideoEvent>) {
                    queuingSink.setDelegate(sink)
                }

                override fun onCancel(p0: Any?) {
                    queuingSink.setDelegate(null)
                }
            }
        )

        AudioPcmEventsStreamHandler.register(
            binding.binaryMessenger,
            object : AudioPcmEventsStreamHandler() {
                override fun onListen(p0: Any?, sink: PigeonEventSink<PlatformFsAudioPcmEvent>) {
                    pcmQueuingSink.setDelegate(sink)
                }

                override fun onCancel(p0: Any?) {
                    pcmQueuingSink.setDelegate(null)
                    players.values.forEach { it.setAudioPcmEnabled(false) }
                    pcmQueuingSink.clearIf { true }
                }
            }
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        FsPlayerApi.setUp(binding.binaryMessenger, null)
        players.values.forEach { it.dispose() }
        players.clear()
    }

    internal fun getVideoPlayer(playerId: Long): FsVideoPlayer? = players[playerId]

    override fun create(request: PlatformFsCreateRequest): Long? {
        return try {
            val vp = when (request.viewType) {
                PlatformFsVideoViewType.PLATFORM_VIEW -> {
                    val id = nextPlatformViewId++
                    FsVideoPlatformViewPlayer(context, id, queuingSink, pcmQueuingSink, request)
                }

                PlatformFsVideoViewType.TEXTURE_VIEW -> {

                    val producer = textureRegistry.createSurfaceProducer()
                    FsVideoTexturePlayer(context, producer, queuingSink, pcmQueuingSink, request)
                }
            }
            players[vp.playerId] = vp
            vp.playerId
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }

    override fun dispose(playerId: Long) {
        players.remove(playerId)?.dispose()
    }

    // ========== 播放控制 ==========

    override fun play(playerId: Long) {
        players[playerId]?.player?.start()
    }

    override fun pause(playerId: Long) {
        players[playerId]?.player?.pause()
    }

    override fun stop(playerId: Long) {
        players[playerId]?.player?.stop()
    }

    override fun seekTo(playerId: Long, positionMs: Long) {
        players[playerId]?.player?.seekTo(positionMs)
    }

    override fun setVolume(playerId: Long, left: Double, right: Double) {
        players[playerId]?.player?.setVolume(left.toFloat(), right.toFloat())
    }

    override fun setLooping(playerId: Long, looping: Boolean) {
        players[playerId]?.player?.setLooping(looping)
    }

    override fun setPlaybackSpeed(playerId: Long, speed: Double) {
        players[playerId]?.player?.speed = speed.toFloat()
    }

    override fun setOption(playerId: Long, option: PlatformFsOption) {
        players[playerId]?.applyOption(option)
    }

    // ========== 视频时间 ==========

    override fun getCurrentPosition(playerId: Long): Long =
        players[playerId]?.player?.currentPosition ?: 0L

    override fun getDuration(playerId: Long): Long =
        players[playerId]?.player?.duration ?: 0L

    override fun getPlayableDuration(playerId: Long): Long =
        players[playerId]?.player?.playableDuration ?: 0L

    // ========== 轨道信息 ==========

    override fun getTrackInfo(playerId: Long): List<PlatformFsTrackInfo> =
        players[playerId]?.getTrackInfo() ?: emptyList()

    override fun selectTrack(playerId: Long, index: Long) {
        players[playerId]?.player?.selectTrack(index.toInt())
    }

    override fun deselectTrack(playerId: Long, index: Long) {
        players[playerId]?.player?.deselectTrack(index.toInt())
    }

    override fun getSelectedTrack(playerId: Long, trackType: PlatformFsTrackType): Long =
        players[playerId]?.player?.getSelectedTrack(trackType.raw)?.toLong() ?: -1L

    // ========== fsplayer 专有 ==========

    override suspend fun snapshot(
        playerId: Long,
        type: PlatformFsSnapshotType
    ): ByteArray? = withContext(Dispatchers.IO) {
        players[playerId]?.takeSnapshot(type)
    }

    override fun stepToNextFrame(playerId: Long) {
        players[playerId]?.player?.stepToNextFrame()
    }

    override fun setLogLevel(playerId: Long, level: PlatformFsLogLevel) {
        players[playerId]?.setLogLevel(level)
    }

    override fun setAudioPcmEnabled(playerId: Long, enabled: Boolean) {
        players[playerId]?.setAudioPcmEnabled(enabled)
    }

    override fun setRotateDegrees(playerId: Long, x: Double, y: Double, z: Double) {
        players[playerId]?.player?.setRotateDegrees(x.toFloat(), y.toFloat(), z.toFloat())
    }

    override fun getRotateDegrees(playerId: Long): PlatformFsRotateDegrees {
        val p = players[playerId]?.player
        return PlatformFsRotateDegrees(
            x = p?.xRotateDegrees?.toDouble() ?: 0.0,
            y = p?.yRotateDegrees?.toDouble() ?: 0.0,
            z = p?.zRotateDegrees?.toDouble() ?: 0.0
        )
    }

    override fun setScalingMode(playerId: Long, mode: PlatformFsScalingMode) {
        players[playerId]?.setScalingMode(mode)
    }

    override fun getScalingMode(playerId: Long): PlatformFsScalingMode =
        players[playerId]?.getScalingMode() ?: PlatformFsScalingMode.ASPECT_FIT

    override fun setColorPreference(
        playerId: Long,
        brightness: Double,
        saturation: Double,
        contrast: Double
    ) {
        players[playerId]?.player?.setColorPreference(
            brightness.toFloat(),
            saturation.toFloat(),
            contrast.toFloat()
        )
    }

    override fun setSubtitleExtraDelay(playerId: Long, delay: Double) {
        players[playerId]?.player?.subtitleExtraDelay = delay.toFloat()
    }

    override fun getSubtitleExtraDelay(playerId: Long): Double =
        players[playerId]?.player?.subtitleExtraDelay?.toDouble() ?: 0.0

    override fun setAudioExtraDelay(playerId: Long, delay: Double) {
        players[playerId]?.player?.audioExtraDelay = delay.toFloat()
    }

    override fun getAudioExtraDelay(playerId: Long): Double =
        players[playerId]?.player?.audioExtraDelay?.toDouble() ?: 0.0

    override fun setSubtitlePreference(playerId: Long, config: PlatformFsSubtitleConfig) {
        players[playerId]?.setSubtitlePreference(config)
    }

    override fun setSurfaceSize(playerId: Long, width: Long, height: Long) {
        players[playerId]?.setSurfaceSize(width.toInt(), height.toInt())
    }

    override fun loadThenActiveSubtitle(playerId: Long, path: String): Boolean =
        players[playerId]?.player?.loadThenActiveSubtitle(path) ?: false

    override fun addOnlyExternalSubtitle(playerId: Long, path: String): Long =
        players[playerId]?.player?.addOnlyExternalSubtitle(path)?.toLong() ?: -1L

    override fun addOnlyExternalSubtitles(playerId: Long, paths: List<String>): Long =
        players[playerId]?.player?.addOnlyExternalSubtitles(paths.toTypedArray())?.toLong() ?: -1L

    override fun setAudioChannel(playerId: Long, channel: PlatformFsAudioChannel) {
        players[playerId]?.setAudioChannel(channel)
    }

    override fun getAudioChannel(playerId: Long): PlatformFsAudioChannel =
        players[playerId]?.getAudioChannel() ?: PlatformFsAudioChannel.STEREO
}