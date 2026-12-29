import AppKit
import QuartzCore

/// Input uses resting geometry, never the hover or press scale. Points are in
/// the cell's parent coordinates, with page scrolling already accounted for.
final class IconHitTest {
    // Only the last bitmap under the pointer needs an alpha mask.
    private weak var source: CGImage?
    private var mask: CGContext?

    func contains(_ point: CGPoint, in cell: CALayer) -> Bool {
        let local = CGPoint(x: point.x - cell.position.x + cell.bounds.midX,
                            y: point.y - cell.position.y + cell.bounds.midY)
        guard let layers = cell.sublayers else { return false }
        if let glass = layers.first(where: { $0.name == "glass" }) {
            // Native liquid glass hides this layer but uses the same plate.
            let frame = restingFrame(glass)
            return CGPath(roundedRect: frame, cornerWidth: glass.cornerRadius,
                          cornerHeight: glass.cornerRadius, transform: nil).contains(local)
        }
        if let badge = layers.first(where: { !$0.isHidden && ($0.name == "batchSelectionCheckbox" || $0.name == "missingWarning") }),
           CGPath(ellipseIn: badge.frame, transform: nil).contains(local) { return true }
        guard let icon = layers.first(where: { $0.name == "icon" }) else { return false }
        let rect = restingFrame(icon)
        guard rect.contains(local) else { return false }
        guard let contents = icon.contents, CFGetTypeID(contents as CFTypeRef) == CGImage.typeID,
              let mask = alphaMask(for: contents as! CGImage), let data = mask.data else {
            // During asynchronous loading keep the normal macOS icon footprint.
            return rect.insetBy(dx: rect.width * 0.1, dy: rect.height * 0.1).contains(local)
        }

        // AppKit uses a bottom-left origin; the bitmap's first row is its top.
        let x = min(mask.width - 1, Int((local.x - rect.minX) / rect.width * CGFloat(mask.width)))
        let y = min(mask.height - 1, Int((local.y - rect.minY) / rect.height * CGFloat(mask.height)))
        let offset = (mask.height - 1 - y) * mask.bytesPerRow + x
        return data.load(fromByteOffset: offset, as: UInt8.self) >= 64 // ignore soft shadows
    }

    private func restingFrame(_ layer: CALayer) -> CGRect {
        CGRect(x: layer.position.x - layer.bounds.width / 2,
               y: layer.position.y - layer.bounds.height / 2,
               width: layer.bounds.width, height: layer.bounds.height)
    }

    private func alphaMask(for image: CGImage) -> CGContext? {
        if source === image { return mask }
        let side = min(256, max(image.width, image.height))
        guard let context = CGContext(data: nil, width: side, height: side,
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceGray(),
                                      bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return nil }
        let scale = CGFloat(side) / CGFloat(max(image.width, image.height))
        let w = CGFloat(image.width) * scale
        let h = CGFloat(image.height) * scale
        context.draw(image, in: CGRect(x: (CGFloat(side) - w) / 2, y: (CGFloat(side) - h) / 2,
                                       width: w, height: h))
        source = image
        mask = context
        return context
    }
}
