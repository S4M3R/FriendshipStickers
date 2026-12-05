import SwiftUI

/// The captured photo in flight: full-bleed when frozen, a white-bordered sticker card once landed.
/// Its frame is driven by `matchedGeometryEffect` (`fullID` -> `slotID`) in `CaptureView`.
///
/// Once it's a card it comes alive while the sticker is generated: it floats and sways in
/// perspective (plus device tilt), shows its card-stock thickness, a specular band rakes across
/// it with the rotation, and a holo scan sweeps the photo ("being turned into a sticker") while
/// the die-cut line breathes. Reduce Motion: flat and still, with only a soft holo fade.
struct CaptureCard: View {
    static let fullID = "captureCard.full"
    static let slotID = "captureCard.slot"
    static let slotSize = CGSize(width: 170, height: 214)

    let image: UIImage
    /// false: full screen, no border. true: card with thick white sticker border + shadow.
    let isCard: Bool
    /// Freezes the float/scan clock (e.g. while the reveal covers the processing screen).
    var isPaused = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landedAt: Date?

    private let borderWidth: CGFloat = 9
    private let thickness: CGFloat = 8
    /// Each layer is two 3D-transformed shapes per frame; 3 still reads as solid card stock.
    private let edgeLayers = 3
    private let perspective: CGFloat = 0.45

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: !isCard || isPaused)) { context in
            let date = context.date
            let pose = (isCard && !reduceMotion)
                ? CardFloat.pose(at: date, since: landedAt, tilt: MotionManager.shared.tilt)
                : .rest
            card(pose: pose, time: date.timeIntervalSinceReferenceDate,
                 amount: isCard ? CardFloat.ramp(at: date, since: landedAt) : 0)
        }
        .accessibilityHidden(true)
        .onAppear { if isCard { markLanded() } }
        .onChange(of: isCard) { _, card in
            if card { markLanded() } else { landedAt = nil }
        }
    }

    private func markLanded() {
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { landedAt = .now }
    }

    // MARK: - Card

    private func card(pose: CardFloat.Pose, time: Double, amount: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: isCard ? Theme.Radius.card : 0, style: .continuous)
        let yaw = pose.yaw * .pi / 180, pitch = pose.pitch * .pi / 180

        return ZStack {
            // Card-stock edge: the silhouette stacked behind the face along its normal.
            if isCard, pose.amount > 0.01 {
                ForEach(1...edgeLayers, id: \.self) { i in
                    let f = CGFloat(i) / CGFloat(edgeLayers)
                    let depth = thickness * f
                    shape
                        .fill(i == edgeLayers ? Theme.pinkSoft : Theme.stickerBorder)
                        .overlay(shape.fill(Theme.pinkInk.opacity(0.16 * Double(f))))
                        .modifier(CardTilt3D(yaw: pose.yaw, pitch: pose.pitch, perspective: perspective))
                        .offset(x: -depth * CGFloat(sin(yaw)), y: depth * CGFloat(sin(pitch)))
                }
            }

            face(shape: shape, pose: pose, time: time, amount: amount)
                .modifier(CardTilt3D(yaw: pose.yaw, pitch: pose.pitch, perspective: perspective))
        }
        .offset(y: -pose.lift)
        // No `.shadow` here: a shadow on this animated 3D group (with a radius changing every
        // frame) forced an offscreen render pass per frame. ProcessingStage's contact shadow
        // grounds the card instead.
    }

    private func face(shape: RoundedRectangle, pose: CardFloat.Pose, time: Double, amount: Double) -> some View {
        Color.clear
            .overlay(
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            )
            .overlay {
                if isCard {
                    if reduceMotion {
                        holoFade(time: time)
                    } else {
                        HoloScan(time: time).opacity(amount)
                    }
                }
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(Theme.stickerBorder, lineWidth: isCard ? borderWidth : 0))
            .overlay {
                if isCard { dieCutLine(shape: shape, time: time, amount: amount) }
            }
            .overlay {
                if isCard && !reduceMotion { gloss(pose: pose, shape: shape) }
            }
            .overlay {
                // Bevel: lit top-left rim, shaded bottom-right, like CardSurface.
                if isCard {
                    shape.strokeBorder(
                        LinearGradient(colors: [Theme.stickerBorder, Theme.stickerBorder.opacity(0),
                                                Theme.pinkInk.opacity(0.25)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1.5)
                }
            }
    }

    /// The die-cut line just inside the white border, breathing pink while the sticker is cut.
    private func dieCutLine(shape: RoundedRectangle, time: Double, amount: Double) -> some View {
        let breathe = reduceMotion ? 0.5 : (sin(time * 2 * .pi / 1.6) * 0.5 + 0.5)
        return RoundedRectangle(cornerRadius: max(0, Theme.Radius.card - borderWidth), style: .continuous)
            .strokeBorder(Theme.pinkDeep, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4],
                                                             dashPhase: reduceMotion ? 0 : CGFloat(time * 14)))
            .padding(borderWidth - 1)
            .opacity((0.35 + 0.5 * breathe) * max(amount, reduceMotion ? 1 : 0))
            .allowsHitTesting(false)
    }

    /// Specular band + hotspot that slide opposite the rotation, so the light feels fixed in the room.
    private func gloss(pose: CardFloat.Pose, shape: RoundedRectangle) -> some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let sx = CGFloat(pose.yaw / 16), sy = CGFloat((pose.pitch - 6) / 12)
            ZStack {
                RadialGradient(colors: [Theme.stickerBorder.opacity(0.28), Theme.stickerBorder.opacity(0)],
                               center: UnitPoint(x: 0.3 - sx * 0.4, y: 0.2 + sy * 0.4),
                               startRadius: 0, endRadius: max(w, h) * 0.5)
                LinearGradient(stops: [
                    .init(color: Theme.stickerBorder.opacity(0), location: 0),
                    .init(color: Theme.stickerBorder.opacity(0.42), location: 0.5),
                    .init(color: Theme.stickerBorder.opacity(0), location: 1),
                ], startPoint: .leading, endPoint: .trailing)
                .frame(width: w * 0.35, height: h * 1.6)
                .rotationEffect(.degrees(22))
                .offset(x: -sx * w * 0.75 + w * 0.1, y: sy * h * 0.2)
            }
            .frame(width: w, height: h)
            .opacity(pose.amount)
        }
        // Plain alpha blending (was `.screen`): blend modes need an offscreen pass every frame.
        .clipShape(shape)
        .allowsHitTesting(false)
    }

    /// Reduce Motion: no sweep, just a gentle holo wash fading in and out.
    private func holoFade(time: Double) -> some View {
        LinearGradient(colors: Theme.holoColors, startPoint: .topLeading, endPoint: .bottomTrailing)
            .blendMode(.overlay)
            .opacity(0.15 + 0.15 * sin(time * 2 * .pi / 2.4))
            .allowsHitTesting(false)
    }
}
