import SwiftUI

/// The "table" under the floating processing card: a soft breathing glow, a contact shadow that
/// tightens as the card rises and spreads as it settles, and a few specks of pink glitter drifting
/// up into the card. Everything is gradients / a Canvas sampled from one clock, no animated blurs.
struct ProcessingStage: View {
    var cardSize: CGSize
    var startedAt: Date?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: reduceMotion)) { context in
            let date = context.date
            let t = date.timeIntervalSinceReferenceDate
            let pose = reduceMotion ? .rest
                : CardFloat.pose(at: date, since: startedAt, tilt: MotionManager.shared.tilt)
            let breathe = reduceMotion ? 0.5 : sin(t * 2 * .pi / 3.2) * 0.5 + 0.5

            ZStack {
                // Glow behind the card.
                RadialGradient(colors: [Theme.pink.opacity(0.75), Theme.pink.opacity(0.25), Theme.pink.opacity(0)],
                               center: .center, startRadius: 0, endRadius: 170)
                    .frame(width: 340, height: 340)
                    .scaleEffect(0.94 + 0.08 * breathe)

                contactShadow(pose: pose)

                if !reduceMotion {
                    glitter(time: t, amount: pose.amount)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func contactShadow(pose: CardFloat.Pose) -> some View {
        let rise = pose.lift / 12          // 0 resting … 1 highest
        return Ellipse()
            .fill(RadialGradient(colors: [Theme.pinkInk.opacity(0.32), Theme.pinkInk.opacity(0)],
                                 center: .center, startRadius: 0, endRadius: cardSize.width * 0.6))
            .frame(width: cardSize.width * 1.15, height: 34)
            .scaleEffect(x: 1 - 0.18 * rise, y: 1 - 0.25 * rise)
            .opacity(1 - 0.35 * rise)
            .offset(x: CGFloat(-pose.yaw) * 0.6, y: cardSize.height / 2 + 26)
    }

    /// Specks orbiting slowly and rising toward the card, twinkling. Circles only, no icons.
    private func glitter(time: Double, amount: Double) -> some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let count = 9
            for i in 0..<count {
                let seed = Double(i) * 1.618
                let life = 4.2 + Double(i % 3) * 0.9
                let p = (time / life + seed).truncatingRemainder(dividingBy: 1)   // 0…1 lifetime
                let angle = seed * 2.3 + time * 0.12
                let radius = 150 - 55 * p
                let pos = CGPoint(x: center.x + CGFloat(cos(angle) * radius),
                                  y: center.y + CGFloat(sin(angle) * radius * 0.85) - CGFloat(p * 30))
                let r = CGFloat(1.6 + Double(i % 3) * 1.1)
                let fade = sin(p * .pi) * amount
                let color = i % 2 == 0 ? Theme.pinkDeep : Theme.stickerBorder
                ctx.opacity = fade * 0.85
                ctx.fill(Path(ellipseIn: CGRect(x: pos.x - r, y: pos.y - r, width: r * 2, height: r * 2)),
                         with: .color(color))
            }
        }
        .frame(width: 340, height: 340)
    }
}
