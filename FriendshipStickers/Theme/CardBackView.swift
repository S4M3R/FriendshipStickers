import SwiftUI

/// The branded back of a collectible card (face-down cards dealt from packs).
/// White card-stock border, deep pink sunburst panel with a heart/sparkle pattern,
/// tilt-reactive holo foil, a printed frame line, and an embossed die-cut heart emblem
/// with the wordmark. Everything scales with the card's width.
struct CardBackView: View {
    var cornerRadius: CGFloat = Theme.Radius.card

    @Environment(\.cardTilt) private var tilt

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let border = max(5, w * 0.055)
            let inner = RoundedRectangle(cornerRadius: max(4, cornerRadius - border * 0.8), style: .continuous)

            ZStack {
                inner
                    .fill(RadialGradient(colors: [Theme.pinkDeep, Theme.pinkDeep, Theme.pinkInk],
                                         center: .center, startRadius: w * 0.05, endRadius: w * 0.85))
                    .overlay { Sunburst(rays: 28).opacity(0.16) }
                    .overlay { pattern(w: w).opacity(0.3) }
                    .overlay {
                        HoloShimmer(tilt: tilt, intensity: 0.26)
                            .blendMode(.overlay)
                    }
                    .overlay {
                        inner.inset(by: border * 0.55)
                            .strokeBorder(Theme.stickerBorder.opacity(0.75), lineWidth: max(1, w * 0.009))
                    }
                    .overlay { emblem(w: w) }
                    .clipShape(inner)
                    // Recessed panel: shade the top edge, catch light on the bottom.
                    .overlay {
                        inner.strokeBorder(
                            LinearGradient(colors: [Theme.pinkInk.opacity(0.45), Theme.stickerBorder.opacity(0.6)],
                                           startPoint: .top, endPoint: .bottom),
                            lineWidth: max(1, w * 0.012))
                    }
                    .padding(border)
            }
            .modifier(CardSurface(fill: Theme.stickerBorder, cornerRadius: cornerRadius))
        }
        .accessibilityHidden(true)
    }

    private func emblem(w: CGFloat) -> some View {
        let d = w * 0.5
        return VStack(spacing: w * 0.05) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Theme.pinkMist, Theme.pinkSoft],
                                         center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: d * 0.7))
                    .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: d * 0.07))
                    .overlay(Circle().inset(by: d * 0.12).strokeBorder(Theme.pink, lineWidth: d * 0.025))
                    .shadow(color: Theme.pinkInk.opacity(0.45), radius: d * 0.08, y: d * 0.05)

                // Die-cut heart sticker: white outline behind a glossy pink heart.
                ZStack {
                    Image(systemName: "heart.fill")
                        .font(.system(size: d * 0.5, weight: .black))
                        .foregroundStyle(Theme.stickerBorder)
                        .scaleEffect(1.22)
                        .shadow(color: Theme.pinkInk.opacity(0.35), radius: d * 0.03, y: d * 0.025)
                    Image(systemName: "heart.fill")
                        .font(.system(size: d * 0.5, weight: .black))
                        .foregroundStyle(LinearGradient(colors: [Theme.pink, Theme.pinkDeep],
                                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(alignment: .topLeading) {
                            Capsule()
                                .fill(Theme.stickerBorder.opacity(0.7))
                                .frame(width: d * 0.1, height: d * 0.05)
                                .rotationEffect(.degrees(-35))
                                .offset(x: d * 0.08, y: d * 0.1)
                        }
                }
                .rotationEffect(.degrees(-8))

                Image(systemName: "sparkle")
                    .font(.system(size: d * 0.16, weight: .bold))
                    .foregroundStyle(Theme.pinkDeep)
                    .offset(x: d * 0.3, y: -d * 0.28)
            }
            .frame(width: d, height: d)

            VStack(spacing: 0) {
                Text("FRIENDSHIP")
                    .font(.system(size: w * 0.085, weight: .heavy, design: .rounded))
                    .tracking(w * 0.008)
                Text("STICKERS")
                    .font(.system(size: w * 0.06, weight: .bold, design: .rounded))
                    .tracking(w * 0.03)
                    .opacity(0.85)
            }
            .foregroundStyle(Theme.stickerBorder)
            .shadow(color: Theme.pinkInk.opacity(0.5), radius: 0, y: max(0.5, w * 0.006))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        }
    }

    private func pattern(w: CGFloat) -> some View {
        Canvas { ctx, size in
            let heart = ctx.resolve(Image(systemName: "heart.fill"))
            let sparkle = ctx.resolve(Image(systemName: "sparkle"))
            let step = max(14, w * 0.13)
            let icon = step * 0.4
            var row = 0
            var y: CGFloat = step / 2
            while y < size.height + step {
                var x: CGFloat = row.isMultiple(of: 2) ? step / 2 : step
                var col = 0
                while x < size.width + step {
                    var image = (row + col).isMultiple(of: 2) ? heart : sparkle
                    image.shading = .color(Theme.pinkMist)
                    ctx.draw(image, in: CGRect(x: x - icon / 2, y: y - icon / 2, width: icon, height: icon))
                    x += step
                    col += 1
                }
                y += step * 0.86
                row += 1
            }
        }
    }
}

/// Alternating light rays from the center, like a printed starburst.
struct Sunburst: View {
    var rays: Int

    var body: some View {
        let stops: [Gradient.Stop] = (0..<rays * 2).flatMap { i -> [Gradient.Stop] in
            let start = Double(i) / Double(rays * 2)
            let end = Double(i + 1) / Double(rays * 2)
            let color = i.isMultiple(of: 2) ? Theme.stickerBorder : Theme.stickerBorder.opacity(0)
            return [.init(color: color, location: start), .init(color: color, location: end)]
        }
        AngularGradient(gradient: Gradient(stops: stops), center: .center)
            .scaleEffect(2.2)
    }
}

#Preview {
    HStack(spacing: Theme.Space.l) {
        FlipView(angle: 0, cornerRadius: Theme.Radius.card * 0.75) {
            CardBackView(cornerRadius: Theme.Radius.card * 0.75)
        } back: { Color.clear }
            .frame(width: 118, height: 170)
        FlipView(angle: 0) {
            CardBackView()
        } back: { Color.clear }
            .frame(width: 220, height: 312)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
}
