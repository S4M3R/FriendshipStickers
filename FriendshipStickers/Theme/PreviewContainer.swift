#if DEBUG
import SwiftData
import SwiftUI

/// In-memory SwiftData container seeded with SeedData, for #Previews only.
@MainActor
enum PreviewContainer {
    static let container: ModelContainer = {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let c = try! ModelContainer(for: Sticker.self, Pack.self, Friend.self, configurations: config)
        SeedData.seedIfNeeded(c.mainContext)
        return c
    }()

    static var allStickers: [Sticker] {
        (try? container.mainContext.fetch(FetchDescriptor<Sticker>())) ?? []
    }

    static func sticker(_ rarity: Rarity) -> Sticker {
        allStickers.first { $0.rarity == rarity } ?? allStickers[0]
    }

    static func oneOfEachRarity() -> [Sticker] {
        Rarity.allCases.compactMap { r in allStickers.first { $0.rarity == r } }
    }
}
#endif
