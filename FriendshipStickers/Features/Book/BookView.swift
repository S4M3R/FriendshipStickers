import SwiftData
import SwiftUI

/// Book tab root: collection cover, All/People/Places/Things chips, and the sticker album:
/// one section per collection owner with every collectible slot (collected stickers in full colour,
/// missing ones as locked silhouettes), plus a "Collected only" mode.
struct BookView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Sticker> { $0.inBook }, sort: \Sticker.createdAt, order: .reverse)
    private var stickers: [Sticker]
    /// Everything (incl. sealed copies + friends' catalogs), for collection progress and slots.
    @Query private var allStickers: [Sticker]
    @Query(sort: \Friend.createdAt) private var friends: [Friend]

    @State private var filter: BookFilter = .all
    @State private var showsMissing = true
    @State private var selected: Sticker?
    @State private var showsProfile = false
    @State private var hint: String?
    @State private var hintTask: Task<Void, Never>?
    private let people = People.shared

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Theme.Space.m, alignment: .top), count: 3)

    var body: some View {
        let sections = BookAlbum.sections(friends: friends, all: allStickers, inBook: stickers,
                                          meName: people.meName, meAvatar: people.meAvatar,
                                          kind: filter.kind, showsMissing: showsMissing)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    header
                    filterChips
                    modePicker
                    if sections.isEmpty {
                        BookEmptyState(filter: filter, bookIsEmpty: stickers.isEmpty)
                            .padding(.top, Theme.Space.xxl)
                    } else {
                        ForEach(sections) { section in
                            sectionView(section)
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.xxl)
            }
            .background(Theme.background.ignoresSafeArea())
            .overlay(alignment: .bottom) { hintToast }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $selected) { sticker in
                StickerDetailView(sticker: sticker)
            }
            .sheet(isPresented: $showsProfile) {
                ProfileView()
            }
            .sensoryFeedback(.selection, trigger: filter)
            .sensoryFeedback(.selection, trigger: showsMissing)
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            HStack(alignment: .center) {
                Text("Sticker Book")
                    .font(Theme.Fonts.display)
                    .foregroundStyle(Theme.pinkInk)
                Spacer(minLength: Theme.Space.s)
                Button { showsProfile = true } label: {
                    PersonAvatarView(image: people.meAvatar, size: 44)
                }
                .buttonStyle(BookPressStyle())
                .accessibilityLabel("Profile, \(people.meName)")
            }
            BookCover(highlights: highlights,
                      progress: CollectionProgress(all: allStickers),
                      shiny: stickers.filter { $0.rarity.isShiny }.count)
        }
        .padding(.top, Theme.Space.l)
    }

    /// Up to 5 collected stickers for the cover: rarest first, then newest; one per original.
    private var highlights: [Sticker] {
        var seen = Set<UUID>()
        let unique = stickers.filter { seen.insert($0.collectibleKey).inserted }
        return Array(unique.sorted { a, b in
            a.rarity != b.rarity ? a.rarity > b.rarity : a.createdAt > b.createdAt
        }.prefix(5))
    }

    private var filterChips: some View {
        HStack(spacing: Theme.Space.s) {
            ForEach(BookFilter.allCases) { f in
                let isOn = f == filter
                Button {
                    withAnimation(Theme.Motion.press) { filter = f }
                } label: {
                    Label(f.label, systemImage: f.symbol)
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(isOn ? Theme.pinkInk : Theme.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, Theme.Space.m)
                        .padding(.vertical, Theme.Space.s)
                        .background(Capsule().fill(isOn ? Theme.pink : Theme.pinkMist))
                        .overlay(Capsule().strokeBorder(isOn ? Theme.pinkDeep.opacity(0.4) : Theme.pink, lineWidth: 1))
                        .shadow(color: isOn ? Theme.shadow : .clear, radius: 6, y: 3)
                }
                .buttonStyle(BookPressStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .labelStyle(.titleOnly)
    }

    private var modePicker: some View {
        Picker("Show", selection: $showsMissing) {
            Text("Album").tag(true)
            Text("Collected only").tag(false)
        }
        .pickerStyle(.segmented)
    }

    // MARK: Album

    private func sectionView(_ section: BookAlbumSection) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(spacing: Theme.Space.s) {
                if let avatar = section.avatar {
                    PersonAvatarView(image: avatar, size: 30)
                }
                Text(section.title)
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                Spacer(minLength: Theme.Space.s)
                if let got = section.collected, let total = section.total {
                    Text(got == total ? "Complete! \(got)/\(total)" : "\(got)/\(total)")
                        .font(Theme.Fonts.stat)
                        .foregroundStyle(got == total ? Theme.pinkInk : Theme.inkSecondary)
                        .padding(.horizontal, Theme.Space.s)
                        .padding(.vertical, Theme.Space.xs)
                        .background(Capsule().fill(got == total ? Theme.pink : Theme.pinkMist))
                }
            }
            LazyVGrid(columns: columns, spacing: Theme.Space.l) {
                ForEach(section.slots) { slot in
                    slotView(slot, hint: section.hint)
                }
            }
        }
        .padding(.top, Theme.Space.s)
    }

    @ViewBuilder
    private func slotView(_ slot: BookSlot, hint: String) -> some View {
        switch slot {
        case .collected(let sticker, let number):
            Button { selected = sticker } label: {
                BookCell(sticker: sticker, number: number)
            }
            .buttonStyle(BookPressStyle())
            .contextMenu {
                Button(role: .destructive) {
                    modelContext.delete(sticker)
                    try? modelContext.save()
                } label: {
                    Label("Remove from book", systemImage: "trash")
                }
            }
        case .locked(let original, let number):
            Button { show(hint) } label: {
                LockedSlotCell(original: original, number: number)
            }
            .buttonStyle(BookPressStyle())
            .accessibilityHint(hint)
        }
    }

    // MARK: Hint toast

    @ViewBuilder
    private var hintToast: some View {
        if let hint {
            Label(hint, systemImage: "lock.fill")
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.pinkInk)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Space.l)
                .padding(.vertical, Theme.Space.m)
                .background(Capsule().fill(Theme.pinkMist))
                .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 2))
                .shadow(color: Theme.shadow, radius: 10, y: 4)
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .onTapGesture { withAnimation(Theme.Motion.press) { self.hint = nil } }
        }
    }

    private func show(_ text: String) {
        guard !text.isEmpty else { return }
        hintTask?.cancel()
        withAnimation(Theme.Motion.drop) { hint = text }
        hintTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            withAnimation(Theme.Motion.press) { hint = nil }
        }
    }
}

