import SwiftUI

/// Horizontal Safari-style tab bar with drag-to-reorder.
///
/// You provide a binding to the items array, a binding to the active id, and
/// a `chip` closure that renders each item. The bar owns the drag gesture and
/// commits a reorder to your binding on drag end.
///
/// ## Reorder model — phantom-slot, ghost + placeholder
///
/// - The HStack of cells does ALL layout for the non-dragged chips. No
///   per-chip `.offset(x:)` compensation.
/// - The dragged chip is rendered as a separate floating overlay in a `ZStack`
///   above the HStack. Its `offset.x` follows the cursor 1:1 — no spring, no
///   interpolation.
/// - At the dragged chip's original index, the HStack contains a "ghost" cell
///   (`Color.clear`) whose width animates between `draggedWidth` (when the
///   phantom slot equals the original slot) and `0` (when the phantom slot
///   has moved away).
/// - At the phantom slot index, when it differs from the original, the HStack
///   contains a `Color.clear` placeholder of width `draggedWidth`. It moves
///   through the displayItems array as the phantom slot updates.
/// - SwiftUI animates the HStack reflow as the placeholder moves and the
///   ghost shrinks/grows; neighbors slide naturally because their layout
///   positions changed.
/// - On `.onEnded` we mutate the items binding once and call `onReorderCommit`.
///
/// Variable chip widths are measured per-chip via `onGeometryChange` and
/// stored in `measuredWidths`. The phantom-slot threshold matches Safari:
/// the dragged chip swaps slots the **instant the cursor enters another tab's
/// `[anchorX, anchorX + width)` range**.
public struct SlidingTabBar<Item: Identifiable, Chip: View>: View where Item.ID: Hashable {

    @Binding private var items: [Item]
    @Binding private var activeID: Item.ID?

    private let spacing: CGFloat
    private let defaultItemWidth: CGFloat
    private let barHeight: CGFloat
    private let horizontalPadding: CGFloat
    private let verticalPadding: CGFloat
    private let onReorderCommit: (() -> Void)?
    private let onAdd: (() -> Void)?
    private let chip: (Item, Bool) -> Chip

    /// Per-chip natural width, captured via `onGeometryChange` while idle.
    @State private var measuredWidths: [Item.ID: CGFloat] = [:]
    /// `id` of the chip currently being dragged. `nil` while idle.
    @State private var draggingID: Item.ID?
    /// Original index `d` of the dragged chip, captured at drag start.
    @State private var originalSlot: Int?
    /// Phantom slot `p` — where the dragged chip would land if released now.
    @State private var phantomSlot: Int?
    /// Stable identity for the placeholder slot so SwiftUI sees it MOVE
    /// through the slots array as `phantomSlot` changes, rather than
    /// vanishing-and-reappearing on each step.
    @State private var placeholderID: UUID = UUID()
    /// Live cursor translation — drives the floating overlay's `.offset.x`.
    @State private var dragXOffset: CGFloat = 0
    /// Width of the dragged chip, captured at drag start.
    @State private var draggedWidth: CGFloat = 0
    /// Leading-edge x of the dragged chip's original slot in the HStack.
    @State private var originalSlotAnchor: CGFloat = 0

    /// Creates a sliding tab bar.
    ///
    /// - Parameters:
    ///   - items: The ordered array of tab items. Mutated in place when the
    ///     user drops a drag.
    ///   - activeID: The id of the currently active tab, or `nil`.
    ///   - spacing: Horizontal gap between chips. Default `6`.
    ///   - defaultItemWidth: Fallback width for chips whose natural size has
    ///     not been measured yet. Default `200`.
    ///   - barHeight: Pinned height of the bar. Default `36`.
    ///   - horizontalPadding: Leading/trailing padding inside the bar.
    ///     Default `12`.
    ///   - verticalPadding: Top/bottom padding inside the bar. Default `6`.
    ///   - onReorderCommit: Called once after the items array has been
    ///     mutated by a drop. Use this to persist the new order.
    ///   - onAdd: If non-nil, a "+" button is rendered after the chips and
    ///     invokes this closure on tap. If nil, no add button is shown.
    ///   - chip: A view builder that renders one chip. Receives the item and
    ///     a `Bool` indicating whether it is the active tab.
    public init(
        items: Binding<[Item]>,
        activeID: Binding<Item.ID?>,
        spacing: CGFloat = 6,
        defaultItemWidth: CGFloat = 200,
        barHeight: CGFloat = 36,
        horizontalPadding: CGFloat = 12,
        verticalPadding: CGFloat = 6,
        onReorderCommit: (() -> Void)? = nil,
        onAdd: (() -> Void)? = nil,
        @ViewBuilder chip: @escaping (Item, Bool) -> Chip
    ) {
        self._items = items
        self._activeID = activeID
        self.spacing = spacing
        self.defaultItemWidth = defaultItemWidth
        self.barHeight = barHeight
        self.horizontalPadding = horizontalPadding
        self.verticalPadding = verticalPadding
        self.onReorderCommit = onReorderCommit
        self.onAdd = onAdd
        self.chip = chip
    }

