#if os(iOS)
import SwiftUI
import UIKit

/// Press and hold, then drag. A UIKit recognizer is used so a quick swipe still
/// scrolls the bar and a cancelled gesture is reported.
struct PressAndDragGesture: UIGestureRecognizerRepresentable {
    let onBegan: (CGPoint) -> Void
    let onMoved: (CGPoint) -> Void
    let onEnded: () -> Void
    let onCancelled: () -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.25
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began: onBegan(context.converter.localLocation)
        case .changed: onMoved(context.converter.localLocation)
        case .ended: onEnded()
        case .cancelled, .failed: onCancelled()
        default: break
        }
    }
}
#endif
