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

    private var me: Friend { SeedData.ensureMe(modelContext) }

    private var previewImage: UIImage {
        avatarData.flatMap(UIImage.init(data:)) ?? AvatarRenderer.initial(trimmedName.isEmpty ? "You" : trimmedName)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Space.xl) {
                    PersonAvatarView(image: previewImage, size: 140)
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
                        Button("Use initial instead") { avatarData = nil }
                            .font(Theme.Fonts.caption)
                            .foregroundStyle(Theme.pinkDeep)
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
                    Button("Save", action: save).fontWeight(.bold)
                }
            }
            .onAppear {
                name = me.name
                avatarData = me.avatarData
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        avatarData = AvatarRenderer.avatarData(from: image)
                    }
                }
            }
            .fullScreenCover(isPresented: $showsCamera) {
                SelfieCamera { image in avatarData = AvatarRenderer.avatarData(from: image) }
                    .ignoresSafeArea()
            }
            .sensoryFeedback(.success, trigger: savedTick)
        }
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.pack)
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
