import CoreGraphics
import Testing
@testable import SlidingTabs

/// Tabs: A 0..<100, B 110..<160, C 170..<370 (unmeasured, default width).
private func makeLayout(isRightToLeft: Bool = false) -> TabLayout<String> {
    TabLayout(
        ids: ["A", "B", "C"],
        widths: ["A": 100, "B": 50],
        spacing: 10,
        defaultWidth: 200,
        isRightToLeft: isRightToLeft
    )
}

@Suite("TabLayout")
struct TabLayoutTests {

    @Test("anchors add widths and spacing, using the default for unmeasured tabs")
    func anchors() {
        let layout = makeLayout()
        #expect((0..<3).map(layout.anchor(at:)) == [0, 110, 170])
        #expect(layout.contentWidth == 370)
    }

    @Test("hit testing", arguments: [
        (-1, nil), (0, 0), (99.9, 0), (100, nil), (109, nil), (110, 1), (170, 2), (369, 2), (370, nil)
    ] as [(CGFloat, Int?)])
    func hitTest(x: CGFloat, expected: Int?) {
        #expect(makeLayout().index(at: x) == expected)
    }

    @Test("drop slot clamps to the row and swaps on entering a tab or its leading gap", arguments: [
        (-50, 0), (99, 0), (100, 1), (110, 1), (159, 1), (160, 2), (1000, 2)
    ] as [(CGFloat, Int)])
    func dropSlot(x: CGFloat, expected: Int) {
        #expect(makeLayout().slot(at: x) == expected)
    }

    @Test("an empty row has no tabs and slot 0")
    func empty() {
        let layout = TabLayout<String>(ids: [], widths: [:], spacing: 10, defaultWidth: 200)
        #expect(layout.contentWidth == 0)
        #expect(layout.index(at: 0) == nil)
        #expect(layout.slot(at: 0) == 0)
    }

    @Test("positions are mirrored only in right-to-left layouts")
    func mirroring() {
        #expect(makeLayout().leadingX(fromLeft: 20) == 20)
        #expect(makeLayout(isRightToLeft: true).leadingX(fromLeft: 20) == 350)
    }
}

@Suite("TabDrag")
struct TabDragTests {

    @Test("a press in a gap does not start a drag")
    func pressInGap() {
        #expect(TabDrag(startingAt: 105, in: makeLayout()) == nil)
    }

    @Test("the floating tab follows the cursor 1:1")
    func followsCursor() throws {
        let layout = makeLayout()
        var drag = try #require(TabDrag(startingAt: 120, in: layout))
        #expect(drag.id == "B")
        #expect(drag.width == 50)
        #expect(drag.leadingEdge == 110)
        #expect(drag.slot(in: layout) == 1)

        drag.move(to: 180, in: layout)
        #expect(drag.leadingEdge == 170)
        #expect(drag.slot(in: layout) == 2)
    }

    @Test("small movements count as a press, not a drag")
    func pressVersusDrag() throws {
        let layout = makeLayout()
        var drag = try #require(TabDrag(startingAt: 120, in: layout))
        drag.move(to: 123, in: layout)
        #expect(!drag.hasMoved)
        drag.move(to: 130, in: layout)
        #expect(drag.hasMoved)
        drag.move(to: 120, in: layout)
        #expect(drag.hasMoved, "returning to the start is still a drag")
    }

    @Test("right-to-left drags start on the right and move left")
    func rightToLeft() throws {
        let layout = makeLayout(isRightToLeft: true)
        var drag = try #require(TabDrag(startingAt: 360, in: layout))
        #expect(drag.id == "A")
        #expect(drag.leadingEdge == 0)

        drag.move(to: 250, in: layout)
        #expect(drag.leadingEdge == 110)
        #expect(drag.slot(in: layout) == 1)
    }

    @Test("the slot stays valid when tabs are removed mid-drag")
    func removalMidDrag() throws {
        var layout = makeLayout()
        var drag = try #require(TabDrag(startingAt: 10, in: layout))
        drag.move(to: 360, in: layout)
        #expect(drag.slot(in: layout) == 2)

        layout.ids = ["A", "B"]
        #expect(drag.slot(in: layout) == 1)
    }
}

@Suite("SlidingTabsReorder.moving")
struct SlidingTabsMovingTests {

    private struct Tab: Identifiable { let id: String }

    private func moving(_ ids: String, _ id: String, to slot: Int) -> String {
        SlidingTabsReorder.moving(ids.map { Tab(id: String($0)) }, id: id, toSlot: slot)
            .map(\.id).joined()
    }

    @Test("the item ends up in the requested slot", arguments: Array("ABCD"), 0..<4)
    func landsInSlot(id: Character, slot: Int) {
        let result = moving("ABCD", String(id), to: slot)
        #expect(Array(result)[slot] == id)
        #expect(result.filter { $0 != id } == "ABCD".filter { $0 != id })
    }

    @Test("a stale slot past the end clamps to the last slot")
    func clamps() {
        #expect(moving("AB", "A", to: 3) == "BA")
        #expect(moving("AB", "B", to: -1) == "BA")
    }

    @Test("moving an item that is gone changes nothing")
    func missingItem() {
        #expect(moving("ABC", "X", to: 0) == "ABC")
        #expect(moving("", "X", to: 0) == "")
    }
}
