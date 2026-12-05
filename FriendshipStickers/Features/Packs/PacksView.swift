import SwiftUI
import SwiftData

/// Packs tab root: carousel of unopened friend packs, empty state with a demo
/// "Get a new pack" button, the user's own packs, and a small opened-history row.
struct PacksView: View {
    @Environment(\.modelContext) private var modelContext
    // Friends' gift packs only; the user's own packs (isMine) are never openable.
    @Query(filter: #Predicate<Pack> { !$0.opened && !$0.isMine }, sort: \Pack.createdAt, order: .reverse)
    private var packs: [Pack]
    @Query(filter: #Predicate<Pack> { $0.opened && !$0.isMine }, sort: \Pack.createdAt, order: .reverse)
    private var openedPacks: [Pack]
    @Query(filter: #Predicate<Pack> { $0.isMine }, sort: \Pack.createdAt, order: .reverse)
    private var myPacks: [Pack]

    @State private var openingPack: Pack?
    @State private var showsChooser = false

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
                    if !myPacks.isEmpty { MyPacksSection(packs: myPacks) }
                    if !openedPacks.isEmpty { history }
                }
                .padding(.vertical, Theme.Space.l)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Packs")
            .fullScreenCover(item: $openingPack) { pack in
                PackOpeningView(pack: pack)
            }
            .navigationDestination(for: Pack.self) { pack in
                MyPackDetailView(pack: pack)
            }
            .sheet(isPresented: $showsChooser) {
                GetPackSheet()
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
            .padding(.vertical, Theme.Space.xxl * 1.5) // room for 3D tilt + ground shadow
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
            Text("Your friends' packs arrive daily, or grab one now")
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

    /// Opens the "who from?" chooser; the dealt pack then lands first in the carousel.
    private func dealPack() {
        PackHaptics.impact(.soft)
        showsChooser = true
    }
}

/// A 3D pack with a gentle idle bob and tilt/sway (both off under Reduce Motion).
private struct BobbingPack: View {
    let pack: Pack
    let index: Int

    var body: some View {
        Pack3DView(config: .init(fromFriend: pack.fromFriend, count: pack.stickers.count, cover: pack.coverImage,
                                 phase: Double(index) * 1.7))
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
    let container = try! ModelContainer(for: Sticker.self, Pack.self, Friend.self,
                                        configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    SeedData.seedIfNeeded(container.mainContext)
    return PacksView()
        .modelContainer(container)
        .fontDesign(.rounded)
        .preferredColorScheme(.light)
}
