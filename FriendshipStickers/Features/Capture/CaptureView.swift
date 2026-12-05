import SwiftUI

/// PLACEHOLDER — owned by the Capture/Pipeline track.
/// Contract: capture photo -> story -> StickerPipeline -> insert Sticker -> RevealView -> onFinished().
struct CaptureView: View {
    var onFinished: () -> Void
    var body: some View {
        Text("Capture").font(Theme.Fonts.display)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
    }
}
