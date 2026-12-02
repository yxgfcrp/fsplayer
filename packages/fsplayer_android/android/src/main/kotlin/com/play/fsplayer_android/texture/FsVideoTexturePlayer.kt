package com.play.fsplayer_android.texture

import android.content.Context
import com.play.fsplayer_android.FsCreateRequest
import com.play.fsplayer_android.FsVideoEvent
import com.play.fsplayer_android.FsVideoPlayer
import com.play.fsplayer_android.QueuingPigeonEventSink
import io.flutter.view.TextureRegistry

class FsVideoTexturePlayer(
    context: Context,
    private val producer: TextureRegistry.SurfaceProducer,
    queuingSink: QueuingPigeonEventSink<FsVideoEvent>,
    request: FsCreateRequest,
) : FsVideoPlayer(context, producer.id(), queuingSink, request) {

    private var lastSize: Pair<Int, Int>? = null

    init {
        producer.setSize(1, 1)
        player.setSurface(producer.surface)

        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceCleanup() {
                player.setSurface(null)
            }

            override fun onSurfaceAvailable() {
                player.setSurface(producer.surface)
            }
        })

        startPrepare()
    }

    override fun onPlayerPrepared(autoPlay: Boolean) {
        if (lastSize == null) {
            val w = player.videoWidth.coerceAtLeast(1)
            val h = player.videoHeight.coerceAtLeast(1)
            setSurfaceSize(w, h)
        }
        super.onPlayerPrepared(autoPlay)
    }

    override fun setSurfaceSize(width: Int, height: Int) {
        val w = width.coerceAtLeast(1)
        val h = height.coerceAtLeast(1)
        if (lastSize == (w to h)) return
        lastSize = w to h
        producer.setSize(w, h)
        player.setSurface(producer.surface)
    }

    override fun dispose() {
        super.dispose()
        producer.release()
    }
}
