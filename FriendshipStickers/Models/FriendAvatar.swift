import UIKit

/// Portrait for a friend by name, used when there's no stored photo: the bundled seed selfie
/// (`seed_<name>_avatar.jpg`) when there is one, else a deterministic emoji sticker.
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
        let image = SeedManifest.imageData("seed_\(name.lowercased())_avatar.jpg").flatMap(UIImage.init(data:))
            ?? imageData(for: name).flatMap(UIImage.init(data:))
        cache[name] = image
        return image
    }
}
