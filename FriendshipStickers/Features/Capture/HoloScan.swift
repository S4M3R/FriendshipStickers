import SwiftUI

/// A holo foil band sweeping diagonally across the photo, then resting: reads as the photo
/// being scanned and laminated into a sticker. Pure gradients, sampled from `time`.
struct HoloScan: View {
    var time: Double
    var period: Double = 2.6
    /// Fraction of each period spent sweeping; the rest is a pause.
    var sweepFraction: Double = 0.62

    /// Holo colors at ~40% with a clear lead-in/out (what the old mask did), computed once.
    private static let foilStops: [Gradient.Stop] = {
        let colors = Theme.holoColors
        let n = max(1, colors.count - 1)
        var stops: [Gradient.Stop] = [.init(color: .clear, location: 0)]
        for (i, c) in colors.enumerated() {
            let fade = i == 0 || i == n ? 0.15 : 0.4
            stops.append(.init(color: c.opacity(fade), location: 0.12 + 0.76 * Double(i) / Double(n)))
        }
        stops.append(.init(color: .clear, location: 1))
        return stops
    }()

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let p = time.truncatingRemainder(dividingBy: period) / period
            let s = min(1, p / sweepFraction)
            let eased = s * s * (3 - 2 * s)
            let x = (-0.9 + 1.8 * eased) * w
            let visible = p < sweepFraction ? sin(s * .pi) : 0

            ZStack {
                // Foil tint trailing the band. Fades at both ends via its own opacity stops and is
                // alpha-blended: the old `.mask` + `.overlay`/`.screen` blend modes each cost an
                // offscreen render pass per frame on the moving 3D card.
                LinearGradient(stops: Self.foilStops, startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * 0.7, height: h * 1.8)
                // Bright leading edge of the scan.
                LinearGradient(stops: [
                    .init(color: Theme.stickerBorder.opacity(0), location: 0),
                    .init(color: Theme.stickerBorder.opacity(0.7), location: 0.5),
                    .init(color: Theme.stickerBorder.opacity(0), location: 1),
                ], startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * 0.12, height: h * 1.8)
                    .offset(x: w * 0.3)
            }
            .rotationEffect(.degrees(20))
            .offset(x: x)
            .frame(width: w, height: h)
            .opacity(visible)
        }
        .allowsHitTesting(false)
    }
}
