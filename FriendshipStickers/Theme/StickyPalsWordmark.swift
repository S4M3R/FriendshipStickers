import SwiftUI

/// The "Sticky Pals" logo: chunky rounded wordmark in glossy pink with a thick white
/// die-cut outline, tilted like a hand-placed sticker. Static and cheap (no animation),
/// so it can be baked into pack art and card backs.
struct StickyPalsWordmark: View {
    var size: CGFloat = 34

    private static let text = "Sticky Pals"
    private static let fill = Color(hex: 0xE04FD0)

    var body: some View {
        let outline = max(2, size * 0.12)
        ZStack {
            // Die-cut border: white copies offset around a circle.
            ForEach(0..<12, id: \.self) { i in
                let a = Double(i) / 12 * 2 * .pi
                label.foregroundStyle(Theme.stickerBorder)
                    .offset(x: cos(a) * outline, y: sin(a) * outline)
            }
            label.foregroundStyle(Self.fill)
            // Gloss on the top half of the letters.
            label.foregroundStyle(
                LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0)],
                               startPoint: .top, endPoint: .center))
        }
        .padding(outline)
        .compositingGroup()
        .shadow(color: Theme.pinkInk.opacity(0.35), radius: size * 0.08, y: size * 0.1)
        .rotationEffect(.degrees(-4))
        .accessibilityElement()
        .accessibilityLabel(Self.text)
    }

    private var label: some View {
        Text(Self.text)
            .font(.system(size: size, weight: .black, design: .rounded))
            .kerning(-size * 0.03)
            .lineLimit(1)
            .fixedSize()
    }
}

#Preview {
    VStack(spacing: 30) {
        StickyPalsWordmark()
        StickyPalsWordmark(size: 18)
    }
    .padding(40)
    .background(Theme.background)
}
