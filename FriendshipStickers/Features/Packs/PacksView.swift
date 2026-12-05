import SwiftUI
import SwiftData

/// Packs tab root: carousel of unopened friend packs, empty state with a demo
/// "Get a new pack" button, and the user's own packs.
struct PacksView: View {
    @Environment(\.modelContext) private var modelContext
    // Friends' gift packs only; the user's own packs (isMine) open from the "My packs" row.
    @Query(filter: #Predicate<Pack> { !$0.opened && !$0.isMine }, sort: \Pack.createdAt, order: .reverse)
    private var packs: [Pack]
    @Query(filter: #Predicate<Pack> { $0.isMine }, sort: \Pack.createdAt, order: .reverse)
    private var myPacks: [Pack]

    @State private var openingPack: Pack?
    @State private var showsChooser = false
    @State private var outOfCredits: String?
    @State private var outOfCreditsTask: Task<Void, Never>?
    private let credits = PackCredits.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    CreditsPill()
                        .padding(.horizontal, Theme.Space.l)
                    if packs.isEmpty {
                        emptyState
                    } else {
                        Text(packs.count == 1 ? "1 pack waiting for you" : "\(packs.count) packs waiting for you")
                            .font(Theme.Fonts.headline)
                            .foregroundStyle(Theme.inkSecondary)
                            .padding(.horizontal, Theme.Space.l)
                        carousel
                        VStack(spacing: Theme.Space.s) {
                            Button(action: dealPack) {
                                Label("Get a new pack · 1 credit", systemImage: "plus")
                            }
                            .buttonStyle(.plain)
                            .font(Theme.Fonts.headline)
                            .foregroundStyle(credits.canRedeem ? Theme.pinkDeep : Theme.inkSecondary)
                            outOfCreditsNote
                        }
                        .frame(maxWidth: .infinity)
                    }
                    if !myPacks.isEmpty { MyPacksSection(packs: myPacks, onOpen: { openingPack = $0 }) }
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
                Label("Get a new pack · 1 credit", systemImage: "sparkles")
            }
            .buttonStyle(PinkButtonStyle())
            .opacity(credits.canRedeem ? 1 : 0.5)
            .padding(.top, Theme.Space.s)
            outOfCreditsNote
        }
        .padding(.horizontal, Theme.Space.xl)
        .padding(.top, Theme.Space.xxl)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var outOfCreditsNote: some View {
        if let outOfCredits {
            Text(outOfCredits)
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.pinkInk)
                .padding(.vertical, Theme.Space.xs)
                .padding(.horizontal, Theme.Space.m)
                .background(Capsule().fill(Theme.pinkSoft))
                .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    /// Opens the "who from?" chooser (it spends the credit); the dealt pack then lands first
    /// in the carousel. With 0 credits, says when the next one arrives instead.
    private func dealPack() {
        guard credits.canRedeem else {
            PackHaptics.impact(.rigid)
            let wait = credits.nextCreditDate.map { PackCredits.countdown(to: $0, from: .now) } ?? "a bit"
            withAnimation(Theme.Motion.press) { outOfCredits = "Out of credits. Next one in \(wait)" }
            outOfCreditsTask?.cancel()
            outOfCreditsTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled else { return }
                withAnimation(Theme.Motion.press) { outOfCredits = nil }
            }
            return
        }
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
