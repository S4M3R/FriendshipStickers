import Observation
import SwiftData
import SwiftUI

/// State for "Add place lore" in the sticker detail. Owned by `StickerDetailView` (not the button)
/// so it survives the detail switching to its scrolling lore layout after a successful refresh.
@MainActor
@Observable
final class PlaceRefresher {
    let pipeline = StickerPipeline()
    var message: String?
    var successCount = 0
    var failureCount = 0

    var isRunning: Bool { pipeline.isRunning }
    var stage: String { pipeline.stage }

    func refresh(_ sticker: Sticker, in context: ModelContext) {
        guard !pipeline.isRunning else { return }
        message = nil
        Task {
            let result = await pipeline.refreshWithPlace(sticker: sticker, in: context)
            withAnimation(Theme.Motion.press) {
                switch result {
                case let .updated(venue, restyled):
                    message = restyled ? "Restyled at \(venue) ✨" : "Lore added from \(venue) (art unchanged)"
                    successCount += 1
                case let .failed(text):
                    message = text
                    failureCount += 1
                }
            }
        }
    }
}
