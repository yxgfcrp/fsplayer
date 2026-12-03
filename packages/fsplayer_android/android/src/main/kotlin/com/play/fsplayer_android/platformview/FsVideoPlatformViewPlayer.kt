package com.play.fsplayer_android.platformview

import android.content.Context
import android.view.SurfaceHolder
import com.play.fsplayer_android.FsAudioPcmEvent
import com.play.fsplayer_android.FsCreateRequest
import com.play.fsplayer_android.FsVideoEvent
import com.play.fsplayer_android.FsVideoPlayer
import com.play.fsplayer_android.QueuingPigeonEventSink

class FsVideoPlatformViewPlayer(
    context: Context,
    playerId: Long,
    queuingSink: QueuingPigeonEventSink<FsVideoEvent>,
    pcmQueuingSink: QueuingPigeonEventSink<FsAudioPcmEvent>,
    request: FsCreateRequest,
) : FsVideoPlayer(context, playerId, queuingSink, pcmQueuingSink,request) {

    init {
        startPrepare()
    }

    override fun dispose() {
        player.setDisplay(null)
        super.dispose()
    }


}
