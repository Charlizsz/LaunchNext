import CoreGraphics

enum CompactWindowLayout {
    static let edgeInset: CGFloat = 16

    // The header and grid share a fixed boundary. Split the room above the
    // first visible icon, accounting for the label block below each icon.
    static func toolbarInsets(margin: CGFloat, rowHeight: CGFloat, iconSize: CGFloat,
                              labelSpace: CGFloat) -> (top: CGFloat, bottom: CGFloat) {
        let space = 4 * edgeInset + margin
        let iconTop = (rowHeight - labelSpace - 0.8 * iconSize) / 2
        let top = min(space, max(0, (space + iconTop) / 2))
        return (top, space - top)
    }

    static let indicatorHeight: CGFloat = 28

    static let indicatorSpacingRange: ClosedRange<Double> = 0...120

    static func indicatorFooter(spacing: CGFloat) -> CGFloat {
        // Leave 4 pt on each side of the hover capsule even at zero extra spacing.
        indicatorHeight + 2 * (4 + max(0, spacing.rounded()))
    }

    static func gridBottomInset(margin: CGFloat) -> CGFloat {
        2 * edgeInset + margin
    }

    // Replace the existing lower margin instead of stacking a second one
    // underneath. Only the bottom edge moves, even for a tall custom window.
    static func withIndicator(_ base: CGRect, in visible: CGRect, spacing: CGFloat?,
                              verticalMargin: CGFloat = 0) -> CGRect {
        guard let spacing else { return base }
        let gridBottom = base.height - gridBottomInset(margin: verticalMargin)
        let height = min(visible.height, gridBottom + indicatorFooter(spacing: spacing))
        return CGRect(x: base.minX, y: max(visible.minY, base.maxY - height),
                      width: base.width, height: height)
    }

    // Deltas are total window changes. Split them evenly around the original grid.
    static let minimumWidthDelta = -24
    static let minimumHeightDelta = -40

    static func adjusted(_ base: CGRect, in visible: CGRect, widthDelta: Int, heightDelta: Int) -> CGRect {
        let width = min(visible.width, base.width + CGFloat(max(minimumWidthDelta, widthDelta)))
        let height = min(visible.height, base.height + CGFloat(max(minimumHeightDelta, heightDelta)))
        return CGRect(x: base.midX - width / 2, y: base.midY - height / 2,
                      width: width, height: height)
    }

    private static let aspectRatio: CGFloat = 4.0 / 3.0

    // Zero means automatic. Custom limits retain the normal settings minimum;
    // only the available screen area may require a smaller window.
    static func normalizedMaximumWidth(_ value: Int) -> Int {
        value <= 0 ? 0 : max(800, value)
    }

    static func normalizedMaximumHeight(_ value: Int) -> Int {
        value <= 0 ? 0 : max(600, value)
    }

    static func minimumSize(in visibleFrame: CGRect, preferred: CGSize) -> CGSize {
        let preferredWidth = max(preferred.width, preferred.height * aspectRatio)
        let width = min(preferredWidth, fittingWidth(in: visibleFrame))
        return CGSize(width: width, height: width / aspectRatio)
    }

    static func frame(in visibleFrame: CGRect, minimum: CGSize,
                      maximumWidth: Int = 0, maximumHeight: Int = 0) -> CGRect {
        // Extra ultrawide space must not increase the height of a 4:3 launcher.
        let referenceWidth = min(visibleFrame.width, visibleFrame.height * 16.0 / 9.0)
        let minimumWidth = minimumSize(in: visibleFrame, preferred: minimum).width
        var width = min(max(referenceWidth * 0.4, minimumWidth), fittingWidth(in: visibleFrame))
        let widthLimit = normalizedMaximumWidth(maximumWidth)
        let heightLimit = normalizedMaximumHeight(maximumHeight)
        if widthLimit > 0 { width = min(width, CGFloat(widthLimit)) }
        if heightLimit > 0 { width = min(width, CGFloat(heightLimit) * aspectRatio) }
        let height = width / aspectRatio
        return CGRect(x: visibleFrame.midX - width / 2,
                      y: visibleFrame.midY - height / 2,
                      width: width, height: height)
    }

    private static func fittingWidth(in frame: CGRect) -> CGFloat {
        max(0, min(frame.width, frame.height * aspectRatio))
    }
}
