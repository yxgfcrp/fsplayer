import Flutter
import Foundation
import UIKit

final class FsPlayerViewFactory: NSObject, FlutterPlatformViewFactory {
    private let playerProvider: (Int64) -> FsVideoPlayer?

    init(playerProvider: @escaping (Int64) -> FsVideoPlayer?) {
        self.playerProvider = playerProvider
        super.init()
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }

    func create(
        withFrame frame: CGRect,
        viewIdentifier viewId: Int64,
        arguments args: Any?
    ) -> FlutterPlatformView {
        var playerId: Int64 = -1
        if let idNum = args as? NSNumber {
            playerId = idNum.int64Value
        } else if let dict = args as? [String: Any],
            let idNum = dict["playerId"] as? NSNumber
        {
            playerId = idNum.int64Value
        }

        let nativeView: UIView
        if let playerView =
            (playerProvider(playerId) as? FsVideoPlatformViewPlayer)?.nativeView
        {
            if !frame.isEmpty {
                playerView.frame = frame
            }
            playerView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            playerView.clipsToBounds = true
            nativeView = playerView
        } else {
            nativeView = UIView(frame: frame)
        }

        return FsPlatformViewContainer(view: nativeView)
    }
}
