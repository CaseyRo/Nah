import CoreGraphics
import Testing
@testable import Nah

struct FeedMotionTests {
    @Test func theGapHoldsWhateverTheScrollViewDoes() {
        for pull in [CGFloat(0), 5, 40, 71.9] { #expect(refreshGap(hold: 72, pull: pull) == 72) }  // the bounce back never shrinks it
        #expect(refreshGap(hold: 72, pull: 110) == 110)  // a pull past the hold is its own gap
        #expect(refreshGap(hold: 0, pull: 30) == 30)
    }

    @Test func theRefreshClockNeverOutlivesTheGap() {
        #expect(refreshClockVisible(holding: true, pull: 0))
        #expect(refreshClockVisible(holding: false, pull: 3))
        #expect(!refreshClockVisible(holding: false, pull: 0))
    }

    @Test func aLabelFadesOverSixteenPointsOutsideTheBand() {
        let band: ClosedRange<CGFloat> = 100...164
        #expect(labelOpacity(label: 150...166, band: band, amount: 1) == 0)  // overlapping
        #expect(labelOpacity(label: 172...188, band: band, amount: 1) == 0.5)  // 8pt below
        #expect(labelOpacity(label: 180...196, band: band, amount: 1) == 1)  // 16pt below
        #expect(labelOpacity(label: 60...76, band: band, amount: 1) == 1)  // 24pt above
        #expect(labelOpacity(label: 150...166, band: band, amount: 0) == 1)  // clock hidden: untouched
    }
}
