import SwiftUI

/// A few twinkling sparkles orbiting a legendary sticker. Static under Reduce Motion.
struct SparkleField: View {
    var size: CGFloat
    /// false: a still frame at t = 0 (used in grids).
    var animates: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Unit positions (-1...1) around the sticker edge + relative glyph size.
    private static let spots: [(x: CGFloat, y: CGFloat, s: CGFloat)] = [
        (-0.88, -0.7, 0.13), (0.92, -0.45, 0.1), (0.78, 0.82, 0.12), (-0.8, 0.65, 0.09), (0.1, -1.0, 0.08),
    ]

    var body: some View {
        if reduceMotion || !animates {
            sparkles(time: 0)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
                sparkles(time: ctx.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func sparkles(time t: TimeInterval) -> some View {
        ZStack {
            ForEach(Self.spots.indices, id: \.self) { i in
                let spot = Self.spots[i]
                let wave = reduceMotion ? 1 : (sin(t * 2.4 + Double(i) * 1.7) + 1) / 2
                Image(systemName: "sparkle")
                    .font(.system(size: size * spot.s, weight: .bold))
                    .foregroundStyle(i.isMultiple(of: 2) ? Theme.legendaryGold : Theme.stickerBorder)
                    .shadow(color: Theme.legendaryGold.opacity(0.8), radius: 3)
                    .scaleEffect(0.4 + 0.6 * wave)
                    .opacity(0.25 + 0.75 * wave)
                    .rotationEffect(.degrees(wave * 30))
                    .offset(x: spot.x * size * 0.5, y: spot.y * size * 0.5)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}
