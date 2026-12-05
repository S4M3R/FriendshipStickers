import PhotosUI
import SwiftData
import SwiftUI

/// Make tab: live camera opens immediately -> pick a style -> shutter (or library photo)
/// -> the frozen shot shrinks into a tilted sticker card and drops into processing -> Reveal.
/// Snap anything (no story); the pipeline classifies it as a person, place or thing.
struct CaptureView: View {
    var onFinished: () -> Void

    private enum Phase { case camera, processing }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL

    @State private var pipeline = StickerPipeline()
    @State private var camera = CameraController()

    @State private var phase: Phase = .camera
    @State private var style: StickerStyle = .pinkGloss
    @State private var isVisible = false
    @State private var isShooting = false

    // Capture animation
    @State private var frozen: UIImage?
    @State private var cardLanded = false
    @State private var cardSettled = false
    @State private var cardVisible = true
    @State private var flash: Double = 0
    @State private var shutterPressed = false
    @State private var shutterCount = 0
    @State private var landCount = 0
    @Namespace private var cardSpace

    @State private var libraryItem: PhotosPickerItem?
    @State private var madeSticker: Sticker?
    @State private var showReveal = false
    @State private var madeCount = 0
    /// True once the reveal fully covers the processing screen: freezes its animations.
    @State private var processingPaused = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            // Full-bleed media + the full-screen anchor the card flies from.
            ZStack {
                if phase == .camera, camera.status == .ready {
                    CameraPreview(session: camera.session)
                        .transition(.opacity)
                }
                Color.clear.matchedGeometryEffect(id: CaptureCard.fullID, in: cardSpace)
            }
            .ignoresSafeArea()

            if phase == .processing {
                ProcessingView(photo: frozen, stage: pipeline.stage, cardSlot: cardSpace, isPaused: processingPaused)
                    .transition(.opacity)
            }

            if let frozen {
                CaptureCard(image: frozen, isCard: cardLanded, isPaused: processingPaused)
                    .matchedGeometryEffect(id: cardLanded ? CaptureCard.slotID : CaptureCard.fullID,
                                           in: cardSpace, isSource: false)
                    .scaleEffect(cardLanded && !cardSettled ? 1.1 : 1)
                    .rotationEffect(.degrees(cardLanded ? ProcessingView.tilt : 0))
                    .opacity(cardVisible ? 1 : 0)
                    .allowsHitTesting(false)
            }

            if phase == .camera {
                bottomScrim.transition(.opacity)
                controls.transition(.opacity)
            }

