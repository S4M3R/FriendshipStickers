import SwiftUI

/// One of the user's own packs: sealed stickers stay face-down (just a count and an Open
/// button that runs the rip/fan-out reveal); opened ones are shown in a grid.
struct MyPackDetailView: View {
    let pack: Pack

    @State private var opening = false
    @State private var selected: Sticker?

    private let columns = [GridItem(.flexible(), spacing: Theme.Space.l, alignment: .top),
                           GridItem(.flexible(), spacing: Theme.Space.l, alignment: .top)]

    private var stickers: [Sticker] {
        pack.stickers.filter(\.inBook).sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.xl) {
                MiniPackView(pack: pack, width: 120)
                    .padding(.top, Theme.Space.s)

                if pack.sealedCount > 0 { sealedBanner }

                if stickers.isEmpty {
                    Text(pack.sealedCount > 0 ? "Open it to reveal what's inside" : "No stickers yet")
                        .font(Theme.Fonts.body)
                        .foregroundStyle(Theme.inkSecondary)
                } else {
                    LazyVGrid(columns: columns, spacing: Theme.Space.xl) {
                        ForEach(Array(stickers.enumerated()), id: \.element.id) { index, sticker in
                            Button {
                                PackHaptics.selection()
                                selected = sticker
                            } label: {
                                VStack(spacing: Theme.Space.s) {
                                    StickerView(sticker: sticker, size: 140, animatesEffects: false) // grid: still foil, no per-cell motion
                                        .rotationEffect(.degrees(restingTilt(index)))
                                    Text(sticker.name)
                                        .font(Theme.Fonts.headline)
                                        .foregroundStyle(Theme.pinkInk)
                                        .lineLimit(1)
                                    RarityBadge(rarity: sticker.rarity)
                                }
                            }
                            .buttonStyle(BookPressStyle())
                        }
                    }
                    .padding(.horizontal, Theme.Space.l)
                }
            }
            .padding(.bottom, Theme.Space.xl)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(pack.title)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $opening) {
            PackOpeningView(pack: pack)
        }
        .sheet(item: $selected) { sticker in
            StickerDetailView(sticker: sticker)
        }
    }

    private var sealedBanner: some View {
        VStack(spacing: Theme.Space.m) {
            Label("\(pack.sealedCount) sealed sticker\(pack.sealedCount == 1 ? "" : "s")",
                  systemImage: "lock.fill")
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.pinkInk)
            Button {
                PackHaptics.selection()
                opening = true
            } label: {
                Label("Open pack", systemImage: "gift.fill")
            }
            .buttonStyle(PinkButtonStyle())
        }
        .padding(Theme.Space.l)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .fill(Theme.pinkSoft)
        )
        .padding(.horizontal, Theme.Space.l)
    }

    /// Small deterministic hand-placed tilt (DESIGN.md: -4°…+4°).
    private func restingTilt(_ index: Int) -> Double { [-3, 2.5, -1.5, 3.5, -4, 1][index % 6] }
}
