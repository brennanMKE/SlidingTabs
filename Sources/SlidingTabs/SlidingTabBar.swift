import SwiftUI

/// Horizontal Safari-style tab bar with drag-to-reorder.
///
/// You provide a binding to the items array, a binding to the active id, and
/// a `chip` closure that renders each item. The bar owns the drag gesture and
/// commits a reorder to your binding on drag end.
///
/// Tabs that do not fit scroll horizontally, and the active tab is kept in
/// view. On macOS a drag starts a reorder right away; on iOS and iPadOS press
/// and hold first, so a swipe can scroll the bar. Holding a dragged tab near
/// either edge scrolls the bar in that direction.
///
/// ## Reorder model
///
/// - The HStack of cells does ALL layout for the non-dragged chips. No
///   per-chip `.offset(x:)` compensation.
/// - The dragged chip is rendered as a separate floating overlay in a `ZStack`
///   above the HStack. It follows the cursor 1:1 — no spring, no interpolation.
/// - The dragged chip's own cell becomes a transparent gap of the same width.
///   As the cursor moves, the gap moves to the slot where the chip would land,
///   and SwiftUI animates the neighbors as the HStack reflows.
/// - The items binding is mutated once, on drop, followed by `onReorderCommit`.
///   A cancelled drag changes nothing.
///
/// Variable chip widths are measured per-chip via `onGeometryChange` and
/// stored in `measuredWidths`. The swap threshold matches Safari: the dragged
/// chip swaps slots the **instant the cursor enters another tab's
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
    /// The "+" button's context menu; empty means no context menu.
    var addMenuItems: [SlidingTabBarAddMenuItem] = []

    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    /// Per-chip natural width, captured via `onGeometryChange`.
    @State private var measuredWidths: [Item.ID: CGFloat] = [:]
    /// The drag in progress. `nil` while idle.
    @State private var drag: TabDrag<Item.ID>?
    /// Slot of the gap. Changed with an animation, unlike `drag`.
    @State private var gapSlot = 0
    /// Resets when the gesture ends for any reason, including cancellation.
    @GestureState private var isGestureActive = false
    /// Width of the row including the horizontal padding.
    @State private var contentWidth: CGFloat?
    @State private var viewportWidth: CGFloat = 0
    @State private var scrollPosition = ScrollPosition()
    @State private var scrollTracker = ScrollTracker()

    /// Creates a sliding tab bar.
    ///
    /// - Parameters:
    ///   - items: The ordered array of tab items. Mutated in place when the
    ///     user drops a drag.
    ///   - activeID: The id of the currently active tab, or `nil`.
    ///   - spacing: Horizontal gap between chips. Default `6`.
    ///   - defaultItemWidth: Fallback width for chips whose natural size has
    ///     not been measured yet. Default `200`.
    ///   - barHeight: Height of the bar at the default text size. It
    ///     scales with Dynamic Type. Default `36`.
    ///   - horizontalPadding: Leading/trailing padding inside the bar.
    ///     Default `12`.
    ///   - verticalPadding: Top/bottom padding inside the bar. Default `6`.
    ///   - onReorderCommit: Called once after the items array has been
    ///     mutated by a drop. Use this to persist the new order.
    ///   - onAdd: If non-nil, a "+" button is rendered after the chips and
    ///     invokes this closure on tap. If nil, no add button is shown.
    ///   - chip: A view builder that renders one chip. Receives the item and
    ///     a `Bool` indicating whether it is the active tab. For accessibility
    ///     each chip is combined into one element, and buttons inside it become
    ///     actions on that element.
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

    /// Creates a sliding tab bar whose "+" button also has a context menu.
    ///
    /// Takes the same parameters as the other initializer, plus:
    ///   - addMenuItems: The items of the "+" button's context menu, in
    ///     order. Empty (or `onAdd` nil) means no context menu, as with the
    ///     other initializer.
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
        addMenuItems: [SlidingTabBarAddMenuItem],
        @ViewBuilder chip: @escaping (Item, Bool) -> Chip
    ) {
        self.init(
            items: items,
            activeID: activeID,
            spacing: spacing,
            defaultItemWidth: defaultItemWidth,
            barHeight: barHeight,
            horizontalPadding: horizontalPadding,
            verticalPadding: verticalPadding,
            onReorderCommit: onReorderCommit,
            onAdd: onAdd,
            chip: chip
        )
        self.addMenuItems = addMenuItems
    }

    static func showsAddMenu(onAdd: (() -> Void)?, items: [SlidingTabBarAddMenuItem]) -> Bool {
        onAdd != nil && !items.isEmpty
    }

    public var body: some View {
        HStack(spacing: 0) {
            scrollingTabs
                // Hug the chips when they fit so the add button follows them.
                .frame(maxWidth: contentWidth)
                .zIndex(1)

            if let onAdd {
                AddButton(action: onAdd, menuItems: Self.showsAddMenu(onAdd: onAdd, items: addMenuItems) ? addMenuItems : [])
                    .padding(.trailing, horizontalPadding)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: barHeight * textScale)
    }

    private var scrollingTabs: some View {
        ScrollViewReader { scroller in
            ScrollView(.horizontal) {
                tabs
                    // Padding rather than content margins: `scrollTo(x:)`
                    // does not account for margins consistently.
                    .padding(.horizontal, horizontalPadding)
                    .padding(.vertical, verticalPadding)
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
            }
            .scrollPosition($scrollPosition)
            .onScrollGeometryChange(for: ScrollGeometry.self) { $0 } action: { _, geometry in
                scrollTracker.update(with: geometry, isRightToLeft: isRightToLeft)
            }
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            // Clip only the sides, and only when scrolling, so the floating
            // chip and its shadow can extend outside the bar.
            .scrollClipDisabled()
            .clipShape(SideClip(isEnabled: isOverflowing))
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewportWidth = $0 }
            .coordinateSpace(.named(viewportSpace))
            .task(id: drag?.id) { await scrollWhileDraggingAtEdge() }
            .onChange(of: activeID, initial: true) { _, newID in
                guard let newID else { return }
                withAnimation(reduceMotion ? nil : .default) {
                    scroller.scrollTo(RevealTarget(id: newID))
                }
            }
        }
    }

    private var isOverflowing: Bool {
        guard let contentWidth else { return false }
        return contentWidth > viewportWidth + 0.5
    }

    private var tabs: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: spacing) {
                ForEach(displayItems) { item in
                    cell(for: item)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.frame(in: .named(viewportSpace)).minX
            } action: { rowMinX in
                scrollTracker.rowMinX = rowMinX
                // The row scrolled under the pointer: keep the tab with it.
                if drag != nil { updateDrag(to: scrollTracker.pointerX - rowMinX) }
            }
            // The gesture lives on this stable parent HStack — its identity
            // does not change when chip cells re-render, so the gesture stays
            // alive for the full drag.
            #if os(iOS)
            .gesture(
                PressAndDragGesture(
                    onBegan: { beginDrag(at: $0.x) },
                    onMoved: { moveDrag(to: $0.x) },
                    onEnded: { endDrag() },
                    onCancelled: { cancelDrag() }
                )
            )
            #else
            .simultaneousGesture(dragGesture)
            .onChange(of: isGestureActive) { _, isActive in
                // `.onEnded` has already cleared `drag` on a normal release.
                if !isActive { cancelDrag() }
            }
            #endif

            if let drag, let dragged = items.first(where: { $0.id == drag.id }) {
                chip(dragged, dragged.id == activeID)
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(width: drag.width)
                    .scaleEffect(reduceMotion ? 1 : 1.04)
                    .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                    // SwiftUI mirrors `offset` in right-to-left layouts.
                    .offset(x: drag.leadingEdge)
                    .zIndex(100)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Items in the order they are laid out: during a drag, the dragged item
    /// (rendered as the gap) sits in the slot where it would land.
    private var displayItems: [Item] {
        guard let drag else { return items }
        return SlidingTabsReorder.moving(items, id: drag.id, toSlot: gapSlot)
    }

    @ViewBuilder
    private func cell(for item: Item) -> some View {
        if let drag, item.id == drag.id {
            Color.clear.frame(width: drag.width, height: 1)
        } else {
            let isActive = item.id == activeID
            chip(item, isActive)
                .fixedSize(horizontal: true, vertical: false)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { newWidth in
                    if newWidth > 0 {
                        measuredWidths[item.id] = newWidth
                    }
                }
                .background {
                    // Wider than the chip, so scrolling to it keeps an inset.
                    Color.clear
                        .id(RevealTarget(id: item.id))
                        .padding(.horizontal, -horizontalPadding)
                }
                .contentShape(Rectangle())
                .onTapGesture { activeID = item.id }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { activeID = item.id }
                .accessibilityActions { moveActions(for: item) }
        }
    }

    // MARK: - Accessibility reordering

    @ViewBuilder
    private func moveActions(for item: Item) -> some View {
        let leftStep = isRightToLeft ? 1 : -1
        if canMove(item, by: leftStep) {
            Button("Move Left") { move(item, by: leftStep) }
        }
        if canMove(item, by: -leftStep) {
            Button("Move Right") { move(item, by: -leftStep) }
        }
    }

    private func canMove(_ item: Item, by step: Int) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return false }
        return items.indices.contains(index + step)
    }

    private func move(_ item: Item, by step: Int) {
        guard canMove(item, by: step),
              let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        withAnimation(slideAnimation) {
            items = SlidingTabsReorder.moving(items, id: item.id, toSlot: index + step)
        }
        onReorderCommit?()
    }

    // MARK: - Drag

    private var isRightToLeft: Bool { layoutDirection == .rightToLeft }

    private var slideAnimation: Animation? {
        reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.78)
    }

    private var dropAnimation: Animation? {
        reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85)
    }

    private var layout: TabLayout<Item.ID> {
        TabLayout(
            ids: items.map(\.id),
            widths: measuredWidths,
            spacing: spacing,
            defaultWidth: defaultItemWidth,
            isRightToLeft: isRightToLeft
        )
    }

    #if !os(iOS)
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .updating($isGestureActive) { _, isActive, _ in isActive = true }
            .onChanged { value in
                if drag == nil {
                    beginDrag(at: value.startLocation.x)
                }
                moveDrag(to: value.location.x)
            }
            .onEnded { _ in endDrag() }
    }
    #endif

    private func beginDrag(at x: CGFloat) {
        let layout = layout
        guard let newDrag = TabDrag(startingAt: x, in: layout) else { return }
        scrollTracker.pointerStartX = x + scrollTracker.rowMinX
        scrollTracker.pointerX = scrollTracker.pointerStartX
        gapSlot = newDrag.slot(in: layout)
        drag = newDrag
    }

    private func moveDrag(to x: CGFloat) {
        scrollTracker.pointerX = x + scrollTracker.rowMinX
        updateDrag(to: x)
    }

    private func updateDrag(to x: CGFloat) {
        guard var current = drag else { return }
        let layout = layout
        current.move(to: x, in: layout)
        drag = current
        let newSlot = current.slot(in: layout)
        if newSlot != gapSlot {
            withAnimation(slideAnimation) { gapSlot = newSlot }
        }
    }

    private func endDrag() {
        guard let current = drag else { return }
        // Recompute the slot: the items may have changed since the last move.
        let reordered = SlidingTabsReorder.moving(items, id: current.id, toSlot: current.slot(in: layout))
        let didMove = reordered.map(\.id) != items.map(\.id)
        withAnimation(dropAnimation) {
            if didMove { items = reordered }
            drag = nil
        }
        // On iOS a slow tap is recognized as a hold, so select the tab here.
        if !current.hasMoved, items.contains(where: { $0.id == current.id }) {
            activeID = current.id
        }
        if didMove { onReorderCommit?() }
    }

    // MARK: - Edge scrolling

    /// Runs for the length of a drag. Ends when `drag` changes, which covers
    /// drops and cancellation.
    private func scrollWhileDraggingAtEdge() async {
        guard let id = drag?.id else { return }
        let clock = ContinuousClock()
        var last = clock.now
        // The running scroll target. Advancing it, rather than the reported
        // offset, keeps the bar moving even if an inset is misreported.
        var target: CGFloat?
        while true {
            do { try await clock.sleep(for: .milliseconds(16)) } catch { return }
            let now = clock.now
            // Cap the step so a stall does not turn into a jump.
            let elapsed = min((now - last) / .seconds(1), 0.05)
            last = now

            guard isOverflowing, items.contains(where: { $0.id == id }) else {
                target = nil
                continue
            }
            let velocity = EdgeScroll.velocity(
                pointerX: scrollTracker.pointerX,
                startX: scrollTracker.pointerStartX,
                viewportWidth: viewportWidth
            )
            guard velocity != 0 else {
                target = nil
                continue
            }
            // Targets count from the leading edge; velocity is left to right.
            let step = (isRightToLeft ? -velocity : velocity) * elapsed
            let range = scrollTracker.targetRange
            let current = target ?? scrollTracker.target
            let next = min(max(current + step, range.lowerBound), range.upperBound)
            if next != current {
                scrollPosition.scrollTo(x: next)
            }
            target = next
        }
    }

    private func cancelDrag() {
        guard drag != nil else { return }
        withAnimation(dropAnimation) { drag = nil }
    }
}

/// Scroll target for bringing a tab into view.
private struct RevealTarget<ID: Hashable>: Hashable {
    let id: ID
}

/// Coordinate space of the visible area of the bar.
private let viewportSpace = "SlidingTabBar.viewport"

/// Clips the left and right sides only.
private struct SideClip: Shape {
    let isEnabled: Bool

    func path(in rect: CGRect) -> Path {
        let far: CGFloat = 10_000
        return Path(rect.insetBy(dx: isEnabled ? 0 : -far, dy: -far))
    }
}
