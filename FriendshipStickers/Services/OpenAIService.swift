import Foundation
import UIKit

/// OpenAI chat completions in JSON mode -> `StickerText`.
/// Returns nil without a key or on failure; callers use `FallbackTextGenerator`.
enum OpenAIService {
    static let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!
    static let model = "gpt-4o-mini"
    static let timeout: TimeInterval = 15

    /// `photoJPEG`: optional small JPEG of the shot, sent as vision input so the card can riff on
    /// what's in the picture (essential when there's no story).
    static func writeCard(kind: StickerKind, story: String, placeName: String,
                          placeContext: PlaceContext?, photoJPEG: Data? = nil) async -> StickerText? {
        guard let key = Secrets.openAI else { return nil }

        let system = """
        You write the text for pink collectible stickers in a playful friendship sticker app. \
        Tone: playful, warm, funny, short. Never mean. Reply with JSON only, exactly this shape:
        {"name": string, "flavor": string, "stats": [{"name": string, "value": integer 0-10}], "rarity": "common"|"rare"|"holo"|"legendary"}
        Rules: name is a 2-3 word collectible title (like "Spicy Maria" or "Taco Hideout"). \
        flavor is one sentence, max 90 characters. Exactly 3 stats.
        """

        let user: String
        switch kind {
        case .friend:
            if story.isEmpty {
                user = """
                Sticker type: FRIEND. There is no story, \(photoJPEG == nil ? "and no photo, so invent a fun, generic bestie" : "so riff on what you see in the photo (outfit, pose, expression, props, vibe, setting)").
                Name: a playful 2-3 word nickname built from a visible detail (like "Sunglasses Sam" or "Captain Hoodie"). Never guess real names, never comment on body, age, or attractiveness.
                Flavor: one funny, affectionate line about the vibe.
                Stats must be: "Chaos", "Loyalty", plus one fun one-word stat inspired by the photo.
                Rarity: mostly common or rare.
                """
            } else {
                user = """
                Sticker type: FRIEND.
                One-line story about them: "\(story)"
                Stats must be: "Chaos", "Loyalty", plus one fun one-word stat inspired by the story\(photoJPEG == nil ? "" : " (and the photo)").
                Rarity: mostly common or rare; holo or legendary only for truly wild, legendary-sounding stories.
                """
            }
        case .place:
            let lore = placeContext.map { $0.summary.isEmpty ? "No web results found (very obscure spot)." : $0.summary }
                ?? "No web info available."
            user = """
            Sticker type: PLACE.
            Place name: "\(placeName)"
            User's note: "\(story.isEmpty ? "(none)" : story)"
            What the web says:
            \(lore)
            Stats must be: "Coziness", "Hidden-ness", plus one fun one-word stat inspired by the place.
            Rarity is driven by how hidden the spot is: Hidden-ness 9-10 -> legendary, 7-8 -> holo, 5-6 -> rare, else common.
            Famous, well-reviewed chains are not hidden.
            """
        }

        // Vision input: content parts with a low-detail inline image (cheap, ~85 tokens).
        let userContent: Any
        if let photoJPEG {
            userContent = [
                ["type": "text", "text": user],
                ["type": "image_url", "image_url": [
                    "url": "data:image/jpeg;base64,\(photoJPEG.base64EncodedString())",
                    "detail": "low",
                ]],
            ] as [[String: Any]]
        } else {
            userContent = user
        }

        let body: [String: Any] = [
            "model": model,
            "response_format": ["type": "json_object"],
            "temperature": 0.9,
            "max_tokens": 250,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": userContent],
            ],
        ]

        var request = URLRequest(url: endpoint, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                log("bad response: \(String(data: data, encoding: .utf8)?.prefix(300) ?? "")")
                return nil
            }
            let completion = try JSONDecoder().decode(Completion.self, from: data)
            guard let content = completion.choices.first?.message.content,
                  let contentData = content.data(using: .utf8) else { return nil }
            var text = try JSONDecoder().decode(StickerText.self, from: contentData)
            guard !text.name.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
            if text.stats.count < 3 {
                let filler = FallbackTextGenerator.make(kind: kind, story: story, placeName: placeName,
                                                        placeContext: placeContext).stats
                text.stats += filler.filter { f in !text.stats.contains { $0.name == f.name } }
            }
            text.stats = Array(text.stats.prefix(3))
            return text
        } catch {
            log("error: \(error.localizedDescription)")
            return nil
        }
    }

    /// Downscaled JPEG (longest side `maxSide`) for vision input. Nil if encoding fails.
    static func visionJPEG(_ image: UIImage, maxSide: CGFloat = 512) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1, maxSide / max(size.width, size.height))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let small = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return small.jpegData(compressionQuality: 0.7)
    }

    private struct Completion: Decodable {
        struct Choice: Decodable { let message: Message }
        struct Message: Decodable { let content: String? }
        let choices: [Choice]
    }

    private static func log(_ message: String) {
        #if DEBUG
        print("[OpenAI] \(message)")
        #endif
    }
}
