import SwiftData
import SwiftUI

/// Book tab root: header with your overall collection, then one card per collection
/// (each friend, "Mine", "Other"). Tapping a card pushes `BookCollectionView` (have / missing).
struct BookView: View {
    @Query(filter: #Predicate<Sticker> { $0.inBook }, sort: \Sticker.createdAt, order: .reverse)
    private var stickers: [Sticker]
    /// Everything (incl. sealed copies + friends' catalogs), for collection progress and slots.
    @Query private var allStickers: [Sticker]
    @Query(sort: \Friend.createdAt) private var friends: [Friend]

    @State private var showsProfile = false
    private let people = People.shared

    var body: some View {
        let sections = BookAlbum.sections(friends: friends, all: allStickers, inBook: stickers,
                                          meName: people.meName, meAvatar: people.meAvatar)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    header
                    if sections.isEmpty {
                        BookEmptyState()
                            .padding(.top, Theme.Space.xxl)
                    } else {
                        Text("Collections")
                            .font(Theme.Fonts.title)
                            .foregroundStyle(Theme.pinkInk)
                            .padding(.top, Theme.Space.s)
                        LazyVStack(spacing: Theme.Space.m) {
                            ForEach(sections) { section in
                                NavigationLink(value: section.id) {
                                    BookCollectionCard(section: section)
                                }
                                .buttonStyle(BookPressStyle())
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.xxl)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                BookCollectionView(collectionID: id)
            }
            .sheet(isPresented: $showsProfile) {
                ProfileView()
            }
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
