import Foundation

/// OpenAI chat completions in JSON mode -> `StickerText`.
/// Returns nil without a key or on failure; callers use `FallbackTextGenerator`.
enum OpenAIService {
    static let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!
    static let model = "gpt-4o-mini"
    static let timeout: TimeInterval = 15

    static func writeCard(kind: StickerKind, story: String, placeName: String,
                          placeContext: PlaceContext?) async -> StickerText? {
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
            user = """
            Sticker type: FRIEND.
            One-line story about them: "\(story)"
            Stats must be: "Chaos", "Loyalty", plus one fun one-word stat inspired by the story.
            Rarity: mostly common or rare; holo or legendary only for truly wild, legendary-sounding stories.
            """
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

        let body: [String: Any] = [
            "model": model,
            "response_format": ["type": "json_object"],
            "temperature": 0.9,
            "max_tokens": 250,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user],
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
