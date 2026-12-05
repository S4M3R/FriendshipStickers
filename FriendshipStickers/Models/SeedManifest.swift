import Foundation

/// The bundled demo seed (`Resources/Seed/seed.json` + `seed_*.jpg/png` images): friends with
/// their sticker collections, the user's starting Book and the packs waiting to be opened.
/// Ages are relative ("days ago") so the data always looks fresh on the day of the demo.
struct SeedManifest: Decodable {
    struct Stat: Decodable { let name: String; let value: Int }

    struct Item: Decodable {
        let key: String
        let file: String
        let kind: String
        let name: String
        let flavor: String
        let stats: [Stat]
        let rarity: String
        let daysAgo: Double
    }

    struct Person: Decodable {
        let key: String
        let name: String
        let avatar: String
        let daysAgo: Double
        let stickers: [Item]
    }

    struct BookEntry: Decodable {
        let friend: String
        let sticker: String
        let daysAgo: Double
    }

    struct PackEntry: Decodable {
        let friend: String
        let stickers: [String]
        let hoursAgo: Double
    }

    let friends: [Person]
    let book: [BookEntry]
    let packs: [PackEntry]

    static func load() -> SeedManifest? {
        guard let url = Bundle.main.url(forResource: "seed", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SeedManifest.self, from: data)
    }

    /// Raw bytes of a bundled seed image (`seed_maya_latte.png`).
    static func imageData(_ file: String) -> Data? {
        let ns = file as NSString
        guard let url = Bundle.main.url(forResource: ns.deletingPathExtension, withExtension: ns.pathExtension)
        else { return nil }
        return try? Data(contentsOf: url)
    }
}
