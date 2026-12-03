package com.play.fsplayer_android

import android.content.Context
import android.graphics.Bitmap
import android.util.Log
import androidx.core.net.toUri
import com.debugly.fsplayer.player.FSMeta
import com.debugly.fsplayer.player.FSPlayer
import com.debugly.fsplayer.player.FSPlayer.LOAD_STATE_PLAYABLE
import com.debugly.fsplayer.player.FSPlayer.LOAD_STATE_PLAYTHROUGH_OK
import com.debugly.fsplayer.player.FSPlayer.LOAD_STATE_STALLED
import com.debugly.fsplayer.player.FSSubtitlePreference
import com.debugly.fsplayer.player.IMediaPlayer
import com.debugly.fsplayer.player.misc.ITrackInfo
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

abstract class FsVideoPlayer(
    context: Context,
    val playerId: Long,
    protected val queuingSink: QueuingPigeonEventSink<FsVideoEvent>,
    protected val pcmQueuingSink: QueuingPigeonEventSink<FsAudioPcmEvent>,
    request: FsCreateRequest,
) {
    val player = FSPlayer()

    @Volatile
    private var isDisposed = false

    @Volatile
    private var isAudioPcmEnabled = false


    init {
        request.options.forEach { opt -> applyOption(opt) }

        when (request.sourceType) {
            FsSourceType.FILE -> {
                val path = if (request.uri.startsWith("file://")) {
                    request.uri.toUri().path ?: request.uri
                } else {
                    request.uri
                }
                player.setDataSource(path)
            }

            FsSourceType.CONTENT_URI -> player.setDataSource(context, request.uri.toUri())
            FsSourceType.NETWORK -> player.setDataSource(
                context,
                request.uri.toUri(),
                request.httpHeaders
            )
        }

        setupListeners(request.autoPlay)
    }

    fun startPrepare() {
        player.prepareAsync()
    }


    //Surface 缓冲区尺寸，PlatformView 模式默认空实现
    open fun setSurfaceSize(width: Int, height: Int) {}

    open fun dispose() {
        if (isDisposed) return
        isDisposed = true

        isAudioPcmEnabled = false
        player.setOnAudioSamplesListener(null)

        player.reset()
        player.setSurface(null)
        player.release()
        queuingSink.clearIf { it.playerId == playerId }
        pcmQueuingSink.clearIf { it.playerId == playerId }
    }

    // ========== 参数配置 ==========

    fun applyOption(opt: FsOption) {
        val cat = when (opt.category) {
            FsOptionCategory.FORMAT -> FSPlayer.OPT_CATEGORY_FORMAT
            FsOptionCategory.CODEC -> FSPlayer.OPT_CATEGORY_CODEC
            FsOptionCategory.SWS -> FSPlayer.OPT_CATEGORY_SWS
            FsOptionCategory.PLAYER -> FSPlayer.OPT_CATEGORY_PLAYER
        }
        when (val v = opt.value) {
            is Number -> player.setOption(cat, opt.key, v.toLong())
            is String -> player.setOption(cat, opt.key, v)
        }
    }

    // ========== 轨道信息 ==========

    fun getTrackInfo(): List<FsTrackInfo> {
        val bundle = player.mediaMeta ?: return emptyList()
        val mediaMeta = FSMeta.parse(bundle) ?: return emptyList()
        val streams = mediaMeta.mStreams ?: return emptyList()

        return streams.map { stream ->
            val trackType = when {
                stream.mType.equals(
                    FSMeta.IJKM_VAL_TYPE__VIDEO,
                    ignoreCase = true
                ) -> FsTrackType.VIDEO

                stream.mType.equals(
                    FSMeta.IJKM_VAL_TYPE__AUDIO,
                    ignoreCase = true
                ) -> FsTrackType.AUDIO

                stream.mType.equals(
                    FSMeta.IJKM_VAL_TYPE__TIMEDTEXT,
                    ignoreCase = true
                ) -> FsTrackType.TIMED_TEXT

                else -> FsTrackType.UNKNOWN
            }

            FsTrackInfo(
                index = stream.mIndex.toLong(),
                trackType = trackType,
                language = stream.mLanguage?.takeIf { it.isNotEmpty() } ?: "und",
                codec = stream.mCodecName,
                bitrate = stream.mBitrate.takeIf { it > 0L },
                width = stream.mWidth.toLong().takeIf { it > 0L },
                height = stream.mHeight.toLong().takeIf { it > 0L },
                frameRate = if (stream.mFpsNum > 0 && stream.mFpsDen > 0) {
                    stream.mFpsNum.toDouble() / stream.mFpsDen.toDouble()
                } else null,
                sampleRate = stream.mSampleRate.toLong().takeIf { it > 0L },
                channelCount = java.lang.Long.bitCount(stream.mChannelLayout).toLong()
                    .takeIf { it > 0L }
            )
        }
    }

    // ========== 专有功能（截图 / 缩放 / 字幕 / 声道） ==========

    fun takeSnapshot(type: FsSnapshotType): ByteArray? {
        if (isDisposed) return null
        return try {
            val nativeType = when (type) {
                FsSnapshotType.ORIGIN -> FSPlayer.FS_SNAPSHOT_TYPE_ORIGIN
                FsSnapshotType.SCREEN -> FSPlayer.FS_SNAPSHOT_TYPE_SCREEN
                FsSnapshotType.EFFECT_ORIGIN -> FSPlayer.FS_SNAPSHOT_TYPE_EFFECT_ORIGIN
                FsSnapshotType.EFFECT_SUBTITLE_ORIGIN -> FSPlayer.FS_SNAPSHOT_TYPE_EFFECT_SUBTITLE_ORIGIN
            }
            if (isDisposed) return null
            player.getSnapshot(nativeType)?.toByteArray()
        } catch (_: Exception) {
            null
        }
    }

    fun setAudioPcmEnabled(enabled: Boolean) {
        if (isDisposed) return
        isAudioPcmEnabled = enabled

        if (!enabled) {
            player.setOnAudioSamplesListener(null)
            pcmQueuingSink.clearIf { it.playerId == playerId }
            return
        }

        player.setOnAudioSamplesListener { samples, sampleRate, channels ->
            if (isDisposed || !isAudioPcmEnabled) return@setOnAudioSamplesListener

            if (samples == null) {
                // 缓冲区清空信号（如 Seek 或切音轨）
                pcmQueuingSink.success(
                    FsAudioPcmEvent(
                        playerId = playerId,
                        bytes = ByteArray(0),
                        sampleRate = sampleRate.toLong(),
                        channels = channels.toLong(),
                        isFlushed = true
                    )
                )
                return@setOnAudioSamplesListener
            }

            // 将 short[] 零拷贝逻辑转为小端序 ByteArray
            val byteBuffer = ByteBuffer.allocate(samples.size * 2)
                .order(ByteOrder.LITTLE_ENDIAN)
            byteBuffer.asShortBuffer().put(samples)

            // QueuingPigeonEventSink 内部已经帮你处理好了切回主线程（mainHandler.post），直接调用即可！
            pcmQueuingSink.success(
                FsAudioPcmEvent(
                    playerId = playerId,
                    bytes = byteBuffer.array(),
                    sampleRate = sampleRate.toLong(),
                    channels = channels.toLong(),
                    isFlushed = false
                )
            )
        }
    }

    fun setLogLevel(level: FsLogLevel) {
        val nativeLevel = when (level) {
            FsLogLevel.UNKNOWN -> FSPlayer.IJK_LOG_UNKNOWN
            FsLogLevel.DEFAULT_LEVEL -> FSPlayer.IJK_LOG_DEFAULT
            FsLogLevel.VERBOSE -> FSPlayer.IJK_LOG_VERBOSE
            FsLogLevel.DEBUG -> FSPlayer.IJK_LOG_DEBUG
            FsLogLevel.INFO -> FSPlayer.IJK_LOG_INFO
            FsLogLevel.WARN -> FSPlayer.IJK_LOG_WARN
            FsLogLevel.ERROR -> FSPlayer.IJK_LOG_ERROR
            FsLogLevel.FATAL -> FSPlayer.IJK_LOG_FATAL
            FsLogLevel.SILENT -> FSPlayer.IJK_LOG_SILENT
        }
        FSPlayer.native_setLogLevel(nativeLevel)
    }

    fun setScalingMode(mode: FsScalingMode) {
        player.scalingMode = when (mode) {
            FsScalingMode.ASPECT_FIT -> FSPlayer.FS_SCALING_MODE_ASPECT_FIT
            FsScalingMode.ASPECT_FILL -> FSPlayer.FS_SCALING_MODE_ASPECT_FILL
            FsScalingMode.FILL -> FSPlayer.FS_SCALING_MODE_FILL
        }
    }

    fun getScalingMode(): FsScalingMode {
        return when (player.scalingMode) {
            FSPlayer.FS_SCALING_MODE_ASPECT_FILL -> FsScalingMode.ASPECT_FILL
            FSPlayer.FS_SCALING_MODE_FILL -> FsScalingMode.FILL
            else -> FsScalingMode.ASPECT_FIT
        }
    }

    fun setSubtitlePreference(config: FsSubtitleConfig) {
        val pref = FSSubtitlePreference().apply {
            Scale = config.scale.toFloat()
            BottomMargin = config.bottomMargin.toFloat()
            ForceOverride = config.forceOverride.toInt()
            FontName = config.fontName
            PrimaryColour = config.primaryColour.toInt()
            SecondaryColour = config.secondaryColour.toInt()
            BackColour = config.backColour.toInt()
            OutlineColour = config.outlineColour.toInt()
            Outline = config.outline.toFloat()
            FontsDir = config.fontsDir
        }
        player.setSubtitlePreference(pref)
    }

    fun setAudioChannel(channel: FsAudioChannel) {
        player.audioChannel = when (channel) {
            FsAudioChannel.STEREO -> FSPlayer.AUDIO_CHANNEL_STEREO
            FsAudioChannel.RIGHT -> FSPlayer.AUDIO_CHANNEL_RIGHT
            FsAudioChannel.LEFT -> FSPlayer.AUDIO_CHANNEL_LEFT
        }
    }

    fun getAudioChannel(): FsAudioChannel {
        return when (player.audioChannel) {
            FSPlayer.AUDIO_CHANNEL_RIGHT -> FsAudioChannel.RIGHT
            FSPlayer.AUDIO_CHANNEL_LEFT -> FsAudioChannel.LEFT
            else -> FsAudioChannel.STEREO
        }
    }

    // ========== 事件监听器 ==========

    private fun setupListeners(autoPlay: Boolean) {
        player.setOnPreparedListener {
            queuingSink.success(
                FsVideoEvent(
                    playerId = playerId,
                    eventType = FsVideoEventType.INITIALIZED,
                    durationMs = it.duration,
                    width = it.videoWidth.toLong(),
                    height = it.videoHeight.toLong(),
                    sarNum = it.videoSarNum.toLong(),
                    sarDen = it.videoSarDen.toLong(),
                    loadState = (LOAD_STATE_PLAYABLE or LOAD_STATE_PLAYTHROUGH_OK).toLong()
                )
            )
            if (autoPlay) player.start()
        }

        player.setOnCompletionListener {
            queuingSink.success(
                FsVideoEvent(
                    playerId = playerId,
                    eventType = FsVideoEventType.COMPLETED
                )
            )
        }

        player.setOnErrorListener { _, what, extra ->
            queuingSink.success(
                FsVideoEvent(
                    playerId = playerId,
                    eventType = FsVideoEventType.ERROR,
                    what = what.toLong(),
                    extra = extra.toLong()
                )
            )
            true
        }

        player.setOnBufferingUpdateListener { _, percent ->
            queuingSink.success(
                FsVideoEvent(
                    playerId = playerId,
                    eventType = FsVideoEventType.BUFFERING_UPDATE,
                    percent = percent.toLong()
                )
            )
        }

        player.setOnInfoListener { _, what, extra ->
            when (what) {
                IMediaPlayer.MEDIA_INFO_BUFFERING_START -> queuingSink.success(
                    FsVideoEvent(
                        playerId = playerId,
                        eventType = FsVideoEventType.BUFFERING_START,
                        loadState = LOAD_STATE_STALLED.toLong()
                    )
                )

                IMediaPlayer.MEDIA_INFO_BUFFERING_END -> queuingSink.success(
                    FsVideoEvent(
                        playerId = playerId,
                        eventType = FsVideoEventType.BUFFERING_END,
                        loadState = (LOAD_STATE_PLAYABLE or LOAD_STATE_PLAYTHROUGH_OK).toLong()
                    )
                )

                IMediaPlayer.MEDIA_INFO_PLAYBACK_STATE_CHANGED -> queuingSink.success(
                    FsVideoEvent(
                        playerId = playerId,
                        eventType = FsVideoEventType.PLAYBACK_STATE_CHANGED,
                        playbackState = when (extra) {
                            0 -> FsPlaybackState.IDLE
                            1 -> FsPlaybackState.INITIALIZED
                            2 -> FsPlaybackState.PREPARING
                            3 -> FsPlaybackState.PREPARED
                            4 -> FsPlaybackState.STARTED
                            5 -> FsPlaybackState.PAUSED
                            6 -> FsPlaybackState.COMPLETED
                            7 -> FsPlaybackState.STOPPED
                            8 -> FsPlaybackState.ERROR
                            9 -> FsPlaybackState.STOPPED
                            else -> FsPlaybackState.UNKNOWN
                        }
                    )
                )

                IMediaPlayer.MEDIA_INFO_VIDEO_RENDERING_START -> queuingSink.success(
                    FsVideoEvent(
                        playerId = playerId,
                        eventType = FsVideoEventType.VIDEO_RENDERING_START,
                        firstFrameCostMs = 0L
                    )
                )

                IMediaPlayer.MEDIA_INFO_AFTER_SEEK_FIRST_FRAME -> queuingSink.success(
                    FsVideoEvent(
                        playerId = playerId,
                        eventType = FsVideoEventType.AFTER_SEEK_FIRST_FRAME,
                        seekFirstFrameCostMs = extra.toLong()
                    )
                )
            }
            true
        }
        player.setOnVideoSizeChangedListener { _, width, height, sarNum, sarDen ->
            if (width > 0 && height > 0) {
                queuingSink.success(
                    FsVideoEvent(
                        playerId = playerId,
                        width = width.toLong(),
                        height = height.toLong(),
                        sarNum = sarNum.toLong(),
                        sarDen = sarDen.toLong(),
                        eventType = FsVideoEventType.VIDEO_SIZE_CHANGED
                    )
                )
            }
        }
        player.setOnSeekCompleteListener {
            queuingSink.success(
                FsVideoEvent(
                    playerId = playerId,
                    eventType = FsVideoEventType.SEEK_COMPLETE
                )
            )
        }
        player.setOnTimedTextListener { _, text ->
            Log.d("xxx", "---->$text")
            queuingSink.success(
                FsVideoEvent(
                    playerId = playerId,
                    eventType = FsVideoEventType.TIMED_TEXT,
                    text = text?.text
                )
            )
        }
    }

    private fun Bitmap.toByteArray(quality: Int = 100, autoRecycle: Boolean = true): ByteArray {
        return try {
            ByteArrayOutputStream().use { stream ->
                compress(Bitmap.CompressFormat.PNG, quality, stream)
                stream.toByteArray()
            }
        } finally {
            if (autoRecycle && !isRecycled) {
                recycle()
            }
        }
    }
}