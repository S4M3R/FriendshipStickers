import SwiftUI
import SwiftData

/// "📍 Add place lore" on a sticker the user owns: finds the venue where they are now, digs up its
/// lore, restyles the art and rewrites the card, updating the same sticker in place.
struct PlaceRefreshButton: View {
    let sticker: Sticker
    let refresher: PlaceRefresher
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        VStack(spacing: Theme.Space.s) {
            if refresher.isRunning {
                HStack(spacing: Theme.Space.s) {
                    ProgressView().tint(Theme.pinkInk)
                    Text(refresher.stage)
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkInk)
                        .lineLimit(1)
                        .contentTransition(.opacity)
                }
                .padding(.vertical, Theme.Space.m)
                .padding(.horizontal, Theme.Space.l)
                .frame(maxWidth: .infinity)
                .background(Capsule().fill(Theme.pinkSoft))
                .overlay(Capsule().stroke(Theme.pink, lineWidth: 2))
                .animation(Theme.Motion.press, value: refresher.stage)
                .accessibilityIdentifier("detail.placeRefresh.progress")
            } else {
                Button { refresher.refresh(sticker, in: modelContext) } label: {
                    Text(hasLore ? "📍 Refresh with place lore" : "📍 Add place lore")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.pinkInk)
                        .padding(.vertical, Theme.Space.m)
                        .padding(.horizontal, Theme.Space.l)
                        .frame(maxWidth: .infinity)
                        .background(Capsule().fill(Theme.pinkSoft))
                        .overlay(Capsule().stroke(Theme.pink, lineWidth: 2))
                }
                .buttonStyle(BookPressStyle())
                .accessibilityIdentifier("detail.placeRefresh")
            }
            if let message = refresher.message {
                Text(message)
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.inkSecondary)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }
        }
    }

    private var hasLore: Bool { sticker.placeInfo?.hasLore == true }
}
