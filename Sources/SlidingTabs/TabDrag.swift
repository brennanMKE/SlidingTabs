import CoreGraphics

/// An in-progress reorder drag.
///
/// The dragged tab is tracked by id and its index is looked up when needed, so
/// the drag stays valid if the caller changes the items while it is running.
struct TabDrag<ID: Hashable> {
    let id: ID
    let width: CGFloat
    /// Distance from the dragged tab's leading edge to the cursor.
    private let grabOffset: CGFloat
    private let startX: CGFloat
    /// Whether the cursor has moved far enough to count as a drag, not a press.
    private(set) var hasMoved = false
    /// Leading-edge x of the cursor.
    private(set) var cursorX: CGFloat

    /// Starts a drag, or returns `nil` if no tab is under `x`.
    ///
    /// - Parameter x: The press position, measured from the left edge.
    init?(startingAt x: CGFloat, in layout: TabLayout<ID>) {
        let leadingX = layout.leadingX(fromLeft: x)
        guard let index = layout.index(at: leadingX) else { return nil }
        id = layout.ids[index]
        width = layout.width(at: index)
        grabOffset = leadingX - layout.anchor(at: index)
        startX = leadingX
        cursorX = leadingX
    }

    /// Leading edge of the floating tab.
    var leadingEdge: CGFloat { cursorX - grabOffset }

    /// - Parameter x: The cursor position, measured from the left edge.
    mutating func move(to x: CGFloat, in layout: TabLayout<ID>) {
        cursorX = layout.leadingX(fromLeft: x)
        if abs(cursorX - startX) > 4 { hasMoved = true }
    }

    /// The slot the tab would land in if dropped now.
    func slot(in layout: TabLayout<ID>) -> Int {
        layout.slot(at: cursorX)
    }
}

enum SlidingTabsReorder {
    /// In-place single-index move with `Array.move(fromOffsets:toOffset:)`
    /// semantics: `destination` is the index BEFORE which to insert in the
    /// original array. No-ops on out-of-range indices.
    static func move<T>(_ array: inout [T], from source: Int, to destination: Int) {
        guard array.indices.contains(source),
              destination >= 0, destination <= array.count else { return }
        let item = array.remove(at: source)
        array.insert(item, at: destination > source ? destination - 1 : destination)
    }

    /// Returns `items` with the item identified by `id` moved to `slot`.
    /// Returns `items` unchanged if the item is gone; clamps `slot` to the row.
    static func moving<Item: Identifiable>(_ items: [Item], id: Item.ID, toSlot slot: Int) -> [Item] {
        guard let source = items.firstIndex(where: { $0.id == id }) else { return items }
        let slot = min(max(slot, 0), items.count - 1)
        var result = items
        move(&result, from: source, to: slot > source ? slot + 1 : slot)
        return result
    }
}
