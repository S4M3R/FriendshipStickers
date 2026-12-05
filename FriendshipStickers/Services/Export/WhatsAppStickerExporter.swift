import UIKit

/// Exports stickers as a WhatsApp sticker pack using WhatsApp's official third-party
/// import flow: pack JSON on the pasteboard + `whatsapp://stickerPack`.
/// Rules: 3–30 stickers, each 512×512 WebP ≤ 100 KB, 96×96 PNG tray icon.
enum WhatsAppStickerExporter {
    static let minimumStickers = 3
    static let maximumStickers = 30

    enum ExportError: LocalizedError {
        case notEnoughStickers, encodingFailed, whatsAppUnavailable
        var errorDescription: String? {
            switch self {
            case .notEnoughStickers: "Collect at least \(WhatsAppStickerExporter.minimumStickers) stickers to make a WhatsApp pack."
            case .encodingFailed: "Couldn't prepare the stickers for WhatsApp."
            case .whatsAppUnavailable: "WhatsApp isn't installed on this iPhone."
            }
        }
    }

    /// Builds the pack and hands it to WhatsApp, which asks the user to add it.
    @MainActor
    static func export(images: [UIImage]) async throws {
        let images = Array(images.prefix(maximumStickers))
        guard images.count >= minimumStickers else { throw ExportError.notEnoughStickers }
        let json = try await Task.detached(priority: .userInitiated) { try await packJSON(images) }.value

        UIPasteboard.general.setItems(
            [["net.whatsapp.third-party.sticker-pack": json]],
            options: [.localOnly: true, .expirationDate: Date(timeIntervalSinceNow: 60)])
        guard let url = URL(string: "whatsapp://stickerPack"),
              await UIApplication.shared.open(url) else { throw ExportError.whatsAppUnavailable }
    }

    private static func packJSON(_ images: [UIImage]) async throws -> Data {
        // Encode in parallel; the encoder is pure Swift and CPU bound.
        let webps = await withTaskGroup(of: (Int, Data?).self) { group in
            for (i, image) in images.enumerated() {
                group.addTask {
                    guard let rgba = StickerRaster.rgba(image, side: 512, margin: 16) else { return (i, nil) }
                    return (i, WebPEncoder.encode(rgba: rgba, width: 512, height: 512, maxBytes: 100_000))
                }
            }
            var results = [Data?](repeating: nil, count: images.count)
            for await (i, data) in group { results[i] = data }
            return results.compactMap { $0 }
        }
        guard webps.count >= minimumStickers,
              let tray = StickerRaster.png(images[0], side: 96, margin: 4) else { throw ExportError.encodingFailed }

        let pack: [String: Any] = [
            "identifier": "friendshipstickers.book",
            "name": "Friendship Stickers",
            "publisher": "Friendship Stickers",
            "tray_image": tray.base64EncodedString(),
            "ios_app_store_link": "",
            "android_play_store_link": "",
            "animated_sticker_pack": false,
            "stickers": webps.map { ["image_data": $0.base64EncodedString(), "emojis": ["💖"]] },
        ]
        return try JSONSerialization.data(withJSONObject: pack)
    }
}
