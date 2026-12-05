import UIKit

/// Stand-in portrait sticker for a friend, used as the cover image on their packs when
/// there's no real photo. Deterministic per name, so a friend always gets the same face.
enum FriendAvatar {
    private static let known: [String: String] = [
        "Maria": "💃🏻", "Sam": "🧢", "Juno": "🪐", "Leo": "🦁",
        "Fede": "🐸", "Cami": "🌻", "Nico": "🛹", "Pau": "🎀",
    ]
    private static let pool = ["🦄", "🍓", "🌈", "🐱", "🍩", "🌙", "🦋", "🍒", "⭐️", "🐼"]
    private static var cache: [String: UIImage] = [:]

    static func emoji(for name: String) -> String {
        if let e = known[name] { return e }
        // Stable across launches (unlike `hashValue`).
        let sum = name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return pool[sum % pool.count]
    }

    static func imageData(for name: String) -> Data? {
        SeedData.emojiSticker(emoji(for: name))
    }

    static func image(for name: String) -> UIImage? {
        if let cached = cache[name] { return cached }
        let image = imageData(for: name).flatMap(UIImage.init(data:))
        cache[name] = image
        return image
    }
}
