package com.play.fsplayer_android.platformview


import android.content.Context
import com.play.fsplayer_android.core.FsVideoPlayer
import com.play.fsplayer_android.PlatformFsAudioPcmEvent
import com.play.fsplayer_android.PlatformFsCreateRequest
import com.play.fsplayer_android.PlatformFsVideoEvent
import com.play.fsplayer_android.core.QueuingPigeonEventSink


class FsVideoPlatformViewPlayer(
    context: Context,
    playerId: Long,
    queuingSink: QueuingPigeonEventSink<PlatformFsVideoEvent>,
    pcmQueuingSink: QueuingPigeonEventSink<PlatformFsAudioPcmEvent>,
    request: PlatformFsCreateRequest,
) : FsVideoPlayer(context, playerId, queuingSink, pcmQueuingSink,request) {

    init {
        startPrepare()
    }

    override fun dispose() {
        player.setDisplay(null)
        super.dispose()
    }


}
