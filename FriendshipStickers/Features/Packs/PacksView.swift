import SwiftUI
import SwiftData

/// Packs tab root: themed header with credits, one featured live 3D pack (first sponsor pack),
/// then "Sponsor packs" and "From friends" rows of static tiles, the get-pack card, and "My packs".
///
/// Perf: only the featured pack is a live SceneKit view. Every tile is a cached bitmap
/// (`PackArtCache`), so the tab no longer runs ten 60fps SCNViews + device motion at once.
struct PacksView: View {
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
        let sponsorNames = SponsorSeed.sponsorNames
        let order = SponsorSeed.sponsorOrder
        let sponsorPacks = packs.filter { sponsorNames.contains($0.fromFriend) }
            .sorted { (order.firstIndex(of: $0.fromFriend) ?? .max) < (order.firstIndex(of: $1.fromFriend) ?? .max) }
        let friendPacks = packs.filter { !sponsorNames.contains($0.fromFriend) }
        let featured = sponsorPacks.first ?? friendPacks.first
        let otherSponsors = sponsorPacks.filter { $0.id != featured?.id }
        let otherFriends = friendPacks.filter { $0.id != featured?.id }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.xl) {
                    header
                    if let featured {
                        hero(featured, total: packs.count)
                        getPack
                        if !otherSponsors.isEmpty { row("Sponsor packs", packs: otherSponsors) }
                        if !otherFriends.isEmpty { row("From friends", packs: otherFriends) }
                    } else {
                        emptyState
                    }
                    if !myPacks.isEmpty { MyPacksSection(packs: myPacks, onOpen: { openingPack = $0 }) }
                }
                .padding(.bottom, Theme.Space.xxl)
            }
            .background(Theme.background.ignoresSafeArea())
            // Nav bar is hidden: keep content from scrolling under the status bar text.
            .safeAreaInset(edge: .top, spacing: 0) {
                Color.clear.frame(height: 0).background(Theme.pinkMist)
            }
            .toolbar(.hidden, for: .navigationBar)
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

    private var header: some View {
        HStack(alignment: .center) {
            Text("Packs")
                .font(Theme.Fonts.display)
                .foregroundStyle(Theme.pinkInk)
            Spacer(minLength: Theme.Space.s)
            VStack(alignment: .trailing, spacing: Theme.Space.xs) {
                CreditsPill(compact: true)
                    .accessibilityIdentifier("packs.credits")
                NextCreditCaption()
                    .padding(.trailing, Theme.Space.s)
            }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.l)
    }

    /// The one live 3D pack on the tab.
    private func hero(_ pack: Pack, total: Int) -> some View {
        VStack(spacing: Theme.Space.m) {
            Button {
                PackHaptics.selection()
                openingPack = pack
            } label: {
                Pack3DView(config: .init(fromFriend: pack.fromFriend, count: pack.stickers.count,
                                         cover: pack.coverImage))
                    // The SceneKit art is baked when the view is made; a new featured pack
                    // must get a fresh scene, or it keeps showing the previous pack's art.
                    .id(pack.id)
            }
            .buttonStyle(PackPressStyle())
            .accessibilityIdentifier("packs.carousel.\(pack.fromFriend)")
            .padding(.top, Theme.Space.xl)
            .padding(.bottom, Theme.Space.l) // ground shadow

            VStack(spacing: Theme.Space.xs) {
                Text("Tap to rip it open")
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                Text("From \(pack.fromFriend) · \(total == 1 ? "1 pack" : "\(total) packs") waiting")
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var getPack: some View {
        VStack(spacing: Theme.Space.s) {
            GetPackCard(action: dealPack)
            outOfCreditsNote
        }
        .padding(.horizontal, Theme.Space.l)
    }

    private func row(_ title: String, packs: [Pack]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
                Text(title)
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                Text("\(packs.count)")
                    .font(Theme.Fonts.stat)
                    .foregroundStyle(Theme.pinkInk)
                    .padding(.horizontal, Theme.Space.s).padding(.vertical, 2)
                    .background(Capsule().fill(Theme.pinkSoft))
            }
            .padding(.horizontal, Theme.Space.l)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: Theme.Space.l) {
                    ForEach(packs) { pack in
                        Button {
                            PackHaptics.selection()
                            openingPack = pack
                        } label: {
                            PackTileView(pack: pack)
                        }
                        .buttonStyle(PackPressStyle())
                        .accessibilityIdentifier("packs.carousel.\(pack.fromFriend)")
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.vertical, Theme.Space.s)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Space.l) {
            Image("IllustrationAllCaughtUp")
                .resizable()
                .scaledToFit()
                .frame(width: 140, height: 140)
                .accessibilityHidden(true)
            Text("All caught up")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
            Text("Your friends' packs arrive daily, or grab one now")
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
            GetPackCard(action: dealPack)
                .padding(.top, Theme.Space.s)
            outOfCreditsNote
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.xl)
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

    /// Opens the "who from?" chooser (it spends the credit). With 0 credits, says when the
    /// next one arrives instead.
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

private struct PackPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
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
