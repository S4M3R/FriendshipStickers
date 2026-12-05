import SwiftUI

/// One-shot radial sparkle burst. Fires every time `trigger` changes.
/// Invisible at rest, so it can sit permanently behind/over a sticker. Skipped under Reduce Motion.
struct SparkleBurst: View {
    var trigger: Int
    var count: Int = 16
    var radius: CGFloat = 180
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            Color.clear.allowsHitTesting(false)
        } else {
            KeyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { p in
                particles(progress: p)
            } keyframes: { _ in
                // Jump to 0 then fly out; both ends render invisible.
                MoveKeyframe(0)
                CubicKeyframe(1, duration: 0.9)
            }
            .allowsHitTesting(false)
        }
    }

    private func particles(progress p: CGFloat) -> some View {
        let fade: CGFloat = p <= 0 ? 0 : (p < 0.12 ? p / 0.12 : max(0, (1 - p) / 0.88))
        let travel = 1 - pow(1 - p, 3) // ease out
        return ZStack {
            ForEach(0..<count, id: \.self) { i in
                particle(i, progress: p, travel: travel, fade: fade)
            }
        }
    }

    private func particle(_ i: Int, progress p: CGFloat, travel: CGFloat, fade: CGFloat) -> some View {
        let jitter: Double = i.isMultiple(of: 2) ? 0.15 : -0.1
        let angle: Double = Double(i) / Double(count) * 2 * Double.pi + jitter
        let spread: CGFloat = CGFloat((i * 37) % 10) / 10
        let reach: CGFloat = radius * (0.6 + 0.4 * spread)
        let dx: CGFloat = CGFloat(cos(angle)) * reach * travel
        let dy: CGFloat = CGFloat(sin(angle)) * reach * travel
        let glyph: CGFloat = 10 + CGFloat(i % 3) * 7
        let scale: CGFloat = 0.5 + (1 - p) * 0.7
        return Image(systemName: i % 3 == 0 ? "star.fill" : "sparkle")
            .font(.system(size: glyph, weight: .bold))
            .foregroundStyle(Theme.sparkleColors[i % Theme.sparkleColors.count])
            .rotationEffect(.degrees(Double(p) * 180))
            .scaleEffect(scale)
            .offset(x: dx, y: dy)
            .opacity(fade)
    }
}
