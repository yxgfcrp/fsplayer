package com.play.fsplayer_android.texture


import android.content.Context
import com.play.fsplayer_android.core.FsVideoPlayer
import com.play.fsplayer_android.PlatformFsAudioPcmEvent
import com.play.fsplayer_android.PlatformFsCreateRequest
import com.play.fsplayer_android.PlatformFsVideoEvent
import com.play.fsplayer_android.core.QueuingPigeonEventSink
import io.flutter.view.TextureRegistry

class FsVideoTexturePlayer(
    context: Context,
    private val producer: TextureRegistry.SurfaceProducer,
    queuingSink: QueuingPigeonEventSink<PlatformFsVideoEvent>,
    pcmQueuingSink: QueuingPigeonEventSink<PlatformFsAudioPcmEvent>,
    request: PlatformFsCreateRequest,
) : FsVideoPlayer(context, producer.id(), queuingSink, pcmQueuingSink, request) {

    private var lastSize: Pair<Int, Int>? = null

    init {
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceCleanup() {
                player.setSurface(null)
            }

            override fun onSurfaceAvailable() {
                lastSize?.let { (w, h) ->
                    producer.setSize(w, h)
                }
                runCatching { player.setSurface(producer.surface) }
            }
        })


        startPrepare()
    }

    override fun setSurfaceSize(width: Int, height: Int) {
        val w = width.coerceAtLeast(1)
        val h = height.coerceAtLeast(1)
        if (lastSize == (w to h)) return
        lastSize = w to h
        producer.setSize(w, h)
        runCatching { player.setSurface(producer.surface) }
    }

    override fun dispose() {
        super.dispose()
        producer.release()
    }
}
