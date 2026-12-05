import PhotosUI
import SwiftData
import SwiftUI

/// Capture flow: Friend/Place toggle -> photo (camera or library) -> story -> processing -> Reveal.
struct CaptureView: View {
    var onFinished: () -> Void

    private enum Step { case pick, story, processing }

    @Environment(\.modelContext) private var modelContext
    @State private var pipeline = StickerPipeline()

    @State private var step: Step = .pick
    @State private var kind: StickerKind = .friend
    @State private var photo: UIImage?
    @State private var story = ""
    @State private var placeName = ""
    @State private var style: StickerStyle = .pinkGloss

    @State private var libraryItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var madeSticker: Sticker?
    @State private var showReveal = false
    @State private var madeCount = 0
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch step {
            case .pick: pickStep.transition(.opacity)
            case .story: storyStep.transition(.opacity)
            case .processing:
                ProcessingView(photo: photo, stage: pipeline.stage).transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
        .fontDesign(.rounded)
        .onChange(of: libraryItem) { _, item in
            guard let item else { return }
            Task { await loadLibraryItem(item) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in usePhoto(image) }
                .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showReveal) {
            if let madeSticker {
                RevealView(sticker: madeSticker, onDone: finish)
            }
        }
        .sensoryFeedback(.success, trigger: madeCount)
    }

    // MARK: - Step 1: pick a photo

    private var pickStep: some View {
        VStack(spacing: Theme.Space.xl) {
            header(title: "Make a sticker",
                   subtitle: kind == .friend ? "Snap a friend you love" : "Snap a spot you love")

            kindPicker

            Spacer(minLength: 0)

            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(Theme.pinkMist)
                    .shadow(color: Theme.shadow, radius: 8, y: 6)
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(Theme.pink, style: StrokeStyle(lineWidth: 3, dash: [10, 8]))
                    .padding(Theme.Space.m)
                VStack(spacing: Theme.Space.m) {
                    Image(systemName: kind.symbol)
                        .font(.system(size: 56, weight: .bold))
                        .foregroundStyle(Theme.pinkDeep)
                    Text(kind == .friend ? "Friend sticker" : "Place sticker")
                        .font(Theme.Fonts.title)
                        .foregroundStyle(Theme.pinkInk)
                    Text("Photo in, collectible out")
                        .font(Theme.Fonts.body)
                        .foregroundStyle(Theme.inkSecondary)
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)

            Spacer(minLength: 0)

            VStack(spacing: Theme.Space.m) {
                if CameraPicker.isAvailable {
                    Button {
                        showCamera = true
                    } label: {
                        Label("Take photo", systemImage: "camera.fill")
                    }
                    .buttonStyle(PinkButtonStyle())
                }
                PhotosPicker(selection: $libraryItem, matching: .images, photoLibrary: .shared()) {
                    Label("Choose from photos", systemImage: "photo.on.rectangle")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.pinkInk)
                        .padding(.vertical, Theme.Space.l)
                        .frame(maxWidth: .infinity)
                        .background(Capsule().fill(Theme.pinkMist))
                        .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 2))
                }
            }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.vertical, Theme.Space.xl)
    }

    // MARK: - Step 2: story

    private var storyStep: some View {
        ScrollView {
            VStack(spacing: Theme.Space.xl) {
                header(title: kind == .friend ? "Who's this?" : "Where's this?",
                       subtitle: kind == .friend ? "One line. Make it iconic." : "Name the spot, we'll dig up the lore")

                kindPicker

                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 220, height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                                .stroke(Theme.stickerBorder, lineWidth: 6)
                        )
                        .shadow(color: Theme.shadow, radius: 8, y: 6)
                        .rotationEffect(.degrees(-2))
                }

                VStack(spacing: Theme.Space.m) {
                    if kind == .place {
                        field("Place name", text: $placeName, icon: "mappin.and.ellipse")
                        field("Story (optional)", text: $story, icon: "text.quote")
                    } else {
                        field("One-line story, e.g. \"always orders the weirdest latte\"",
                              text: $story, icon: "text.quote")
                    }
                }

                stylePicker

                Button {
                    focused = false
                    Task { await makeSticker() }
                } label: {
                    Label("Make sticker", systemImage: "sparkles")
                }
                .buttonStyle(PinkButtonStyle())
                .disabled(!canMake)
                .opacity(canMake ? 1 : 0.5)

                Button("Pick another photo") { reset() }
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.pinkDeep)
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.vertical, Theme.Space.xl)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - Pieces

    private func header(title: String, subtitle: String) -> some View {
        VStack(spacing: Theme.Space.xs) {
            Text(title)
                .font(Theme.Fonts.display)
                .foregroundStyle(Theme.pinkInk)
            Text(subtitle)
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var kindPicker: some View {
        Picker("Sticker type", selection: $kind) {
            ForEach(StickerKind.allCases) { k in
                Label(k.label, systemImage: k.symbol).tag(k)
            }
        }
        .pickerStyle(.segmented)
        .sensoryFeedback(.selection, trigger: kind)
    }

    private var stylePicker: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("STYLE").font(Theme.Fonts.caption).tracking(1).foregroundStyle(Theme.inkSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Space.s) {
                    ForEach(StickerStyle.allCases) { s in
                        let selected = s == style
                        Button { style = s } label: {
                            Label(s.label, systemImage: s.symbol)
                                .font(Theme.Fonts.headline)
                                .foregroundStyle(Theme.pinkInk)
                                .padding(.vertical, Theme.Space.s)
                                .padding(.horizontal, Theme.Space.m)
                                .background(Capsule().fill(selected ? Theme.pink : Theme.pinkMist))
                                .overlay(Capsule().strokeBorder(selected ? Theme.pinkDeep : Theme.pink, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, Theme.Space.xs)
            }
        }
        .sensoryFeedback(.selection, trigger: style)
    }

    private func field(_ placeholder: String, text: Binding<String>, icon: String) -> some View {
        HStack(spacing: Theme.Space.s) {
            Image(systemName: icon).foregroundStyle(Theme.pinkDeep)
            TextField(placeholder, text: text, axis: .vertical)
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.ink)
                .lineLimit(1...3)
                .focused($focused)
                .submitLabel(.done)
        }
        .padding(Theme.Space.l)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous).fill(Theme.pinkMist)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                .strokeBorder(Theme.pink, lineWidth: 2)
        )
    }

    private var canMake: Bool {
        guard photo != nil else { return false }
        switch kind {
        case .friend: return !story.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .place: return !placeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    // MARK: - Actions

    private func usePhoto(_ image: UIImage) {
        photo = image
        step = .story
    }

    private func loadLibraryItem(_ item: PhotosPickerItem) async {
        defer { libraryItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        usePhoto(image)
    }

    private func makeSticker() async {
        guard let photo, canMake else { return }
        step = .processing
        let draft = await pipeline.make(photo: photo, kind: kind, story: story, placeName: placeName, style: style)
        let sticker = draft.makeSticker(createdBy: "You")
        modelContext.insert(sticker)
        try? modelContext.save()
        madeSticker = sticker
        madeCount += 1
        showReveal = true
    }

    private func finish() {
        showReveal = false
        reset()  // keep madeSticker set so the cover doesn't go blank while it animates out
        onFinished()
    }

    private func reset() {
        step = .pick
        photo = nil
        story = ""
        placeName = ""
        libraryItem = nil
    }
}
