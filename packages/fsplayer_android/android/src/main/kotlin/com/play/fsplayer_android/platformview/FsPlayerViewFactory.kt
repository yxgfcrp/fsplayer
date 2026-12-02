package com.play.fsplayer_android.platformview

import android.content.Context
import com.play.fsplayer_android.FsPlayerAndroidPlugin
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class FsPlayerViewFactory(
    private val plugin: FsPlayerAndroidPlugin
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val playerId = (args as? Number)?.toLong() ?: -1L
        return FsPlayerPlatformView(context, plugin.getVideoPlayer(playerId))
    }
}
