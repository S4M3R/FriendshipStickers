import SwiftUI

/// Real-3D foil pack. Drop-in for `PackWrapperView`: it takes the same
/// `PackWrapperView.width × height` in layout, but renders into a larger transparent
/// canvas (`canvasPadding` on every side) so tilting, bobbing and the tear fly-off
/// aren't clipped. Taps land on the pack's layout rect.
struct Pack3DView: View {
    var config: PackSceneView.Config
    /// Extra render space around the pack, in points.
    var canvasPadding: CGFloat = 60
    var showsGroundShadow = true

    private let W = PackWrapperView.width
    private let H = PackWrapperView.height

    var body: some View {
        ZStack {
            if showsGroundShadow {
                Ellipse()
                    .fill(Theme.shadow)
                    .frame(width: W * 0.75, height: 20)
                    .blur(radius: 9)
                    .offset(y: H / 2 + 16)
                    .opacity(config.bodyGone ? 0 : 1)
                    .animation(.easeIn(duration: 0.3), value: config.bodyGone)
            }
            PackSceneView(config: config)
                .frame(width: W + canvasPadding * 2, height: H + canvasPadding * 2)
                .allowsHitTesting(false)
        }
        .frame(width: W, height: H)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sticker pack from \(config.fromFriend), \(config.count) stickers")
    }
}

#Preview {
    Pack3DView(config: .init(fromFriend: "Maria", count: 3, showsTearLine: true, tearProgress: 0.4))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
}
