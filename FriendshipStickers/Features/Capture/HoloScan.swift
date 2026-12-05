import SwiftUI

/// A holo foil band sweeping diagonally across the photo, then resting: reads as the photo
/// being scanned and laminated into a sticker. Pure gradients, sampled from `time`.
struct HoloScan: View {
    var time: Double
    var period: Double = 2.6
    /// Fraction of each period spent sweeping; the rest is a pause.
    var sweepFraction: Double = 0.62

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let p = time.truncatingRemainder(dividingBy: period) / period
            let s = min(1, p / sweepFraction)
            let eased = s * s * (3 - 2 * s)
            let x = (-0.9 + 1.8 * eased) * w
            let visible = p < sweepFraction ? sin(s * .pi) : 0

            ZStack {
                // Foil tint trailing the band.
                LinearGradient(colors: Theme.holoColors, startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * 0.7, height: h * 1.8)
                    .mask(
                        LinearGradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.55),
                            .init(color: .black, location: 0.85),
                            .init(color: .clear, location: 1),
                        ], startPoint: .leading, endPoint: .trailing)
                    )
                    .blendMode(.overlay)
                // Bright leading edge of the scan.
                LinearGradient(stops: [
                    .init(color: Theme.stickerBorder.opacity(0), location: 0),
                    .init(color: Theme.stickerBorder.opacity(0.85), location: 0.5),
                    .init(color: Theme.stickerBorder.opacity(0), location: 1),
                ], startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * 0.12, height: h * 1.8)
                    .offset(x: w * 0.3)
                    .blendMode(.screen)
            }
            .rotationEffect(.degrees(20))
            .offset(x: x)
            .frame(width: w, height: h)
            .opacity(visible)
        }
        .allowsHitTesting(false)
    }
}
