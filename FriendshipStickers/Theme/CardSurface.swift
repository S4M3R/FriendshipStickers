import SwiftUI
import UIKit

extension EnvironmentValues {
    /// Current tilt of the card being drawn, roughly -1...1 per axis. Set by `FlipView`;
    /// faces read it to steer gloss and holo so the light feels attached to the room.
    @Entry var cardTilt: CGSize = .zero
}

/// Physical finish for a card face: card-stock fill, faint paper grain, a gloss highlight
/// that slides opposite the tilt, and a bevelled edge (lit top-left, shaded bottom-right).
struct CardSurface<Fill: ShapeStyle>: ViewModifier {
    var fill: Fill
    var cornerRadius: CGFloat = Theme.Radius.card

    @Environment(\.cardTilt) private var tilt

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(shape.fill(fill))
            .overlay {
                PaperGrain.view
                    .blendMode(.multiply)
                    .opacity(0.35)
                    .allowsHitTesting(false)
            }
            .overlay {
                // Gloss: a soft hotspot, like a lamp reflected in laminated card.
                GeometryReader { geo in
                    RadialGradient(colors: [Theme.stickerBorder.opacity(0.28), Theme.stickerBorder.opacity(0)],
                                   center: UnitPoint(x: 0.3 - tilt.width * 0.45, y: 0.18 - tilt.height * 0.45),
                                   startRadius: 0, endRadius: max(geo.size.width, geo.size.height) * 0.45)
                }
                .blendMode(.screen)
                .allowsHitTesting(false)
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [Theme.stickerBorder.opacity(0.95), Theme.stickerBorder.opacity(0),
                                            Theme.pinkInk.opacity(0.22)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1.5)
                .allowsHitTesting(false)
            }
            .clipShape(shape)
    }
}

/// Tileable paper-grain noise, generated once.
enum PaperGrain {
    static let image: UIImage = {
        let side = 96
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        var rng = SystemRandomNumberGenerator()
        let ink = UIColor(Theme.ink)
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { ctx in
            for _ in 0..<(side * side / 3) {
                let x = Int.random(in: 0..<side, using: &rng)
                let y = Int.random(in: 0..<side, using: &rng)
                ink.withAlphaComponent(CGFloat.random(in: 0.02...0.12, using: &rng)).setFill()
                ctx.fill(CGRect(x: x, y: y, width: 1, height: 1))
            }
        }
    }()

    static var view: some View {
        Image(uiImage: image).resizable(resizingMode: .tile)
    }
}
