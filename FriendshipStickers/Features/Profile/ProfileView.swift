import PhotosUI
import SwiftData
import SwiftUI

/// The user's profile sheet: name + profile picture (Photos or a selfie).
/// The picture is printed on the user's own packs and next to their stickers in the Book.
struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var stickers: [Sticker]

    @State private var name = ""
    @State private var avatarData: Data?
    @State private var photoItem: PhotosPickerItem?
    @State private var showsCamera = false
    @State private var savedTick = 0

    // Stickerize: the plain photo, the chosen style, and the in-flight / preview result.
    @State private var avatarIsSticker = false
    @State private var originalData: Data?
    @State private var style: StickerStyle = .pinkGloss
    @State private var stylizeTask: Task<Void, Never>?
    @State private var pendingSticker: UIImage?
    @State private var stickerTick = 0

    private var isStylizing: Bool { stylizeTask != nil }

    private var me: Friend { SeedData.ensureMe(modelContext) }

    private var previewImage: UIImage {
        avatarData.flatMap(UIImage.init(data:)) ?? AvatarRenderer.initial(trimmedName.isEmpty ? "You" : trimmedName)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Space.xl) {
                    avatarPreview
                        .padding(.top, Theme.Space.l)

                    HStack(spacing: Theme.Space.m) {
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Label("Photos", systemImage: "photo.on.rectangle")
                        }
                        .buttonStyle(PinkButtonStyle())
                        if SelfieCamera.isAvailable {
                            Button { showsCamera = true } label: {
                                Label("Selfie", systemImage: "camera.fill")
                            }
                            .buttonStyle(PinkButtonStyle())
                        }
                    }
                    if avatarData != nil {
                        Button("Use initial instead") {
                            cancelStylize()
                            avatarData = nil
                            originalData = nil
                            avatarIsSticker = false
                            pendingSticker = nil
                        }
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkDeep)
                        .disabled(isStylizing)
                    }

                    if originalData != nil {
                        stickerizeSection
                    }

                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text("Name")
                            .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                            .foregroundStyle(Theme.inkSecondary)
                        TextField("Your name", text: $name)
                            .font(Theme.Fonts.title)
                            .foregroundStyle(Theme.pinkInk)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.done)
                            .padding(Theme.Space.m)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.button).fill(Theme.pinkMist))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.button).strokeBorder(Theme.pink, lineWidth: 1.5))
                    }

                    stats
                }
                .padding(.horizontal, Theme.Space.xl)
                .padding(.bottom, Theme.Space.xxl)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).fontWeight(.bold).disabled(isStylizing)
                }
            }
            .onAppear {
                name = me.name
                avatarData = me.avatarData
                avatarIsSticker = me.avatarIsSticker
                originalData = me.avatarIsSticker ? me.originalAvatarData : me.avatarData
            }
            .onDisappear { cancelStylize() }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        usePhoto(AvatarRenderer.avatarData(from: image))
                    }
                }
            }
            .fullScreenCover(isPresented: $showsCamera) {
                SelfieCamera { image in usePhoto(AvatarRenderer.avatarData(from: image)) }
                    .ignoresSafeArea()
            }
            .sensoryFeedback(.success, trigger: savedTick)
            .sensoryFeedback(.impact(weight: .light), trigger: stickerTick)
        }
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.pack)
    }

    // MARK: Avatar + stickerize

    @ViewBuilder
    private var avatarPreview: some View {
        if let pendingSticker {
            PersonAvatarView(image: pendingSticker, size: 140, isSticker: true)
                .transition(.scale(scale: 0.85).combined(with: .opacity))
        } else {
            PersonAvatarView(image: previewImage, size: 140, isSticker: avatarIsSticker && avatarData != nil)
                .overlay {
                    if isStylizing {
                        // Cheap processing state: a gloss band sweeping over the photo.
                        GlossSweep()
                            .clipShape(Circle())
                            .frame(width: 140, height: 140)
                    }
                }
                .opacity(isStylizing ? 0.85 : 1)
        }
    }

    @ViewBuilder
    private var stickerizeSection: some View {
        VStack(spacing: Theme.Space.m) {
            if isStylizing {
                VStack(spacing: Theme.Space.s) {
                    Text("Stickerizing you…")
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.pinkInk)
                    ProcessingDots()
                    Button("Cancel") { cancelStylize() }
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkDeep)
                }
                .padding(.vertical, Theme.Space.s)
            } else if pendingSticker != nil {
                Button {
                    applyPendingSticker()
                } label: {
                    Label("Use this", systemImage: "checkmark.seal.fill")
                }
                .buttonStyle(PinkButtonStyle())
                HStack(spacing: Theme.Space.l) {
                    Button("Try another style") {
                        withAnimation(Theme.Motion.peel) { pendingSticker = nil }
                    }
                    Button("Keep original photo") { keepOriginal() }
                }
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.pinkDeep)
            } else {
                HStack {
                    Text("Make it a sticker")
                        .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                        .foregroundStyle(Theme.inkSecondary)
                    Spacer()
                    if avatarIsSticker {
                        Button("Back to original photo") { keepOriginal() }
                            .font(Theme.Fonts.caption)
                            .foregroundStyle(Theme.pinkDeep)
                    }
                }
                stylePicker
                Button(action: stickerize) {
                    Label("Stickerize", systemImage: "wand.and.stars")
                }
                .buttonStyle(PinkButtonStyle())
                .accessibilityIdentifier("profile.stickerize")
            }
        }
        .padding(Theme.Space.l)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(Theme.pinkMist))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).strokeBorder(Theme.pink, lineWidth: 1))
    }

    /// Same chip look as the Make tab's style picker.
    private var stylePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Space.s) {
                ForEach(StickerStyle.allCases) { s in
                    let selected = s == style
                    Button {
                        withAnimation(Theme.Motion.press) { style = s }
                    } label: {
                        Label(s.label, systemImage: s.symbol)
                            .font(Theme.Fonts.headline)
                            .foregroundStyle(Theme.pinkInk)
                            .padding(.vertical, Theme.Space.s)
                            .padding(.horizontal, Theme.Space.m)
                            .background(Capsule().fill(selected ? Theme.pink : Theme.pinkMist.opacity(0.92)))
                            .overlay(Capsule().strokeBorder(selected ? Theme.pinkDeep : Theme.pink, lineWidth: 2))
                            .scaleEffect(selected ? 1.05 : 1)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, Theme.Space.xs)
            .padding(.horizontal, Theme.Space.l)
        }
        .padding(.horizontal, -Theme.Space.l)
        .sensoryFeedback(.selection, trigger: style)
    }

    private func usePhoto(_ data: Data?) {
        cancelStylize()
        avatarData = data
        originalData = data
        avatarIsSticker = false
        pendingSticker = nil
    }

    private func stickerize() {
        guard let data = originalData, let photo = UIImage(data: data) else { return }
        let chosen = style
        stylizeTask = Task {
            let sticker = await StickerPipeline.stylizeOnly(photo: photo, style: chosen)
            guard !Task.isCancelled else { return }
            withAnimation(Theme.Motion.drop) { pendingSticker = sticker }
            stickerTick += 1
            stylizeTask = nil
        }
    }

    private func cancelStylize() {
        stylizeTask?.cancel()
        stylizeTask = nil
    }

    private func applyPendingSticker() {
        guard let sticker = pendingSticker, let png = sticker.pngData() else { return }
        avatarData = png
        avatarIsSticker = true
        withAnimation(Theme.Motion.peel) { pendingSticker = nil }
    }

    private func keepOriginal() {
        avatarData = originalData
        avatarIsSticker = false
        withAnimation(Theme.Motion.peel) { pendingSticker = nil }
    }

    private var stats: some View {
        let made = stickers.filter(\.isOwnOriginal).count
        let progress = CollectionProgress(all: stickers)
        return HStack(spacing: Theme.Space.m) {
            statTile("\(made)", made == 1 ? "sticker made" : "stickers made")
            statTile("\(progress.percent)%", "collected")
        }
    }

    private func statTile(_ value: String, _ label: String) -> some View {
        VStack(spacing: Theme.Space.xs) {
            Text(value).font(Theme.Fonts.title).foregroundStyle(Theme.pinkInk)
            Text(label).font(Theme.Fonts.caption).foregroundStyle(Theme.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(Theme.pinkMist))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).strokeBorder(Theme.pink, lineWidth: 1))
    }

    private func save() {
        let me = self.me
        me.name = trimmedName.isEmpty ? "You" : trimmedName
        me.avatarData = avatarData
        me.avatarIsSticker = avatarIsSticker && avatarData != nil
        me.originalAvatarData = me.avatarIsSticker ? originalData : nil
        try? modelContext.save()
        People.shared.reload(from: modelContext)
        savedTick += 1
        dismiss()
    }
}

#if DEBUG
#Preview {
    ProfileView()
        .modelContainer(PreviewContainer.container)
}
#endif
