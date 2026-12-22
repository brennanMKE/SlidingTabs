import CoreGraphics

/// Slot positions for a row of tabs, computed from measured widths.
///
/// All positions are leading-edge based: `0` is the edge where the first tab
/// starts, which is the right edge in right-to-left layouts.
struct TabLayout<ID: Hashable> {
    var ids: [ID]
    var widths: [ID: CGFloat]
    var spacing: CGFloat
    /// Used for tabs that have not been measured yet.
    var defaultWidth: CGFloat
    var isRightToLeft = false

    func width(at index: Int) -> CGFloat {
        widths[ids[index]] ?? defaultWidth
    }

    var contentWidth: CGFloat {
        guard !ids.isEmpty else { return 0 }
        return ids.indices.reduce(0) { $0 + width(at: $1) } + spacing * CGFloat(ids.count - 1)
    }

    /// Converts an x measured from the left edge into a leading-edge x.
    func leadingX(fromLeft x: CGFloat) -> CGFloat {
        isRightToLeft ? contentWidth - x : x
    }

    /// Leading edge of the tab at `index`.
    func anchor(at index: Int) -> CGFloat {
        ids.indices.prefix(index).reduce(0) { $0 + width(at: $1) + spacing }
    }

    /// The tab under `x`, or `nil` in a gap or outside the row.
    func index(at x: CGFloat) -> Int? {
        ids.indices.first { index in
            let start = anchor(at: index)
            return x >= start && x < start + width(at: index)
        }
    }

    /// The slot a tab dropped at `x` lands in. A gap belongs to the slot after
    /// it, and positions outside the row clamp to the first or last slot.
    func slot(at x: CGFloat) -> Int {
        ids.indices.first { x < anchor(at: $0) + width(at: $0) } ?? max(0, ids.count - 1)
    }
}