private struct BookEmptyState: View {
    let filter: BookFilter
    let bookIsEmpty: Bool

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            ZStack {
                Circle().fill(Theme.pink.opacity(0.5)).frame(width: 140, height: 140)
                Image(systemName: bookIsEmpty ? "sparkles" : filter.symbol)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.pinkInk)
                    .symbolEffect(.pulse, options: .repeating)
            }
            Text(title)
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
            Text(message)
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.Space.xl)
    }

    private var title: String {
        if bookIsEmpty { return "Your book is empty" }
        switch filter {
        case .friends: return "No people yet"
        case .places: return "No places yet"
        case .things: return "No things yet"
        case .all: return "Nothing here"
        }
    }

    private var message: String {
        if bookIsEmpty { return "Snap anything on the Make tab, or open a pack from a friend." }
        switch filter {
        case .friends: return "Turn your favorite humans into stickers on the Make tab."
        case .places: return "Sticker your favorite café, park or hideout on the Make tab."
        case .things: return "Pets, snacks, mugs, plants: snap anything on the Make tab."
        case .all: return ""
        }
    }
}

#if DEBUG
#Preview("Book") {
    BookView()
        .modelContainer(PreviewContainer.container)
}

#Preview("Book – empty") {
    BookView()
        .modelContainer(try! ModelContainer(for: Sticker.self, Pack.self, Friend.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
}
#endif
