import SwiftUI

/// Scrolling while a dragged tab is held near an edge of the bar.
///
/// Positions here are measured from the left edge of the visible area, in both
/// layout directions.
struct EdgeScroll {
    /// Distance from an edge where scrolling starts.
    static let zone: CGFloat = 32
    /// Speed at the edge and beyond it, in points per second.
    static let maxSpeed: CGFloat = 700
    /// Movement toward an edge needed before it scrolls, so picking up a tab
    /// that already sits at the edge does not move the bar.
    static let minimumTravel: CGFloat = 4

    /// Points per second to scroll: negative reveals content on the left,
    /// positive on the right. Speeds up as the pointer nears the edge.
    static func velocity(pointerX: CGFloat, startX: CGFloat, viewportWidth: CGFloat) -> CGFloat {
        guard viewportWidth > 0 else { return 0 }
        // Keep most of a very narrow bar free of edge zones.
        let zone = min(zone, viewportWidth / 4)
        if pointerX < zone, pointerX < startX - minimumTravel {
            return -maxSpeed * min(1, (zone - pointerX) / zone)
        }
        let distanceToRight = viewportWidth - pointerX
        if distanceToRight < zone, pointerX > startX + minimumTravel {
            return maxSpeed * min(1, (zone - distanceToRight) / zone)
        }
        return 0
    }
}

/// Live scroll values. A class rather than view state, because these change on
/// every scroll frame and must not re-render the bar.
@MainActor
final class ScrollTracker {
    /// Left edge of the row of tabs, in the visible area's coordinates.
    var rowMinX: CGFloat = 0
    /// Pointer position at the start of the drag and now, in the visible
    /// area's coordinates.
    var pointerStartX: CGFloat = 0
    var pointerX: CGFloat = 0

    /// The `ScrollPosition.scrollTo(x:)` value for the current offset, and the
    /// range of useful values.
    private(set) var target: CGFloat = 0
    private(set) var targetRange: ClosedRange<CGFloat> = 0...0

    /// `scrollTo(x:)` and `contentOffset` differ by the content inset, such as
    /// the safe area in landscape. In right-to-left layouts the difference has
    /// the opposite sign and the insets are reported unmirrored.
    func update(with geometry: ScrollGeometry, isRightToLeft: Bool) {
        let insets = geometry.contentInsets
        target = geometry.contentOffset.x + (isRightToLeft ? -insets.trailing : insets.leading)
        // Widened by the insets; the scroll view itself stops at the ends.
        let slack = insets.leading + insets.trailing
        let maximum = max(0, geometry.contentSize.width - geometry.containerSize.width)
        targetRange = -slack...(maximum + slack)
    }
}
