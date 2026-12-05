import SwiftUI

/// The Book's cover: a fanned stack of your best collected stickers next to the collection progress.
/// Static: thumbnails with still foil, no animation loop.
struct BookCover: View {
    /// Collected stickers to fan out (already picked: rarest/newest first, up to 5).
    let highlights: [Sticker]
    let progress: CollectionProgress
    let shiny: Int

    var body: some View {
        HStack(spacing: Theme.Space.l) {
            fan
                .frame(width: 150, height: 120)
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text("My collection")
                    .captionStyle()
                    .foregroundStyle(Theme.pinkDeep)
                Text("\(progress.collected)/\(progress.total)")
                    .font(Theme.Fonts.display)
                    .foregroundStyle(Theme.pinkInk)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("\(progress.percent)% collected")
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                CollectionProgressBar(fraction: progress.fraction)
                    .padding(.top, Theme.Space.xs)
                if shiny > 0 {
                    Label("\(shiny) shiny", systemImage: "sparkles")
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkDeep)
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Theme.Space.l)
        .background {
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .fill(LinearGradient(colors: [Theme.pinkMist, Theme.pinkSoft], startPoint: .top, endPoint: .bottom))
        }
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .strokeBorder(Theme.pink, lineWidth: 2)
        }
        .shadow(color: Theme.shadow, radius: 10, y: 6)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var fan: some View {
        if highlights.isEmpty {
            ZStack {
                Circle().fill(Theme.pink.opacity(0.5)).frame(width: 100, height: 100)
                Image(systemName: "sparkles")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.pinkInk)
            }
        } else {
            let n = highlights.count
            ZStack {
                // Rarest sticker drawn last, on top, in the middle.
                ForEach(Array(highlights.enumerated().reversed()), id: \.element.id) { i, s in
                    let slot = Double(fanSlot(i, of: n))
                    StickerView(sticker: s, size: i == 0 ? 84 : 66, animatesEffects: false)
                        .rotationEffect(.degrees(slot * 11))
                        .offset(x: slot * 24, y: abs(slot) * 8)
                }
            }
        }
    }

    /// 0 → center, 1 → left, 2 → right, 3 → far left, 4 → far right.
    private func fanSlot(_ i: Int, of n: Int) -> Int {
        guard i > 0 else { return 0 }
        let step = (i + 1) / 2
        return i.isMultiple(of: 2) ? step : -step
    }
}
