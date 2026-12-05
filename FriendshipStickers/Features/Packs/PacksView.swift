import SwiftUI
import SwiftData

/// Packs tab root: carousel of unopened friend packs, empty state with a demo
/// "Get a new pack" button, and a small opened-history row.
struct PacksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Pack> { !$0.opened }, sort: \Pack.createdAt, order: .reverse)
    private var packs: [Pack]
    @Query(filter: #Predicate<Pack> { $0.opened }, sort: \Pack.createdAt, order: .reverse)
    private var openedPacks: [Pack]

    @State private var openingPack: Pack?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    if packs.isEmpty {
                        emptyState
                    } else {
                        Text(packs.count == 1 ? "1 pack waiting for you" : "\(packs.count) packs waiting for you")
                            .font(Theme.Fonts.headline)
                            .foregroundStyle(Theme.inkSecondary)
                            .padding(.horizontal, Theme.Space.l)
                        carousel
                        Button(action: dealPack) {
                            Label("Get a new pack", systemImage: "plus")
                        }
                        .buttonStyle(.plain)
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.pinkDeep)
                        .frame(maxWidth: .infinity)
                    }
                    if !openedPacks.isEmpty { history }
                }
                .padding(.vertical, Theme.Space.l)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Packs")
            .fullScreenCover(item: $openingPack) { pack in
                PackOpeningView(pack: pack)
            }
        }
    }

    // MARK: Sections

    private var carousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: Theme.Space.xl) {
                ForEach(Array(packs.enumerated()), id: \.element.id) { index, pack in
                    Button {
                        PackHaptics.selection()
                        openingPack = pack
                    } label: {
                        BobbingPack(pack: pack, index: index)
                    }
                    .buttonStyle(PackPressStyle())
                }
            }
            .padding(.horizontal, Theme.Space.xl)
            .padding(.vertical, Theme.Space.xl)
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Space.l) {
            ZStack {
                Circle().fill(Theme.pinkSoft).frame(width: 140, height: 140)
                Image(systemName: "gift.fill")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(Theme.pinkDeep)
            }
            Text("All caught up")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
            Text("Your friends' packs arrive daily")
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
            Button(action: dealPack) {
                Label("Get a new pack", systemImage: "sparkles")
            }
            .buttonStyle(PinkButtonStyle())
            .padding(.top, Theme.Space.s)
        }
        .padding(.horizontal, Theme.Space.xl)
        .padding(.top, Theme.Space.xxl)
        .frame(maxWidth: .infinity)
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("Opened")
                .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                .foregroundStyle(Theme.inkSecondary)
                .padding(.horizontal, Theme.Space.l)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Space.s) {
                    ForEach(openedPacks.prefix(12)) { pack in
                        HStack(spacing: Theme.Space.xs) {
                            Image(systemName: "envelope.open.fill")
                            Text(pack.fromFriend)
                        }
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkInk)
                        .padding(.horizontal, Theme.Space.m).padding(.vertical, Theme.Space.s)
                        .background(Capsule().fill(Theme.pinkMist))
                        .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 1))
                    }
                }
                .padding(.horizontal, Theme.Space.l)
            }
        }
    }

    private func dealPack() {
        PackHaptics.impact(.soft)
        withAnimation(Theme.Motion.fan) {
            _ = PackDealer.dealNewPack(in: modelContext)
        }
    }
}

/// A pack wrapper with a gentle idle bob (off under Reduce Motion).
private struct BobbingPack: View {
    let pack: Pack
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var up = false

    var body: some View {
        PackWrapperView(fromFriend: pack.fromFriend, count: pack.stickers.count)
            .shadow(color: Theme.shadow, radius: 12, y: 10)
            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -2 : 2))
            .offset(y: up ? -6 : 6)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)
                    .delay(Double(index) * 0.3)) {
                    up = true
                }
            }
    }
}

private struct PackPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}

#Preview {
    let container = try! ModelContainer(for: Sticker.self, Pack.self,
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    SeedData.seedIfNeeded(container.mainContext)
    return PacksView()
        .modelContainer(container)
        .fontDesign(.rounded)
        .preferredColorScheme(.light)
}
