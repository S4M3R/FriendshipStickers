import SwiftUI

/// A physical two-faced card rotating around Y. Animate `angle` (multiples of 180 land on a
/// face; 540 = one and a half spins) with `Theme.Motion.flip`.
///
/// What makes it feel like a real card rather than a flat plane:
/// - **Thickness**: stacked card-stock layers peek out when it's edge-on, so it never vanishes.
/// - **Lift**: it rises toward you mid-flip (scale + tip back) and its shadow grows and drifts.
/// - **Light**: the face darkens as it turns away and a specular band rakes across it.
/// - **Toss**: the flip axis leans slightly, so it reads as tossed rather than hinged.
/// - **Tilt**: `tilt` (-1...1) leans the whole card in screen space and is published as
///   `\.cardTilt` so faces can steer gloss and holo.
/// - **Device tilt**: pass `deviceTilt` to add `MotionManager` tilt (scaled) on top of `tilt`.
///   It's read here rather than by the caller so motion updates only re-run this view, not the
///   whole card that builds the faces. The caller still owns `MotionManager.start()/stop()`.
/// Under Reduce Motion it crossfades the faces in place.
struct FlipView<Front: View, Back: View>: View, Animatable {
    var angle: Double
    var tilt: CGSize
    var cornerRadius: CGFloat
    var thickness: CGFloat
    var castsShadow: Bool
    /// Scale for device tilt added on top of `tilt`; nil = ignore device motion.
    var deviceTilt: CGFloat?
    let front: Front
    let back: Back

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(angle: Double, tilt: CGSize = .zero, cornerRadius: CGFloat = Theme.Radius.card,
         thickness: CGFloat = 4, castsShadow: Bool = true, deviceTilt: CGFloat? = nil,
         @ViewBuilder front: () -> Front, @ViewBuilder back: () -> Back) {
        self.angle = angle
        self.tilt = tilt
        self.cornerRadius = cornerRadius
        self.thickness = thickness
        self.castsShadow = castsShadow
        self.deviceTilt = deviceTilt
        self.front = front()
        self.back = back()
    }

    var animatableData: AnimatablePair<Double, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(angle, AnimatablePair(tilt.width, tilt.height)) }
        set {
            angle = newValue.first
            tilt = CGSize(width: newValue.second.first, height: newValue.second.second)
        }
    }

    private var layers: Int { 6 }
    private let perspective: CGFloat = 0.42
    /// Slight lean of the flip axis mid-turn: the "toss". Zero when face-on, so the card
    /// always comes to rest perfectly flat on either side.
    private var flipAxis: (x: CGFloat, y: CGFloat, z: CGFloat) {
        (x: 0, y: 1, z: 0.09 * CGFloat(abs(sin(angle * .pi / 180))))
    }

    /// `tilt` plus scaled device motion (when enabled and active).
    private var effectiveTilt: CGSize {
        guard let k = deviceTilt, !reduceMotion else { return tilt }
        let motion = MotionManager.shared
        guard motion.isActive else { return tilt }
        return CGSize(width: tilt.width + motion.tilt.width * k, height: tilt.height + motion.tilt.height * k)
    }

    var body: some View {
        let tilt = effectiveTilt
        let radians = angle * .pi / 180
        let c = cos(radians), s = sin(radians)
        let edgeOn = abs(s)            // 0 face-on … 1 edge-on
        let showingBack = c < 0
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        Group {
            if reduceMotion {
                ZStack {
                    front.opacity(max(0, c))
                    back.opacity(max(0, -c))
                }
            } else {
                ZStack {
                    // Card-stock edge: the same silhouette stacked along the card's normal.
                    if edgeOn > 0.015 {
                        ForEach(1...layers, id: \.self) { i in
                            edgeLayer(i, sin: s, edgeOn: edgeOn, shape: shape)
                        }
                    }

                    ZStack {
                        front
                            .overlay { lighting(sin: s, edgeOn: edgeOn, shape: shape) }
                            .opacity(showingBack ? 0 : 1)
                            .accessibilityHidden(showingBack)
                        back
                            .overlay { lighting(sin: -s, edgeOn: edgeOn, shape: shape) }
                            .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                            .opacity(showingBack ? 1 : 0)
                            .accessibilityHidden(!showingBack)
                    }
                    .rotation3DEffect(.degrees(angle), axis: flipAxis, perspective: perspective)
                }
                // Lift: tip back and come toward the viewer while turning.
                .rotation3DEffect(.degrees(Double(edgeOn) * 7 - Double(tilt.height) * 12),
                                  axis: (x: 1, y: 0, z: 0), perspective: perspective)
                .rotation3DEffect(.degrees(Double(tilt.width) * 12), axis: (x: 0, y: 1, z: 0),
                                  perspective: perspective)
                .scaleEffect(1 + 0.07 * edgeOn)
            }
        }
        .environment(\.cardTilt, tilt)
        .shadow(color: castsShadow ? Theme.shadow.opacity(0.6) : .clear,
                radius: 3 + 4 * edgeOn, x: -tilt.width * 3, y: 3 + 4 * edgeOn)          // contact
        .shadow(color: castsShadow ? Theme.shadow : .clear,
                radius: 14 + 18 * edgeOn, x: -tilt.width * 10, y: 12 + 22 * edgeOn)   // ambient
    }

    /// One slice of card stock, pushed back along the card's normal.
    private func edgeLayer(_ i: Int, sin s: Double, edgeOn: Double, shape: RoundedRectangle) -> some View {
        let fraction = CGFloat(i) / CGFloat(layers)
        let depth = thickness * fraction
        let stock: Color = i == layers ? Theme.pinkSoft : Theme.stickerBorder
        return shape
            .fill(stock)
            .overlay(shape.fill(Theme.pinkInk.opacity(0.12 * Double(fraction))))
            .rotation3DEffect(.degrees(angle), axis: flipAxis, perspective: perspective)
            .offset(x: -depth * CGFloat(s), y: depth * 0.15 * CGFloat(edgeOn))
    }

    /// Shade on the side turning away + a specular band sweeping across as it turns.
    private func lighting(sin s: Double, edgeOn: Double, shape: RoundedRectangle) -> some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: [Theme.ink.opacity(0), Theme.ink.opacity(0.38 * edgeOn)],
                               startPoint: s > 0 ? .leading : .trailing,
                               endPoint: s > 0 ? .trailing : .leading)
                LinearGradient(stops: [
                    .init(color: Theme.stickerBorder.opacity(0), location: 0),
                    .init(color: Theme.stickerBorder.opacity(0.75), location: 0.5),
                    .init(color: Theme.stickerBorder.opacity(0), location: 1),
                ], startPoint: .leading, endPoint: .trailing)
                    .frame(width: geo.size.width * 0.45, height: geo.size.height * 1.6)
                    .rotationEffect(.degrees(18))
                    .offset(x: CGFloat(-s) * geo.size.width * 0.95)
                    .opacity(min(1, edgeOn * 1.4))
                    .blendMode(.screen)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .clipShape(shape)
        .allowsHitTesting(false)
    }
}
