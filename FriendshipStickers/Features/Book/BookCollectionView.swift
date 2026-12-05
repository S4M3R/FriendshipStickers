import SwiftData
import SwiftUI

/// One collection, pushed from the Book root: owner header with progress, then
/// "You have" (collected stickers) and "Missing" (locked silhouettes) grids.
struct BookCollectionView: View {
    let collectionID: String

    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Sticker> { $0.inBook }, sort: \Sticker.createdAt, order: .reverse)
    private var stickers: [Sticker]
    @Query private var allStickers: [Sticker]
    @Query(sort: \Friend.createdAt) private var friends: [Friend]

    @State private var filter: BookFilter = .all
    @State private var selected: Sticker?
    @State private var showsGetPack = false
    @State private var hint: String?
    @State private var hintTask: Task<Void, Never>?
    @State private var tradeFor: Sticker?
    @State private var alsoCollecting: Sticker?
    private let people = People.shared

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Theme.Space.m, alignment: .top), count: 3)

    var body: some View {
        let section = BookAlbum.sections(friends: friends, all: allStickers, inBook: stickers,
                                         meName: people.meName, meAvatar: people.meAvatar)
            .first { $0.id == collectionID }
        ScrollView {
            if let section {
                content(section)
                    .padding(.horizontal, Theme.Space.l)
                    .padding(.bottom, Theme.Space.xxl)
            } else {
                BookEmptyState(title: "Nothing here", message: "This collection is empty.")
                    .padding(.top, Theme.Space.xxl)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .bottom) {
            if let hint {
                BookHintToast(text: hint) { withAnimation(Theme.Motion.press) { self.hint = nil } }
            }
        }
        .sheet(item: $selected) { sticker in
            StickerDetailView(sticker: sticker)
        }
        .sheet(item: $tradeFor) { FriendSparesSheet(original: $0) }
        .sheet(item: $alsoCollecting) { sticker in
            AlsoCollectingSheet(stickerName: sticker.name,
                                holders: FriendInventory.shared.holders(of: sticker.collectibleKey))
        }
        .sheet(isPresented: $showsGetPack) {
            GetPackSheet()
        }
        .sensoryFeedback(.selection, trigger: filter)
    }

    // MARK: Content

    private func content(_ section: BookAlbumSection) -> some View {
        let kind = filter.kind
        let have = section.have.filter { kind == nil || $0.sticker.kind == kind }
        let missing = section.missing.filter { kind == nil || $0.sticker.kind == kind }
        let kinds = Set(section.slots.map(\.sticker.kind))
        return VStack(alignment: .leading, spacing: Theme.Space.l) {
            header(section)
            if kinds.count > 1 { filterChips }

            partHeader("You have", count: have.count)
            if have.isEmpty {
                emptyPart(symbol: "sparkles",
                          text: filter == .all
                            ? (section.friendName.map { "Nothing yet, open packs from \($0)" } ?? "Nothing yet")
                            : "No \(filter.label.lowercased()) collected here yet")
            } else {
                LazyVGrid(columns: columns, spacing: Theme.Space.l) {
                    ForEach(have) { slotView($0, hint: section.hint) }
                }
            }

            // "Other" has no catalog, so nothing can be missing there.
            if section.total != nil {
                partHeader("Missing", count: missing.count)
                    .padding(.top, Theme.Space.m)
                if missing.isEmpty {
                    emptyPart(symbol: "checkmark.seal.fill",
                              text: section.isComplete ? "Complete! You found every one" : "Nothing missing here")
                } else {
                    LazyVGrid(columns: columns, spacing: Theme.Space.l) {
                        ForEach(missing) { slotView($0, hint: section.hint) }
                    }
                    if let name = section.friendName {
                        GetPackCard(title: "Get a pack from \(name)",
                                    subtitle: "1 credit · \(missing.count) missing",
                                    identifier: "collection.getPack") { showsGetPack = true }
                            .padding(.top, Theme.Space.s)
                    }
                }
            }
        }
    }

    private func header(_ section: BookAlbumSection) -> some View {
        HStack(spacing: Theme.Space.l) {
            if let avatar = section.avatar {
                PersonAvatarView(image: avatar, size: 72)
            }
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(section.title)
                    .font(Theme.Fonts.display)
                    .foregroundStyle(Theme.pinkInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let total = section.total {
                    Text("\(section.collected ?? 0) / \(total) collected · \(section.percent)%")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(section.isComplete ? Theme.pinkInk : Theme.ink)
                        .monospacedDigit()
                    CollectionProgressBar(fraction: section.fraction)
                        .padding(.top, Theme.Space.xs)
                } else {
                    Text("Stickers from outside your collections")
                        .font(Theme.Fonts.body)
                        .foregroundStyle(Theme.inkSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, Theme.Space.m)
    }

    private func partHeader(_ title: String, count: Int) -> some View {
        HStack(spacing: Theme.Space.s) {
            Text(title)
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
            Text("\(count)")
                .font(Theme.Fonts.stat)
                .foregroundStyle(Theme.pinkInk)
                .padding(.horizontal, Theme.Space.s)
                .padding(.vertical, Theme.Space.xs)
                .background(Capsule().fill(Theme.pink))
            Spacer(minLength: 0)
        }
    }

    private func emptyPart(symbol: String, text: String) -> some View {
        Label(text, systemImage: symbol)
            .font(Theme.Fonts.headline)
            .foregroundStyle(Theme.inkSecondary)
            .frame(maxWidth: .infinity)
            .padding(Theme.Space.l)
            .background {
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .fill(Theme.pinkMist.opacity(0.7))
            }
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .strokeBorder(Theme.pinkDeep.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
    }

    private var filterChips: some View {
        HStack(spacing: Theme.Space.s) {
            ForEach(BookFilter.allCases) { f in
                let isOn = f == filter
                Button {
                    withAnimation(Theme.Motion.press) { filter = f }
                } label: {
                    Text(f.label)
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(isOn ? Theme.pinkInk : Theme.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, Theme.Space.m)
                        .padding(.vertical, Theme.Space.s)
                        .background(Capsule().fill(isOn ? Theme.pink : Theme.pinkMist))
                        .overlay(Capsule().strokeBorder(isOn ? Theme.pinkDeep.opacity(0.4) : Theme.pink, lineWidth: 1))
                }
                .buttonStyle(BookPressStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("collection.filter.\(f.rawValue)")
            }
        }
    }

    // MARK: Slots

    @ViewBuilder
    private func slotView(_ slot: BookSlot, hint: String) -> some View {
        switch slot {
        case .collected(let sticker, let number):
            VStack(spacing: Theme.Space.xs) {
                Button { selected = sticker } label: {
                    BookCell(sticker: sticker, number: number)
                }
                .buttonStyle(BookPressStyle())
                .accessibilityIdentifier("collection.have")
                .contextMenu {
                    Button(role: .destructive) {
                        modelContext.delete(sticker)
                        try? modelContext.save()
                    } label: {
                        Label("Remove from book", systemImage: "trash")
                    }
                }
                Button { alsoCollecting = sticker } label: {
                    FriendHoldersRow(key: sticker.collectibleKey)
                }
                .buttonStyle(.plain)
                .disabled(FriendInventory.shared.holders(of: sticker.collectibleKey).isEmpty)
                .accessibilityIdentifier("collection.have.friends")
            }
        case .locked(let original, let number):
            Button { if FriendInventory.shared.spareHolders(of: original.id).isEmpty { show(hint) } else { tradeFor = original } } label: {
                VStack(spacing: Theme.Space.xs) {
                    LockedSlotCell(original: original, number: number)
                    FriendHoldersRow(key: original.id)
                }
            }
            .buttonStyle(BookPressStyle())
            .accessibilityHint(hint)
            .accessibilityIdentifier("collection.missing")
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