    public var body: some View {
        HStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                HStack(spacing: spacing) {
                    ForEach(displayItems) { slot in
                        cell(for: slot)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
                // Drag gesture lives on this stable parent HStack — its
                // identity does not change when chip cells re-render, so
                // the gesture stays alive for the full drag and .onEnded
                // is reached on every release.
                .simultaneousGesture(barDragGesture)

                if let dragged = draggedItem {
                    chip(dragged, dragged.id == activeID)
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(width: draggedWidth)
                        .scaleEffect(1.04)
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                        .offset(x: originalSlotAnchor + dragXOffset, y: 0)
                        .zIndex(100)
                        .allowsHitTesting(false)
                }
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)

            if let onAdd {
                AddButton(action: onAdd)
                    .padding(.trailing, horizontalPadding)
            }

            Spacer(minLength: 0)
        }
        .frame(height: barHeight)
    }

    // MARK: - Display items

    private struct Slot: Identifiable {
        let id: AnyHashable
        let kind: Kind

        enum Kind {
            case item(Item)
            case placeholder
        }
    }

    /// One item per HStack slot. While idle this is just `.item` slots in
    /// `items` order. During a drag we keep the dragged chip's `.item` slot
    /// in place (rendered as a transparent ghost) and additionally insert a
    /// `.placeholder` slot at the phantom slot when it differs from the
    /// original.
    private var displayItems: [Slot] {
        let plain = items.map { Slot(id: AnyHashable($0.id), kind: .item($0)) }
        guard let d = originalSlot, let p = phantomSlot, draggingID != nil, p != d else {
            return plain
        }
        var slots = plain
        // For p > d: the ghost still sits at index d, so to land the
        // placeholder *after* the chip currently at index p we insert at p+1.
        // For p < d: insert directly at p so the placeholder sits *before*
        // the chip currently at p.
        let insertionIndex = (p > d) ? p + 1 : p
        slots.insert(
            Slot(id: AnyHashable(placeholderID), kind: .placeholder),
            at: insertionIndex
        )
        return slots
    }

    /// The dragged item, looked up live so a removal mid-drag (defensive)
    /// doesn't crash the overlay.
    private var draggedItem: Item? {
        guard let id = draggingID else { return nil }
        return items.first { $0.id == id }
    }

