import Flutter
import Foundation
import UIKit

final class FsVideoPlatformViewPlayer: FsVideoPlayer {
    override init(
        playerId: Int64,
        queuingSink: QueuingPigeonEventSink<PlatformFsVideoEvent>,
        pcmQueuingSink: QueuingPigeonEventSink<PlatformFsAudioPcmEvent>,
        request: PlatformFsCreateRequest
    ) {
        super.init(
            playerId: playerId,
            queuingSink: queuingSink,
            pcmQueuingSink: pcmQueuingSink,
            request: request
        )
        startPrepare()
    }

    var nativeView: UIView? {
        guard !isDisposed else { return nil }
        return player.view
    }
}
