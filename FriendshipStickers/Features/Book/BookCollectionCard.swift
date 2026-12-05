import SwiftUI

/// One collection on the Book root: owner avatar + name, a small static fan of up to 3 collected
/// stickers (or locked silhouettes), "4 / 6 collected", a progress bar, and a holo "Complete!" when full.
struct BookCollectionCard: View {
    let section: BookAlbumSection

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                HStack(spacing: Theme.Space.s) {
                    if let avatar = section.avatar {
                        PersonAvatarView(image: avatar, size: 36)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.pinkInk)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Theme.pink))
                    }
                    Text(section.title)
                        .font(Theme.Fonts.title)
                        .foregroundStyle(Theme.pinkInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
                if section.isComplete {
                    completeBadge
                }
                Text(countLine)
                    .font(Theme.Fonts.stat)
                    .foregroundStyle(Theme.inkSecondary)
                if section.total != nil {
                    CollectionProgressBar(fraction: section.fraction, height: 8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            BookCollectionFan(section: section)
                .frame(width: 110, height: 84)

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.pinkDeep)
        }
        .padding(Theme.Space.l)
        .background {
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .fill(LinearGradient(colors: [Theme.pinkMist, Theme.pinkSoft], startPoint: .top, endPoint: .bottom))
        }
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .strokeBorder(section.isComplete
                              ? AnyShapeStyle(LinearGradient(colors: Theme.holoColors, startPoint: .topLeading, endPoint: .bottomTrailing))
                              : AnyShapeStyle(Theme.pink),
                              lineWidth: section.isComplete ? 3 : 2)
        }
        .shadow(color: Theme.shadow, radius: 8, y: 4)
        .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(section.title), \(countLine)\(section.isComplete ? ", complete" : "")")
        .accessibilityAddTraits(.isButton)
    }

    private var countLine: String {
        if let total = section.total {
            return "\(section.collected ?? 0) / \(total) collected"
        }
        let n = section.slots.count
        return n == 1 ? "1 sticker" : "\(n) stickers"
    }

    private var completeBadge: some View {
        Label("Complete!", systemImage: "checkmark.seal.fill")
            .font(Theme.Fonts.caption)
            .foregroundStyle(Theme.pinkInk)
            .padding(.horizontal, Theme.Space.s)
            .padding(.vertical, Theme.Space.xs)
            .background(Capsule().fill(LinearGradient(colors: Theme.holoColors, startPoint: .leading, endPoint: .trailing)))
            .overlay(Capsule().strokeBorder(Theme.stickerBorder, lineWidth: 1.5))
    }
}

/// Static fan of up to 3 stickers: collected ones first, else locked silhouettes.
private struct BookCollectionFan: View {
    let section: BookAlbumSection

    var body: some View {
        let have = Array(section.have.prefix(3))
        let items = have.isEmpty ? Array(section.missing.prefix(3)) : have
        let n = items.count
        ZStack {
            ForEach(Array(items.enumerated().reversed()), id: \.element.id) { i, slot in
                let pos = Double(position(i, of: n))
                item(slot, size: i == 0 ? 64 : 52)
                    .rotationEffect(.degrees(pos * 12))
                    .offset(x: pos * 26, y: abs(pos) * 6)
            }
        }
    }

    @ViewBuilder
    private func item(_ slot: BookSlot, size: CGFloat) -> some View {
        if slot.isCollected {
            StickerView(sticker: slot.sticker, size: size, animatesEffects: false)
        } else {
            BookSilhouette(original: slot.sticker, size: size)
        }
    }

    /// 0 → center, 1 → left, 2 → right.
    private func position(_ i: Int, of n: Int) -> Int {
        guard i > 0 else { return 0 }
        return i == 1 ? -1 : 1
    }
}

/// Flat faded silhouette of a missing sticker (template image), with a "?".
private struct BookSilhouette: View {
    let original: Sticker
    let size: CGFloat

    var body: some View {
        ZStack {
            if let image = StickerImageCache.image(for: original, pointSize: size) {
                Image(uiImage: image).renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(Theme.pinkDeep.opacity(0.3))
            } else {
                Circle().fill(Theme.pinkDeep.opacity(0.2))
            }
            Text("?")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.stickerBorder)
                .shadow(color: Theme.shadow, radius: 2, y: 1)
        }
        .frame(width: size, height: size)
    }
}
