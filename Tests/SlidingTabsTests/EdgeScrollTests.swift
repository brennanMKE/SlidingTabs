import CoreGraphics
import Testing
@testable import SlidingTabs

@Suite("EdgeScroll")
struct EdgeScrollTests {

    private func velocity(_ x: CGFloat, from start: CGFloat = 200, width: CGFloat = 400) -> CGFloat {
        EdgeScroll.velocity(pointerX: x, startX: start, viewportWidth: width)
    }

    @Test("no scrolling away from the edges", arguments: [32, 100, 200, 368] as [CGFloat])
    func middle(x: CGFloat) {
        #expect(velocity(x) == 0)
    }

    @Test("scrolls toward the edge, symmetrically")
    func direction() {
        #expect(velocity(16) == -EdgeScroll.maxSpeed / 2)
        #expect(velocity(384) == EdgeScroll.maxSpeed / 2)
    }

    @Test("speeds up toward the edge and is capped beyond it")
    func speed() {
        #expect(velocity(390) > velocity(375))
        #expect(velocity(400) == EdgeScroll.maxSpeed)
        #expect(velocity(900) == EdgeScroll.maxSpeed)
        #expect(velocity(-500) == -EdgeScroll.maxSpeed)
    }

    @Test("picking up a tab at the edge does not scroll until it moves outward")
    func pickupAtEdge() {
        #expect(velocity(390, from: 390) == 0)
        #expect(velocity(380, from: 390) == 0)
        #expect(velocity(396, from: 390) > 0)
        #expect(velocity(10, from: 10) == 0)
        #expect(velocity(4, from: 10) < 0)
    }

    @Test("a narrow bar keeps a middle area that does not scroll")
    func narrow() {
        #expect(velocity(30, from: 50, width: 60) == 0)
        #expect(velocity(0, from: 50, width: 60) < 0)
        #expect(velocity(0, width: 0) == 0)
    }
}
