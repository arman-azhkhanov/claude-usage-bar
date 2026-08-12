import AppKit

/// The menu bar icon is three concentric rings drawn as "spent share" arcs —
/// no background track. Each arc starts at 12 o'clock and runs clockwise; the
/// full circle is the limit, so the swept fraction reads without a second tone.
///
/// Order, outside in: Fable weekly, 7-day, 5-hour. The most important limit
/// gets the longest (most legible) ring; the inner ring degrades first at
/// this size, which is fine for the least interesting metric.
private let iconSize: CGFloat = 18
private let ringStroke: CGFloat = 1
private let ringGap: CGFloat = 2
/// Radius of the outer ring's centerline.
private let outerRingRadius: CGFloat = 8

/// Per-ring colors for the popover sample. The menu bar icon itself stays a
/// monochrome template image so the system can tint it for menu bar state.
struct RingPalette {
    let fiveHour: NSColor
    let sevenDay: NSColor
    let fable: NSColor

    static let legend = RingPalette(
        fiveHour: .systemGreen,
        sevenDay: .systemBlue,
        fable: .systemOrange
    )
}

func renderIcon(pct5h: Double, pct7d: Double, pctFable: Double?) -> NSImage {
    let image = NSImage(size: NSSize(width: iconSize, height: iconSize), flipped: false) { _ in
        drawRings(
            center: NSPoint(x: iconSize / 2, y: iconSize / 2),
            scale: 1,
            pct5h: pct5h,
            pct7d: pct7d,
            pctFable: pctFable,
            palette: nil
        )
        return true
    }
    image.isTemplate = true
    return image
}

/// Signed-out state: a dashed outline of the outer ring.
func renderUnauthenticatedIcon() -> NSImage {
    let image = NSImage(size: NSSize(width: iconSize, height: iconSize), flipped: false) { _ in
        let center = NSPoint(x: iconSize / 2, y: iconSize / 2)
        let path = NSBezierPath()
        path.appendArc(withCenter: center, radius: outerRingRadius, startAngle: 0, endAngle: 360)
        path.lineWidth = ringStroke
        let dashPattern: [CGFloat] = [2, 2]
        path.setLineDash(dashPattern, count: 2, phase: 0)
        NSColor.black.withAlphaComponent(0.7).setStroke()
        path.stroke()
        return true
    }
    image.isTemplate = true
    return image
}

/// A magnified, colored copy of the menu bar rings for the popover legend.
func renderRingSample(pct5h: Double, pct7d: Double, pctFable: Double?, scale: CGFloat = 3) -> NSImage {
    let side = iconSize * scale
    let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
        drawRings(
            center: NSPoint(x: side / 2, y: side / 2),
            scale: scale,
            pct5h: pct5h,
            pct7d: pct7d,
            pctFable: pctFable,
            palette: .legend
        )
        return true
    }
    image.isTemplate = false
    return image
}

// MARK: - Ring drawing

private func drawRings(
    center: NSPoint,
    scale: CGFloat,
    pct5h: Double,
    pct7d: Double,
    pctFable: Double?,
    palette: RingPalette?
) {
    let stroke = ringStroke * scale
    let step = (ringStroke + ringGap) * scale
    let outer = outerRingRadius * scale

    spentArc(
        center: center, radius: outer, width: stroke,
        pct: pctFable, color: palette?.fable ?? .black
    )
    spentArc(
        center: center, radius: outer - step, width: stroke,
        pct: pct7d, color: palette?.sevenDay ?? .black
    )
    spentArc(
        center: center, radius: outer - 2 * step, width: stroke,
        pct: pct5h, color: palette?.fiveHour ?? .black
    )
}

/// Stroke the spent share of a ring, starting at 12 o'clock, clockwise.
/// A nil pct (limit not reported for this plan) draws nothing.
private func spentArc(
    center: NSPoint,
    radius: CGFloat,
    width: CGFloat,
    pct: Double?,
    color: NSColor
) {
    guard let pct, radius > 0 else { return }
    let clamped = max(0, min(1, pct))
    guard clamped > 0 else { return }

    let path = NSBezierPath()
    path.appendArc(
        withCenter: center,
        radius: radius,
        startAngle: 90,
        endAngle: 90 - 360 * CGFloat(clamped),
        clockwise: true
    )
    path.lineWidth = width
    path.lineCapStyle = .round
    color.setStroke()
    path.stroke()
}

// MARK: - Claude logo (pre-rendered 512px template PNG)

private let claudeLogoImage: NSImage? = {
    if let bundle = claudeUsageBarResourceBundle(),
       let png = bundle.url(forResource: "claude-logo", withExtension: "png") {
        return NSImage(contentsOf: png)
    }
    return nil
}()

private func drawClaudeLogo(x: CGFloat, y: CGFloat, size: CGFloat) {
    guard let logo = claudeLogoImage else { return }
    logo.draw(in: NSRect(x: x, y: y, width: size, height: size))
}
