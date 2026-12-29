import XCTest
import CoreGraphics

// The production geometry source is also compiled into this test target.
final class CompactWindowLayoutTests: XCTestCase {
    private let minimum = CGSize(width: 800, height: 600)

    func testUltrawideMatchesSameHeightStandardDisplay() {
        let standard = CompactWindowLayout.frame(in: CGRect(x: 0, y: 0, width: 2560, height: 1440), minimum: minimum)
        let ultrawide = CompactWindowLayout.frame(in: CGRect(x: 0, y: 0, width: 5120, height: 1440), minimum: minimum)
        XCTAssertEqual(standard.size, CGSize(width: 1024, height: 768))
        XCTAssertEqual(ultrawide.size, standard.size)
    }

    func testOrdinaryDisplaysKeepExistingSizeWhenUncapped() {
        for size in [CGSize(width: 1440, height: 900), CGSize(width: 2560, height: 1600)] {
            let frame = CompactWindowLayout.frame(in: CGRect(origin: .zero, size: size), minimum: minimum)
            let oldWidth = max(size.width * 0.4, 800)
            XCTAssertEqual(frame.width, oldWidth)
            XCTAssertEqual(frame.height, oldWidth * 0.75)
        }
    }

    func testSmallAndPortraitDisplaysFitAndStayCentered() {
        for size in [CGSize(width: 640, height: 480), CGSize(width: 1280, height: 500),
                     CGSize(width: 600, height: 1200), CGSize(width: 5120, height: 1390)] {
            let available = CGRect(origin: CGPoint(x: -3200, y: 48), size: size)
            let frame = CompactWindowLayout.frame(in: available, minimum: minimum)
            let limit = CompactWindowLayout.minimumSize(in: available, preferred: minimum)
            XCTAssertLessThanOrEqual(frame.width, size.width)
            XCTAssertLessThanOrEqual(frame.height, size.height)
            XCTAssertEqual(frame.midX, available.midX, accuracy: 0.001)
            XCTAssertEqual(frame.midY, available.midY, accuracy: 0.001)
            XCTAssertEqual(frame.width / frame.height, 4.0 / 3.0, accuracy: 0.001)
            XCTAssertLessThanOrEqual(limit.width, frame.width)
            XCTAssertLessThanOrEqual(limit.height, frame.height)
        }
    }

    func testMinimumRecoversAfterMovingFromSmallDisplay() {
        let small = CGRect(x: 0, y: 0, width: 640, height: 480)
        XCTAssertEqual(CompactWindowLayout.minimumSize(in: small, preferred: minimum), small.size)
        let large = CGRect(x: 640, y: 0, width: 2560, height: 1440)
        XCTAssertEqual(CompactWindowLayout.minimumSize(in: large, preferred: minimum), minimum)
    }

    func testCustomLimitsKeepAspectRatioAndUseTighterDimension() {
        let screen = CGRect(x: 0, y: 0, width: 5120, height: 1440)
        let widthOnly = CompactWindowLayout.frame(in: screen, minimum: minimum, maximumWidth: 900)
        XCTAssertEqual(widthOnly.size, CGSize(width: 900, height: 675))
        let heightOnly = CompactWindowLayout.frame(in: screen, minimum: minimum, maximumHeight: 660)
        XCTAssertEqual(heightOnly.size, CGSize(width: 880, height: 660))
        let both = CompactWindowLayout.frame(in: screen, minimum: minimum, maximumWidth: 900, maximumHeight: 660)
        XCTAssertEqual(both.size, heightOnly.size)
    }

    func testLargeLimitsDoNotEnlargeAutomaticSizeAndZeroRestoresIt() {
        let screen = CGRect(x: 0, y: 0, width: 5120, height: 1440)
        for limits in [(0, 0), (2000, 2000), (-1, -1)] {
            let frame = CompactWindowLayout.frame(in: screen, minimum: minimum,
                                                 maximumWidth: limits.0, maximumHeight: limits.1)
            XCTAssertEqual(frame.size, CGSize(width: 1024, height: 768))
        }
    }

    func testCustomLimitsRespectNormalMinimumAndSmallScreens() {
        XCTAssertEqual(CompactWindowLayout.normalizedMaximumWidth(1), 800)
        XCTAssertEqual(CompactWindowLayout.normalizedMaximumHeight(1), 600)
        XCTAssertEqual(CompactWindowLayout.normalizedMaximumWidth(-1), 0)
        XCTAssertEqual(CompactWindowLayout.normalizedMaximumHeight(0), 0)
        let screen = CGRect(x: 0, y: 0, width: 640, height: 480)
        let frame = CompactWindowLayout.frame(in: screen, minimum: minimum, maximumWidth: 800, maximumHeight: 600)
        XCTAssertEqual(frame.size, screen.size)
    }