            Theme.stickerBorder.opacity(flash)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .fontDesign(.rounded)
        .onAppear {
            isVisible = true
            if phase == .camera { Task { await camera.start() } }
        }
        .onDisappear {
            isVisible = false
            camera.stop()
        }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .camera, isVisible {
                Task { await camera.start() }
            } else {
                camera.stop()
            }
        }
        .onChange(of: libraryItem) { _, item in
            guard let item else { return }
            Task { await loadLibraryItem(item) }
        }
        .onChange(of: showReveal) { _, shown in
            guard shown else { return }
            // After the cover has slid up, stop the breathing/shine loops running underneath.
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                if showReveal { processingPaused = true }
            }
        }
        .fullScreenCover(isPresented: $showReveal) {
            if let madeSticker {
                RevealView(sticker: madeSticker, onDone: finish)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: shutterCount)
        .sensoryFeedback(.impact(weight: .light), trigger: landCount)
        .sensoryFeedback(.success, trigger: madeCount)
    }

    // MARK: - Camera controls

    private var controls: some View {
        VStack(spacing: Theme.Space.l) {
            HStack {
                Text("Snap anything")
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.pinkInk)
                    .padding(.vertical, Theme.Space.s)
                    .padding(.horizontal, Theme.Space.l)
                    .background(Capsule().fill(Theme.pinkMist.opacity(0.92)))
                    .shadow(color: Theme.shadow, radius: 6, y: 3)
                Spacer()
            }

            Spacer(minLength: 0)
            statusMessage
            Spacer(minLength: 0)

            stylePicker

            HStack {
                libraryButton
                Spacer()
                shutterButton
                Spacer()
                flipButton
            }
            .padding(.horizontal, Theme.Space.xl)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.vertical, Theme.Space.l)
    }

    /// Soft pink scrim so chips/buttons read over any photo. Full-bleed so it runs
    /// behind the tab bar, and tall so the fade starts well above the style chips.
    private var bottomScrim: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            LinearGradient(stops: [
                .init(color: Theme.pinkInk.opacity(0), location: 0),
                .init(color: Theme.pinkInk.opacity(0.12), location: 0.35),
                .init(color: Theme.pinkInk.opacity(0.3), location: 0.7),
                .init(color: Theme.pinkInk.opacity(0.42), location: 1),
            ], startPoint: .top, endPoint: .bottom)
            .frame(height: 420)
        }
        .ignoresSafeArea()
        .opacity(camera.status == .ready ? 1 : 0)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var statusMessage: some View {
        switch camera.status {
        case .ready:
            EmptyView()
        case .idle:
            ProgressView().tint(Theme.pinkDeep)
        case .denied:
            placeholderCard(
                title: "Camera's snoozing",
                subtitle: "Let Stickers use the camera to snap anything. Or pick a photo instead.",
                action: {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        Label("Open Settings", systemImage: "gearshape.fill")
                    }
                    .buttonStyle(PinkButtonStyle())
                })
        case .unavailable:
            placeholderCard(
                title: "No camera here",
                subtitle: "Pick a photo of anything to make a sticker.",
                action: {
                    PhotosPicker(selection: $libraryItem, matching: .images, photoLibrary: .shared()) {
                        Label("Choose a photo", systemImage: "photo.on.rectangle")
                    }
                    .buttonStyle(PinkButtonStyle())
                })
        }
    }

    private func placeholderCard<Action: View>(
        title: String, subtitle: String, @ViewBuilder action: () -> Action
    ) -> some View {
        VStack(spacing: Theme.Space.m) {
            Image("IllustrationCamera")
                .resizable()
                .scaledToFit()
                .frame(width: 68, height: 60)
                .accessibilityHidden(true)
            Text(title)
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
            Text(subtitle)
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
            action()
                .padding(.top, Theme.Space.s)
        }
        .padding(Theme.Space.xl)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous).fill(Theme.pinkMist)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .strokeBorder(Theme.pink, style: StrokeStyle(lineWidth: 3, dash: [10, 8]))
                .padding(Theme.Space.s)
        )
        .shadow(color: Theme.shadow, radius: 8, y: 6)
    }

    private var stylePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Space.s) {
                ForEach(StickerStyle.allCases) { s in
                    let selected = s == style
                    Button {
                        withAnimation(reduceMotion ? nil : Theme.Motion.press) { style = s }
                    } label: {
                        Label {
                            Text(s.label)
                        } icon: {
                            stickerIcon(s.iconAsset, fallback: s.symbol, size: 26, symbolSize: 17)
                        }
                        .font(Theme.Fonts.headline)
                        .foregroundStyle(Theme.pinkInk)
                        .padding(.vertical, Theme.Space.s)
                        .padding(.horizontal, Theme.Space.m)
                        .background(Capsule().fill(selected ? Theme.pink : Theme.pinkMist.opacity(0.92)))
                        .overlay(Capsule().strokeBorder(selected ? Theme.pinkDeep : Theme.pink, lineWidth: 2))
                        .scaleEffect(selected && !reduceMotion ? 1.08 : 1)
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

    private var shutterButton: some View {
        let enabled = camera.status == .ready && !isShooting
        return Button(action: shoot) {
            ZStack {
                Circle()
                    .strokeBorder(Theme.stickerBorder, lineWidth: 5)
                    .frame(width: 84, height: 84)
                Circle()
                    .fill(Theme.pink)
                    .frame(width: 68, height: 68)
                    .scaleEffect(shutterPressed ? 0.82 : 1)
                stickerIcon("CamIconShutter", fallback: "sparkles", size: 44, symbolSize: 24)
                    .scaleEffect(shutterPressed ? 0.82 : 1)
            }
            .shadow(color: Theme.shadow, radius: 8, y: 6)
            .scaleEffect(shutterPressed ? 0.94 : 1)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled || isShooting ? 1 : 0.45)
        .accessibilityLabel("Take photo")
    }

    private var libraryButton: some View {
        PhotosPicker(selection: $libraryItem, matching: .images, photoLibrary: .shared()) {
            roundIcon("CamIconLibrary", fallback: "photo.on.rectangle")
        }
        .disabled(isShooting)
        .accessibilityLabel("Choose from photos")
    }

    @ViewBuilder
    private var flipButton: some View {
        if camera.status == .ready && camera.canFlip {
            Button {
                camera.flip()
            } label: {
                roundIcon("CamIconFlip", fallback: "arrow.triangle.2.circlepath.camera")
                    .rotation3DEffect(.degrees(camera.position == .front ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                    .animation(reduceMotion ? nil : Theme.Motion.flip, value: camera.position)
            }
            .buttonStyle(.plain)
            .disabled(isShooting)
            .sensoryFeedback(.selection, trigger: camera.position)
            .accessibilityLabel("Flip camera")
        } else {
            Color.clear.frame(width: 52, height: 52)
        }
    }

    private func roundIcon(_ asset: String, fallback symbol: String) -> some View {
        stickerIcon(asset, fallback: symbol, size: 34, symbolSize: 20)
            .frame(width: 52, height: 52)
            .background(Circle().fill(Theme.pinkMist))
            .overlay(Circle().strokeBorder(Theme.pink, lineWidth: 2))
            .shadow(color: Theme.shadow, radius: 6, y: 3)
    }

    private func stickerIcon(_ asset: String, fallback symbol: String, size: CGFloat, symbolSize: CGFloat) -> some View {
        Group {
            if let artwork = UIImage(named: asset) {
                Image(uiImage: artwork)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: symbol)
                    .font(.system(size: symbolSize, weight: .bold))
                    .foregroundStyle(Theme.pinkInk)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    // MARK: - Actions

    private func shoot() {
        guard phase == .camera, camera.status == .ready, !isShooting else { return }
        isShooting = true
        shutterCount += 1
        withAnimation(Theme.Motion.press) { shutterPressed = true }
        withAnimation(.easeOut(duration: 0.08)) { flash = reduceMotion ? 0.5 : 1 }
        Task {
            let image = await camera.capture()
            withAnimation(Theme.Motion.press) { shutterPressed = false }
            withAnimation(.easeOut(duration: 0.35)) { flash = 0 }
            guard let image else {
                isShooting = false
                return
            }
            await land(image)
        }
    }

    private func loadLibraryItem(_ item: PhotosPickerItem) async {
        defer { libraryItem = nil }
        guard phase == .camera, !isShooting,
              let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        isShooting = true
        shutterCount += 1; SoundFX.play(.shutter) // camera path gets the system shutter sound
        await land(image)
    }

    /// Frozen photo full screen -> shrinks into a tilted sticker card -> drops into processing.
    /// Starts the pipeline right away; the animation runs alongside it (~0.8s).
    private func land(_ image: UIImage) async {
        // Pipeline gets the full-res photo; it does all of its heavy work off the main actor.
        Task { await makeSticker(from: image) }

        // The flying/floating card only needs a screen-sized, pre-decoded copy. Drawing the
        // 2048px photo (or a lazily decoded 12-48MP library image) inside the per-frame 3D card
        // meant uploading/sampling a huge texture and, for library photos, decoding on main.
        let display = await Task.detached(priority: .userInitiated) {
            Self.displayImage(image)
        }.value

        cardLanded = false
        cardSettled = false
        cardVisible = !reduceMotion
        processingPaused = false
        frozen = display
        withAnimation(.easeInOut(duration: 0.3)) { phase = .processing }

        // Let the processing view (and its card slot) lay out before flying to it.
        try? await Task.sleep(for: .milliseconds(30))

        if reduceMotion {
            cardLanded = true
            cardSettled = true
            withAnimation(.easeInOut(duration: 0.3)) { cardVisible = true }
            return
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.78)) { cardLanded = true }
        try? await Task.sleep(for: .milliseconds(380))
        withAnimation(Theme.Motion.drop) { cardSettled = true }
        landCount += 1
    }

    /// Decoded copy, longest side <= 1000px (full-screen freeze for ~0.4s, then a 170pt card).
    nonisolated private static func displayImage(_ image: UIImage) -> UIImage {
        let w = image.size.width * image.scale, h = image.size.height * image.scale
        let longest = max(w, h)
        guard longest > 0 else { return image }
        let k = min(1, 1000 / longest)
        let target = CGSize(width: (image.size.width * k * image.scale).rounded(),
                            height: (image.size.height * k * image.scale).rounded())
        if let thumb = image.preparingThumbnail(of: target) { return thumb }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    private func makeSticker(from photo: UIImage) async {
        let draft = await pipeline.make(photo: photo, kind: .thing, story: "", style: style)
        let sticker = draft.makeSticker(createdBy: "You")
        sticker.inBook = false  // sealed: it only reaches the Book when its pack is opened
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
        phase = .camera
        frozen = nil
        cardLanded = false
        cardSettled = false
        cardVisible = true
        processingPaused = false
        isShooting = false
        libraryItem = nil
    }
}
