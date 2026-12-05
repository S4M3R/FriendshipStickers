import SwiftUI

/// "My packs": the user's own packs as static mini wrappers in a horizontal row.
/// A pack with sealed (not yet opened) stickers opens via `onOpen` (PackOpeningView);
/// otherwise tapping pushes `MyPackDetailView` (via the parent's `navigationDestination(for: Pack.self)`).
struct MyPacksSection: View {
    let packs: [Pack]
    var onOpen: (Pack) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("My packs")
                .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                .foregroundStyle(Theme.inkSecondary)
                .padding(.horizontal, Theme.Space.l)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: Theme.Space.l) {
                    ForEach(packs) { pack in
                        let sealed = pack.sealedCount
                        if sealed > 0 {
                            Button {
                                PackHaptics.selection()
                                onOpen(pack)
                            } label: { tile(pack, sealed: sealed) }
                            .buttonStyle(.plain)
                        } else {
                            NavigationLink(value: pack) { tile(pack, sealed: 0) }
                                .buttonStyle(.plain)
                                .simultaneousGesture(TapGesture().onEnded { PackHaptics.selection() })
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.vertical, Theme.Space.s)
            }
        }
    }

    private func tile(_ pack: Pack, sealed: Int) -> some View {
        VStack(spacing: Theme.Space.xs) {
            MiniPackView(pack: pack, width: 110)
                .overlay(alignment: .topTrailing) {
                    if sealed > 0 {
                        Text("\(sealed)")
                            .font(Theme.Fonts.caption.weight(.bold))
                            .foregroundStyle(Theme.stickerBorder)
                            .frame(minWidth: 26, minHeight: 26)
                            .background(Circle().fill(Theme.pinkDeep))
                            .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: 2))
                            .offset(x: 8, y: -8)
                    }
                }
            Text(pack.title)
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.pinkInk)
                .lineLimit(1)
                .frame(width: 120)
            if sealed > 0 {
                Text("\(sealed) sealed · tap to open")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkDeep)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: 120)
            }
        }
    }
}

extension Pack {
    /// Stickers still sealed inside this pack (not yet pulled into the Book).
    var sealedCount: Int { stickers.reduce(0) { $0 + ($1.inBook ? 0 : 1) } }
}
