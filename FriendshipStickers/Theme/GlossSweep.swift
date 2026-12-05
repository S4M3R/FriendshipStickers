import SwiftUI

/// Subtle white gloss band sweeping across a rare sticker every ~4s. Mask it to the sticker shape.
struct GlossSweep: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            Color.clear
        } else {
            GeometryReader { geo in
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
                    let phase = ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4.0)
                    let p = min(1, phase / 1.0)
                    let x = (-1.2 + 2.4 * p) * geo.size.width
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: Theme.stickerBorder.opacity(0.6), location: 0.5),
                        .init(color: .clear, location: 1),
                    ], startPoint: .leading, endPoint: .trailing)
                        .frame(width: geo.size.width * 0.3, height: geo.size.height * 2)
                        .rotationEffect(.degrees(25))
                        .position(x: geo.size.width / 2 + x, y: geo.size.height / 2)
                }
            }
            .allowsHitTesting(false)
        }
    }
}