    @ViewBuilder
    private func cell(for slot: Slot) -> some View {
        switch slot.kind {
        case .item(let item):
            if item.id == draggingID {
                // Ghost: the dragged chip's slot collapses to 0 width once
                // the phantom slot moves away, so neighbors can slide into
                // the wake. While the phantom is still at the original slot
                // the ghost holds full width to mask the overlay's takeoff.
                let ghostWidth: CGFloat = (phantomSlot == originalSlot) ? draggedWidth : 0
                Color.clear.frame(width: ghostWidth, height: 1)
            } else {
                chip(item, item.id == activeID)
                    .fixedSize(horizontal: true, vertical: false)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.width
                    } action: { newWidth in
                        // Only refresh measurements while idle — during a
                        // drag we want the captured `draggedWidth` and the
                        // anchor math to stay stable.
                        if draggingID == nil, newWidth > 0 {
                            measuredWidths[item.id] = newWidth
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { activeID = item.id }
                    .accessibilityAddTraits(.isButton)
            }
        case .placeholder:
            Color.clear.frame(width: draggedWidth, height: 1)
        }
    }

    // MARK: - Drag gesture

    private var barDragGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                if draggingID == nil {
                    let startX = value.startLocation.x
                    guard let (idx, item) = itemAtBarX(startX) else {
                        // Press began in an inter-chip gap or outside the
                        // bar — ignore until the cursor enters a chip.
                        return
                    }
                    draggingID = item.id
                    originalSlot = idx
                    phantomSlot = idx
                    placeholderID = UUID()
                    draggedWidth = measuredWidths[item.id] ?? defaultItemWidth
                    originalSlotAnchor = computeAnchorX(for: idx)
                }
                dragXOffset = value.translation.width

                guard originalSlot != nil else { return }
                let cursorBarX = value.location.x
                let newPhantom = computePhantomSlot(cursorBarX: cursorBarX)
                if newPhantom != phantomSlot {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                        phantomSlot = newPhantom
                    }
                }
            }
            .onEnded { _ in
                guard let d = originalSlot, let p = phantomSlot else {
                    draggingID = nil
                    originalSlot = nil
                    phantomSlot = nil
                    dragXOffset = 0
                    return
                }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    if p != d {
                        let destination = (p > d) ? p + 1 : p
                        moveItem(from: d, to: destination)
                    }
                    draggingID = nil
                    originalSlot = nil
                    phantomSlot = nil
                    dragXOffset = 0
                }
                if p != d {
                    onReorderCommit?()
                }
            }
    }

    // MARK: - Geometry helpers

    /// Walks cumulative chip anchors and returns the index + item whose
    /// `[anchorX, anchorX + width)` range contains `x`. Returns `nil` if
    /// the press landed in an inter-chip gap or past the trailing chip.
    private func itemAtBarX(_ x: CGFloat) -> (Int, Item)? {
        guard !items.isEmpty, x >= 0 else { return nil }
        var anchorX: CGFloat = 0
        for (idx, item) in items.enumerated() {
            let w = measuredWidths[item.id] ?? defaultItemWidth
            if x >= anchorX && x < anchorX + w {
                return (idx, item)
            }
            anchorX += w + spacing
        }
        return nil
    }

    /// Leading-edge x of slot `index` in the natural HStack layout.
    private func computeAnchorX(for index: Int) -> CGFloat {
        guard index > 0 else { return 0 }
        var x: CGFloat = 0
        for i in 0..<index {
            guard i < items.count else { break }
            let id = items[i].id
            let w = measuredWidths[id] ?? defaultItemWidth
            x += w + spacing
        }
        return x
    }

    /// Walks the natural slot anchors and returns the index of the slot
    /// whose `[anchorX, anchorX + width)` range contains `cursorBarX`.
    private func computePhantomSlot(cursorBarX: CGFloat) -> Int {
        guard !items.isEmpty else { return 0 }
        if cursorBarX < 0 { return 0 }
        var anchorX: CGFloat = 0
        for (idx, item) in items.enumerated() {
            let w: CGFloat = (idx == originalSlot)
                ? draggedWidth
                : (measuredWidths[item.id] ?? defaultItemWidth)
            if cursorBarX < anchorX + w {
                return idx
            }
            anchorX += w + spacing
        }
        return items.count - 1
    }

    /// `Array.move(fromOffsets:toOffset:)` semantics for a single index,
    /// applied to the items binding.
    private func moveItem(from source: Int, to destination: Int) {
        var copy = items
        SlidingTabsReorder.move(&copy, from: source, to: destination)
        items = copy
    }
}

// MARK: - Reorder helper (internal, exercised by tests)

enum SlidingTabsReorder {
    /// In-place single-index move with `Array.move(fromOffsets:toOffset:)`
    /// semantics: `destination` is the index BEFORE which to insert in the
    /// original array. No-ops on out-of-range indices.
    static func move<T>(_ array: inout [T], from source: Int, to destination: Int) {
        guard source >= 0, source < array.count,
              destination >= 0, destination <= array.count else { return }
        let item = array.remove(at: source)
        let insertIndex = destination > source ? destination - 1 : destination
        let clamped = max(0, min(array.count, insertIndex))
        array.insert(item, at: clamped)
    }
}

// MARK: - Add button

private struct AddButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New tab")
    }
}
