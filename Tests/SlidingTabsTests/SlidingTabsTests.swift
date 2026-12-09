import SwiftUI
import Testing
@testable import SlidingTabs

@Suite("SlidingTabsReorder.move")
struct SlidingTabsReorderTests {

    @Test("forward move adjusts for index shift")
    func forwardMove() {
        var a = ["A", "B", "C", "D"]
        // Drag "A" to drop after "C": destination is index 3 (before "D").
        SlidingTabsReorder.move(&a, from: 0, to: 3)
        #expect(a == ["B", "C", "A", "D"])
    }

    @Test("backward move uses destination directly")
    func backwardMove() {
        var a = ["A", "B", "C", "D"]
        // Drag "D" to drop before "B": destination is index 1.
        SlidingTabsReorder.move(&a, from: 3, to: 1)
        #expect(a == ["A", "D", "B", "C"])
    }

    @Test("move to start")
    func moveToStart() {
        var a = ["A", "B", "C"]
        SlidingTabsReorder.move(&a, from: 2, to: 0)
        #expect(a == ["C", "A", "B"])
    }

    @Test("move to end")
    func moveToEnd() {
        var a = ["A", "B", "C"]
        SlidingTabsReorder.move(&a, from: 0, to: 3)
        #expect(a == ["B", "C", "A"])
    }

    @Test("move to same slot is a no-op")
    func sameSlot() {
        var a = ["A", "B", "C"]
        SlidingTabsReorder.move(&a, from: 1, to: 1)
        #expect(a == ["A", "B", "C"])
    }

    @Test("out-of-range source is a no-op")
    func outOfRangeSource() {
        var a = ["A", "B", "C"]
        SlidingTabsReorder.move(&a, from: 5, to: 0)
        #expect(a == ["A", "B", "C"])
    }

    @Test("negative destination is a no-op")
    func negativeDestination() {
        var a = ["A", "B", "C"]
        SlidingTabsReorder.move(&a, from: 0, to: -1)
        #expect(a == ["A", "B", "C"])
    }

    @Test("destination past end is a no-op")
    func destinationPastEnd() {
        var a = ["A", "B", "C"]
        SlidingTabsReorder.move(&a, from: 0, to: 5)
        #expect(a == ["A", "B", "C"])
    }
}

@MainActor
@Suite("SlidingTabBar add menu")
struct SlidingTabBarAddMenuTests {
    struct Tab: Identifiable { let id: Int }

    private func items(_ log: Log? = nil) -> [SlidingTabBarAddMenuItem] {
        [
            SlidingTabBarAddMenuItem(id: "a", title: "A") { log?.calls.append("a") },
            SlidingTabBarAddMenuItem(id: "b", title: "B", systemImage: "network", isEnabled: false, accessibilityIdentifier: "plus.b") { log?.calls.append("b") },
        ]
    }

    final class Log { var calls: [String] = [] }

    @Test func existingInitHasNoAddMenu() {
        let bar = SlidingTabBar(items: .constant([Tab(id: 1)]), activeID: .constant(nil), onAdd: {}) { _, _ in EmptyView() }
        #expect(bar.addMenuItems.isEmpty)
    }

    @Test func newInitKeepsItemsInOrder() {
        let bar = SlidingTabBar(items: .constant([Tab(id: 1)]), activeID: .constant(nil), onAdd: {}, addMenuItems: items()) { _, _ in EmptyView() }
        #expect(bar.addMenuItems.map(\.id) == ["a", "b"])
        #expect(bar.addMenuItems[1].systemImage == "network")
        #expect(!bar.addMenuItems[1].isEnabled)
        #expect(bar.addMenuItems[1].accessibilityIdentifier == "plus.b")
    }

    @Test func itemRunsItsAction() {
        let log = Log()
        let menu = items(log)
        menu[1].action()
        #expect(log.calls == ["b"])
    }

    @Test func noMenuWithoutAddButton() {
        #expect(!SlidingTabBar<Tab, EmptyView>.showsAddMenu(onAdd: nil, items: items()))
        #expect(SlidingTabBar<Tab, EmptyView>.showsAddMenu(onAdd: {}, items: items()))
    }

    @Test func noMenuWithEmptyItems() {
        #expect(!SlidingTabBar<Tab, EmptyView>.showsAddMenu(onAdd: {}, items: []))
    }
}
