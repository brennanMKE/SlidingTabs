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
