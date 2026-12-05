import SwiftUI

/// One-shot paper confetti: bursts from the center of its frame, flutters (3D flip wobble)
/// and falls with gravity and air drag. Drawn in a single `Canvas` driven by `TimelineView`,
/// with every particle's motion solved analytically from elapsed time (no per-particle views,
/// no stored simulation state). Fires each time `trigger` changes (ignores the initial 0).
/// Renders nothing under Reduce Motion.
struct ConfettiBurst: View {
    enum Size { case big, small }

    var trigger: Int
    var size: Size = .big

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?
    @State private var particles: [Particle] = []

    private static let duration: Double = 2.6

    var body: some View {
        Group {
            if let start, !reduceMotion {
                TimelineView(.animation(paused: false)) { timeline in
                    let t = timeline.date.timeIntervalSince(start)
                    Canvas { ctx, canvasSize in
                        draw(ctx, size: canvasSize, t: t)
                    }
                }
            } else {
                Color.clear
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in fire() }
    }

    private func fire() {
        guard !reduceMotion else { return }
        particles = Particle.burst(count: size == .big ? 150 : 60, power: size == .big ? 1 : 0.7)
        start = .now
        let s = start
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(Self.duration + 0.1))
            if start == s { start = nil } // stop the timeline once it's done
        }
    }

    private func draw(_ ctx: GraphicsContext, size: CGSize, t: Double) {
        guard t >= 0, t < Self.duration else { return }
        let origin = CGPoint(x: size.width / 2, y: size.height / 2)
        let fadeStart = Self.duration - 0.6
        for p in particles {
            let local = t - p.delay
            guard local > 0 else { continue }
            // Velocity decays toward terminal fall speed: v(t) = vt + (v0 - vt)e^{-kt}.
            let e = exp(-p.drag * local)
            let x = p.vx / p.drag * (1 - e) + sin(local * p.swayFreq + p.phase) * p.sway
            let vt = Particle.gravity / p.drag
            let y = vt * local + (p.vy - vt) / p.drag * (1 - e)
            let alpha = local < 0.05 ? local / 0.05 : (t > fadeStart ? max(0, (Self.duration - t) / 0.6) : 1)

            var c = ctx
            c.opacity = alpha
            c.translateBy(x: origin.x + x, y: origin.y + y)
            c.rotate(by: .radians(p.spin * local + p.phase))
            // Flutter: squash one axis with a cosine, like a paper flake flipping in 3D.
            let flip = cos(local * p.flipSpeed + p.phase)
            c.scaleBy(x: 1, y: max(0.08, abs(flip)))
            // Back side of the paper is a touch darker.
            let color = flip >= 0 ? p.color : p.color.opacity(0.75)
            let rect = CGRect(x: -p.w / 2, y: -p.h / 2, width: p.w, height: p.h)
            let path = p.isCircle ? Path(ellipseIn: rect) : Path(rect)
            c.fill(path, with: .color(color))
        }
    }
}

private struct Particle {
    static let gravity: Double = 900 // pt/s², tuned for a lively but readable fall

    var vx, vy, drag: Double
    var sway, swayFreq, phase: Double
    var spin, flipSpeed: Double
    var w, h: Double
    var isCircle: Bool
    var color: Color
    var delay: Double

    static let palette: [Color] = [
        Theme.pink, Theme.pink, Theme.pinkDeep, Theme.legendaryGold, Theme.legendaryGold,
        Theme.stickerBorder,
    ] + Theme.holoColors.dropLast()

    static func burst(count: Int, power: Double) -> [Particle] {
        (0..<count).map { i in
            // Mostly upward cone, some spray sideways.
            let angle = -Double.pi / 2 + Double.random(in: -1.25...1.25)
            let speed = Double.random(in: 450...1150) * power
            let circle = Double.random(in: 0...1) < 0.3
            let w = circle ? Double.random(in: 7...10) : Double.random(in: 7...12)
            return Particle(
                vx: cos(angle) * speed,
                vy: sin(angle) * speed,
                drag: Double.random(in: 1.6...2.6),
                sway: Double.random(in: 8...26),
                swayFreq: Double.random(in: 3...6),
                phase: Double.random(in: 0...(2 * .pi)),
                spin: Double.random(in: -6...6),
                flipSpeed: Double.random(in: 6...14),
                w: w,
                h: circle ? w : w * Double.random(in: 1.4...2.0),
                isCircle: circle,
                color: palette[i % palette.count],
                delay: Double.random(in: 0...0.08)
            )
        }
    }
}

#Preview {
    struct Demo: View {
        @State private var n = 0
        var body: some View {
            ZStack {
                Theme.background.ignoresSafeArea()
                ConfettiBurst(trigger: n).ignoresSafeArea()
                Button("Pop") { n += 1 }.buttonStyle(PinkButtonStyle())
            }
        }
    }
    return Demo()
}
