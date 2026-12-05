import SwiftUI
import SwiftData

/// Mandatory "seal it in a pack" step after a reveal (rarity stays secret until the pack is opened). Lists the user's own packs; with none,
/// it opens straight on the create form. Not dismissable until a pack is chosen.
struct PackChooserSheet: View {
    let sticker: Sticker
    var onChoose: (Pack) -> Void

    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Pack> { $0.isMine }, sort: \Pack.createdAt, order: .reverse)
    private var myPacks: [Pack]

    @State private var creating = false
    @State private var name = ""
    @FocusState private var nameFocused: Bool

    var body: some View {
        NavigationStack {
            Group {
                if creating || myPacks.isEmpty {
                    createForm
                } else {
                    list
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(creating || myPacks.isEmpty ? "" : "Add to a pack")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if creating && !myPacks.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Back") { withAnimation(Theme.Motion.press) { creating = false } }
                            .foregroundStyle(Theme.pinkDeep)
                    }
                }
            }
        }
        .interactiveDismissDisabled()
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(Theme.Radius.card)
        .presentationBackground(Theme.pinkMist)
        .fontDesign(.rounded)
        .sensoryFeedback(.selection, trigger: creating)
    }

    // MARK: List

    private var list: some View {
        ScrollView {
            VStack(spacing: Theme.Space.m) {
                Text("Pick a pack to seal \(sticker.name) in")
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, Theme.Space.xs)

                ForEach(myPacks) { pack in
                    Button { onChoose(pack) } label: { row(pack) }
                        .buttonStyle(ChooserPressStyle())
                }

                Button {
                    name = suggestedName
                    withAnimation(Theme.Motion.press) { creating = true }
                } label: {
                    Label("New pack", systemImage: "plus")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.pinkDeep)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Theme.Space.l)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                                .strokeBorder(Theme.pinkDeep,
                                              style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
                        )
                }
                .buttonStyle(ChooserPressStyle())
            }
            .padding(Theme.Space.l)
        }
    }

    private func row(_ pack: Pack) -> some View {
        HStack(spacing: Theme.Space.l) {
            coverThumb(pack)
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(pack.title)
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.pinkInk)
                    .lineLimit(1)
                Text("\(pack.stickers.count) sticker\(pack.stickers.count == 1 ? "" : "s")")
                    .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                    .foregroundStyle(Theme.inkSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "plus.circle.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Theme.pinkDeep)
        }
        .padding(Theme.Space.m)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .fill(Theme.pinkSoft)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .strokeBorder(Theme.pink, lineWidth: 1.5)
        )
    }

    private func coverThumb(_ pack: Pack) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                .fill(LinearGradient(colors: [Theme.pink, Theme.pinkDeep],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            if let image = pack.coverImage {
                Image(uiImage: image)
                    .resizable().scaledToFit()
                    .padding(Theme.Space.xs)
                    .rotationEffect(.degrees(-4))
            }
        }
        .frame(width: 56, height: 72)
        .shadow(color: Theme.shadow, radius: 4, y: 3)
    }

    // MARK: Create

    private var createForm: some View {
        VStack(spacing: Theme.Space.l) {
            StickerView(sticker: sticker, size: 110, showsEffects: false, hidesRarity: true)
                .rotationEffect(.degrees(-4))
                .padding(.top, Theme.Space.l)

            Text(myPacks.isEmpty ? "Create your first pack" : "New pack")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
            Text("Every sticker gets sealed in a pack. Name it after a crew, a trip, a vibe.")
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)

            TextField("Pack name", text: $name)
                .font(Theme.Fonts.headline)
                .foregroundStyle(Theme.ink)
                .focused($nameFocused)
                .submitLabel(.done)
                .onSubmit(create)
                .padding(.horizontal, Theme.Space.l).padding(.vertical, Theme.Space.m)
                .background(Capsule().fill(Theme.stickerBorder))
                .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 2))

            Button(action: create) {
                Label("Create pack", systemImage: "sparkles")
            }
            .buttonStyle(PinkButtonStyle())
            .disabled(trimmedName.isEmpty)
            .opacity(trimmedName.isEmpty ? 0.5 : 1)
        }
        .padding(.horizontal, Theme.Space.xl)
        .onAppear { if name.isEmpty { name = suggestedName } }
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var suggestedName: String {
        myPacks.isEmpty ? "My First Pack" : "My Pack #\(myPacks.count + 1)"
    }

    private func create() {
        guard !trimmedName.isEmpty else { return }
        let pack = Pack(title: trimmedName, fromFriend: "You", opened: true,
                        coverImageData: sticker.imageData, isMine: true)
        modelContext.insert(pack)
        onChoose(pack)
    }
}

private struct ChooserPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}