    func testToolbarCentersAboveFirstRowWithoutMovingTheGrid() {
        for delta in [-40, 0, 63, 180, 480] {
            let margin = CGFloat(delta) / 2
            for icon: CGFloat in [60, 88, 115] {
                for label: CGFloat in [0, 38, 46] {
                    let insets = CompactWindowLayout.toolbarInsets(margin: margin, rowHeight: 100,
                                                                   iconSize: icon, labelSpace: label)
                    let visibleGap = insets.bottom + (100 - label - 0.8 * icon) / 2
                    XCTAssertEqual(insets.top, visibleGap, accuracy: 0.001)
                    XCTAssertEqual(insets.top + insets.bottom, 64 + margin, accuracy: 0.001)
                }
            }
        }
    }

    func testPaginationOnlyExtendsBottomAndRestoresSinglePage() {
        let screen = CGRect(x: -2560, y: 32, width: 2560, height: 1440)
        let base = CompactWindowLayout.frame(in: screen, minimum: minimum, maximumHeight: 660)
        let small = CompactWindowLayout.withIndicator(base, in: screen, spacing: 16)
        let large = CompactWindowLayout.withIndicator(base, in: screen, spacing: 28)
        XCTAssertEqual(small.maxY, base.maxY)
        XCTAssertEqual(large.maxY, base.maxY)
        XCTAssertEqual(large.minX, base.minX)
        XCTAssertEqual(large.width, base.width)
        XCTAssertEqual(large.height - small.height, 24)
        XCTAssertEqual(CompactWindowLayout.withIndicator(base, in: screen, spacing: nil), base)
    }

    func testTightFooterReusesBottomMarginWithoutMovingGrid() {
        let screen = CGRect(x: 0, y: 0, width: 2560, height: 1440)
        let reference = CompactWindowLayout.frame(in: screen, minimum: minimum)
        for delta in [-40, 0, 63, 120] {
            let base = CompactWindowLayout.adjusted(reference, in: screen, widthDelta: 0, heightDelta: delta)
            let margin = CGFloat(delta) / 2
            let gridBottom = base.minY + 32 + margin
            for spacing: CGFloat in [0, 1, 27, 80, 120] {
                let multi = CompactWindowLayout.withIndicator(base, in: screen, spacing: spacing, verticalMargin: margin)
                XCTAssertEqual(multi.maxY, base.maxY)
                XCTAssertEqual(multi.width, base.width)
                XCTAssertEqual(gridBottom - multi.minY, 36 + 2 * spacing)
            }
            XCTAssertEqual(CompactWindowLayout.withIndicator(base, in: screen, spacing: nil, verticalMargin: margin), base)
        }
    }

    func testFooterUsesSpaceAboveOnlyWhenNecessary() {
        let screen = CGRect(x: 0, y: 24, width: 1280, height: 700)
        let base = CompactWindowLayout.frame(in: screen, minimum: minimum)
        let expanded = CompactWindowLayout.withIndicator(base, in: screen, spacing: 80)
        XCTAssertEqual(expanded.minY, screen.minY)
        XCTAssertEqual(expanded.height, screen.height)
        XCTAssertEqual(expanded.width, base.width)
        XCTAssertTrue(screen.contains(expanded))
    }

    func testIndependentMarginsPreserveGridAndPaginationAnchor() {
        let screen = CGRect(x: -2560, y: 32, width: 2560, height: 1440)
        let base = CompactWindowLayout.frame(in: screen, minimum: minimum)
        let wide = CompactWindowLayout.adjusted(base, in: screen, widthDelta: 100, heightDelta: 0)
        XCTAssertEqual(wide.insetBy(dx: 50, dy: 0), base)
        let short = CompactWindowLayout.adjusted(base, in: screen, widthDelta: 0, heightDelta: -32)
        XCTAssertEqual(short.insetBy(dx: 0, dy: -16), base)
        let multi = CompactWindowLayout.withIndicator(short, in: screen, spacing: 16, verticalMargin: -16)
        XCTAssertEqual(multi.maxY, short.maxY)
        XCTAssertEqual(multi.width, short.width)
        XCTAssertEqual(multi.height, short.height + 52)
        XCTAssertEqual(CompactWindowLayout.adjusted(base, in: screen, widthDelta: 0, heightDelta: 0), base)
    }

    func testMarginsStayWithinScreenAndLeaveRoomForLabels() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let base = CompactWindowLayout.frame(in: screen, minimum: minimum)
        let wide = CompactWindowLayout.adjusted(base, in: screen, widthDelta: 3000, heightDelta: -3000)
        XCTAssertEqual(wide.width, screen.width)
        XCTAssertTrue(wide.height > base.height - 4 * CompactWindowLayout.edgeInset)
        XCTAssertEqual(wide.midY, base.midY)
    }
}
