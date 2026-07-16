import SwiftUI
import AppKit

/// The tokenScope mark: an open scope, and one token.
///
/// Geometry is taken verbatim from the brand kit
/// (`icon/svg/tokenScope-icon-primary.svg`) — the ring arc converted to Béziers
/// by `scratchpad/arcpath.py`, max radial error 0.0125 of 128 units (0.002px at
/// menu bar size). Do not retype these numbers; regenerate from the kit.
///
/// The kit's own construction, verified rather than assumed:
///   ring    centre (64,64) r 46, stroke 18, BUTT caps, 270° from 12 to 3 o'clock
///   token   18×18 at (82,18) — its centre is 45.80 from the ring centre, i.e.
///           it sits on the ring's centreline circle, and its side equals the
///           ring's stroke width. It is the brand's spacing unit x.
///   ink     9..119 of 128 on both axes: 110² of ink, 9 units of padding a side.
///
/// Brand rules this type must not break: never rotate, never stretch, never add
/// a gradient or shadow, never move the token square.
struct BrandMark: View {
    /// Full box. Ink is the middle 110 of 128, so the mark brings its own clear
    /// space — size this to the box, not to the ring.
    var size: CGFloat = 22
    /// Ring colour. Scope Ink on light, White on dark, or the ink colour when
    /// the mark is rendered as a monochrome template.
    var ring: Color = BrandColor.scopeInk
    /// The token. Signal Blue in the primary and reverse lockups; equal to
    /// `ring` in the sanctioned mono variants.
    var token: Color = BrandColor.signalBlue

    private var u: CGFloat { size / 128 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RingShape()
                .stroke(ring, style: StrokeStyle(lineWidth: 18 * u, lineCap: .butt))
            RoundedRectangle(cornerRadius: 1.5 * u, style: .continuous)
                .fill(token)
                .frame(width: 18 * u, height: 18 * u)
                .offset(x: 82 * u, y: 18 * u)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("tokenScope")
    }
}

/// The open scope: 270° of ring, gap at the upper right where the token sits.
private struct RingShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height)
        let o = CGPoint(x: rect.midX - s / 2, y: rect.midY - s / 2)
        var p = Path()
            p.move(to: CGPoint(x: 0.500000 * s + o.x, y: 0.140625 * s + o.y))
            p.addCurve(to: CGPoint(x: 0.140625 * s + o.x, y: 0.500000 * s + o.y),
                       control1: CGPoint(x: 0.301523 * s + o.x, y: 0.140625 * s + o.y),
                       control2: CGPoint(x: 0.140625 * s + o.x, y: 0.301523 * s + o.y))
            p.addCurve(to: CGPoint(x: 0.500000 * s + o.x, y: 0.859375 * s + o.y),
                       control1: CGPoint(x: 0.140625 * s + o.x, y: 0.698477 * s + o.y),
                       control2: CGPoint(x: 0.301523 * s + o.x, y: 0.859375 * s + o.y))
            p.addCurve(to: CGPoint(x: 0.859375 * s + o.x, y: 0.500000 * s + o.y),
                       control1: CGPoint(x: 0.698477 * s + o.x, y: 0.859375 * s + o.y),
                       control2: CGPoint(x: 0.859375 * s + o.x, y: 0.698477 * s + o.y))
        return p
    }
}

extension BrandMark {
    /// The mark as a menu bar template image.
    ///
    /// MenuBarExtra's label is rendered into an NSStatusItem button, which only
    /// honours Text and Image — a live SwiftUI view there compiles, lays out as
    /// zero-width, and draws nothing. No render harness can see the menu bar, so
    /// this was only caught by screenshotting the real one. Rasterise instead.
    ///
    /// This is the kit's sanctioned mono variant: ring and token share one
    /// colour (`icon-mono-*.svg`). `isTemplate` keeps only the alpha, so the
    /// system inverts it for light and dark bars itself.
    @MainActor
    static func menuBarImage(size: CGFloat = 21) -> NSImage {
        let renderer = ImageRenderer(
            content: BrandMark(size: size, ring: .black, token: .black)
        )
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        guard let image = renderer.nsImage else { return NSImage() }
        image.isTemplate = true
        return image
    }
}
