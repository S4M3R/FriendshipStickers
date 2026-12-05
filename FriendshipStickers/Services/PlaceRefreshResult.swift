import Foundation

/// Outcome of `StickerPipeline.refreshWithPlace`.
enum PlaceRefreshResult: Equatable {
    /// The sticker was updated in place. `restyled`: the art changed too (else only text/lore).
    case updated(venueName: String, restyled: Bool)
    /// Nothing changed; friendly message for the user.
    case failed(String)
}
