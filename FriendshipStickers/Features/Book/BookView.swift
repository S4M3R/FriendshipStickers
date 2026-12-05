import SwiftData
import SwiftUI

/// Book tab root: count header, All/People/Places/Things chips, hand-placed sticker grid, detail sheet.
struct BookView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Sticker> { $0.inBook }, sort: \Sticker.createdAt, order: .reverse)
    private var stickers: [Sticker]
    /// Everything (incl. sealed copies + friends' catalogs), for collection progress.
    @Query private var allStickers: [Sticker]

    @State private var filter: BookFilter = .all
    @State private var selected: Sticker?
    @State private var showsProfile = false
    private let people = People.shared

    private var filtered: [Sticker] {
        guard let kind = filter.kind else { return stickers }
        return stickers.filter { $0.kind == kind }
    }

    private let columns = [GridItem(.flexible(), spacing: Theme.Space.l, alignment: .top),
                           GridItem(.flexible(), spacing: Theme.Space.l, alignment: .top)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    header
                    filterChips
                    if filtered.isEmpty {
                        BookEmptyState(filter: filter, bookIsEmpty: stickers.isEmpty)
                            .padding(.top, Theme.Space.xxl)
                    } else {
                        grid
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.xxl)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $selected) { sticker in
                StickerDetailView(sticker: sticker)
            }
            .sheet(isPresented: $showsProfile) {
                ProfileView()
            }
            .sensoryFeedback(.selection, trigger: filter)
        }
    }

    // MARK: Sections

    private var header: some View {
        let progress = CollectionProgress(all: allStickers)
        return VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .center) {
                Text("Sticker Book")
                    .font(Theme.Fonts.display)
                    .foregroundStyle(Theme.pinkInk)
                Spacer(minLength: Theme.Space.s)
                Button { showsProfile = true } label: {
                    PersonAvatarView(image: people.meAvatar, size: 44)
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("Profile, \(people.meName)")
            }
            HStack(spacing: Theme.Space.s) {
                Text("\(progress.collected) / \(progress.total) collected · \(progress.percent)%")
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                Spacer(minLength: 0)
                let shiny = stickers.filter { $0.rarity.isShiny }.count
                if shiny > 0 {
                    Label("\(shiny) shiny", systemImage: "sparkles")
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkDeep)
                }
            }
            CollectionProgressBar(fraction: progress.fraction)
        }
        .padding(.top, Theme.Space.l)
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
                .buttonStyle(PressScaleStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .labelStyle(.titleOnly)
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: Theme.Space.xl) {
            ForEach(filtered) { sticker in
                Button { selected = sticker } label: {
                    BookCell(sticker: sticker)
                }
                .buttonStyle(PressScaleStyle())
                .contextMenu {
                    Button(role: .destructive) {
                        withAnimation(Theme.Motion.fan) { modelContext.delete(sticker) }
                        try? modelContext.save()
                    } label: {
                        Label("Remove from book", systemImage: "trash")
                    }
                }
                .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .animation(Theme.Motion.fan, value: filter)
        .padding(.top, Theme.Space.s)
    }
}

/// One hand-placed sticker in the grid with its name underneath.
private struct BookCell: View {
    let sticker: Sticker

    /// Deterministic −4…+4° resting rotation seeded by the sticker id.
    private var restingAngle: Double {
        let b = sticker.id.uuid
        return Double((Int(b.0) &+ Int(b.5) &+ Int(b.15)) % 9) - 4
    }

    var body: some View {
        VStack(spacing: Theme.Space.s) {
            StickerView(sticker: sticker, size: 140, animatesEffects: false) // grid: still foil, no per-cell motion
                .rotationEffect(.degrees(restingAngle))
                .overlay(alignment: .bottomTrailing) {
                    // Who made it: static avatar badge overlapping the sticker's corner.
                    PersonAvatarView(image: People.shared.creator(of: sticker).image, size: 34)
                        .offset(x: 2, y: 2)
                }
                .padding(.top, Theme.Space.s)
            Text(sticker.name)
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.pinkInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if sticker.rarity != .common {
                RarityBadge(rarity: sticker.rarity).scaleEffect(0.85)
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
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

/// Scale-on-press for chips and stickers (DESIGN.md: 0.96, press spring).
private struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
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
