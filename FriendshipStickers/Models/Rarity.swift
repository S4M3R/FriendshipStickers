import SwiftUI

enum Rarity: String, Codable, CaseIterable, Identifiable, Comparable {
    case common, rare, holo, legendary
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var rank: Int { Rarity.allCases.firstIndex(of: self)! }
    var isShiny: Bool { self == .holo || self == .legendary }
    var color: Color {
        switch self {
        case .common: Theme.pink
        case .rare: Theme.rareBlue
        case .holo: Theme.holoColors[1]
        case .legendary: Theme.legendaryGold
        }
    }
    static func < (a: Rarity, b: Rarity) -> Bool { a.rank < b.rank }
}
