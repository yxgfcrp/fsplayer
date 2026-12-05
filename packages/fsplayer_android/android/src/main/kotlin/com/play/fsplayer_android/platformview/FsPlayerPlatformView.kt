package com.play.fsplayer_android.platformview

import android.content.Context
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import com.play.fsplayer_android.core.FsVideoPlayer
import io.flutter.plugin.platform.PlatformView

class FsPlayerPlatformView(
    context: Context,
    private val videoPlayer: FsVideoPlayer?
) : PlatformView, SurfaceHolder.Callback {

    private val surfaceView = SurfaceView(context).apply {
        holder.addCallback(this@FsPlayerPlatformView)
    }

    override fun getView(): View = surfaceView

    override fun surfaceCreated(holder: SurfaceHolder) {
        try {
            videoPlayer?.player?.setDisplay(holder)
        } catch (_: Exception) {
        }
    }

    override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
        videoPlayer?.player?.refreshPicture()
    }

    override fun surfaceDestroyed(holder: SurfaceHolder) {
        try {
            videoPlayer?.player?.setDisplay(null)
        } catch (_: Exception) {
        }
    }

    override fun dispose() {
        surfaceView.holder.removeCallback(this)
        runCatching { videoPlayer?.player?.setDisplay(null) }
    }
}
