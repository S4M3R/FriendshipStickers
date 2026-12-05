import SwiftUI

/// Rainbow holo foil layer. Place it as an overlay and mask it to the sticker/card shape.
/// Driven by an explicit `tilt` (e.g. a drag) if given, otherwise by `MotionManager` device tilt,
/// otherwise (simulator / no motion) by an idle sweep every 3s. Static under Reduce Motion.
struct HoloShimmer: View {
    var tilt: CGSize? = nil
    var intensity: Double = 0.5
    /// Still foil (no motion, no timeline): for grids where many shimmers would be on screen.
    var isStatic: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let motion = MotionManager.shared

    var body: some View {
        GeometryReader { geo in
            Group {
                if reduceMotion || isStatic {
                    foil(offset: CGSize(width: 0.3, height: -0.2), band: 2, rotation: 0, size: geo.size)
                } else if let tilt {
                    foil(offset: tilt, band: tilt.width * 1.2 - tilt.height * 0.4, rotation: 0, size: geo.size)
                } else if motion.isActive {
                    foil(offset: motion.tilt,
                         band: motion.tilt.width * 1.2 - motion.tilt.height * 0.6,
                         rotation: 0, size: geo.size)
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
                        let t = ctx.date.timeIntervalSinceReferenceDate
                        foil(offset: CGSize(width: sin(t * 0.8) * 0.4, height: cos(t * 0.6) * 0.3),
                             band: HoloShimmer.idleSweep(t), rotation: t * 25, size: geo.size)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { if !isStatic { motion.start() } }
        .onDisappear { if !isStatic { motion.stop() } }
    }

    /// Band position: sweeps -1.5 → 1.5 over 1.1s, then rests off the shape until the 3s loop restarts.
    static func idleSweep(_ t: TimeInterval) -> CGFloat {
        let phase = t.truncatingRemainder(dividingBy: 3.0)
        guard phase < 1.1 else { return 2 }
        let p = phase / 1.1
        let eased = p * p * (3 - 2 * p)
        return CGFloat(-1.5 + 3 * eased)
    }

    private func foil(offset: CGSize, band: CGFloat, rotation: Double, size: CGSize) -> some View {
        let k = max(size.width, size.height) * 0.375 // ~60pt at a 160pt sticker
        return ZStack {
            AngularGradient(colors: Theme.holoColors, center: .center,
                            angle: .degrees(Double(offset.width) * 120 + rotation))
                .scaleEffect(1.8)
                .offset(x: offset.width * k, y: offset.height * k)
                .opacity(intensity)
            LinearGradient(stops: [
                .init(color: .clear, location: 0.0),
                .init(color: Theme.stickerBorder.opacity(0.8), location: 0.5),
                .init(color: .clear, location: 1.0),
            ], startPoint: .leading, endPoint: .trailing)
                .frame(width: size.width * 0.35, height: size.height * 2)
                .rotationEffect(.degrees(25))
                .offset(x: band * size.width * 0.6)
                .opacity(min(1, intensity * 1.4))
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }
}
