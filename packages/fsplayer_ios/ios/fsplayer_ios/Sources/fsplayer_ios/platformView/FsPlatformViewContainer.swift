import Flutter
import UIKit

final class FsPlatformViewContainer: NSObject, FlutterPlatformView {
    private let _view: UIView

    init(view: UIView) {
        self._view = view
        super.init()
    }

    func view() -> UIView {
        return _view
    }
}
