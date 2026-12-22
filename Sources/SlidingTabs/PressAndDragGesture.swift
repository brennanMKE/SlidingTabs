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

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.25
        recognizer.delegate = context.coordinator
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

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        /// Makes taps and buttons inside a chip wait for the hold to fail.
        /// Otherwise a drag that starts on the close button closes the tab.
        /// UIKit's own recognizers are exempt, so scrolling starts without a
        /// delay and context menus on a chip still open.
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            other is UITapGestureRecognizer
                || Bundle(for: type(of: other)) != Bundle(for: UIGestureRecognizer.self)
        }
    }
}
#endif
