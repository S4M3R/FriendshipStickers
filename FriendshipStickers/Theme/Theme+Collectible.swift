import SwiftUI

/// Extra tokens for the collectible visuals (Reveal/Book track). Base tokens live in Theme.swift.
extension Theme {
    static let goldRing = LinearGradient(
        colors: [Color(hex: 0xFFE9A8), Color(hex: 0xFFD36E), Color(hex: 0xE8A93A), Color(hex: 0xFFD36E)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let holoAngular = AngularGradient(colors: holoColors, center: .center)

    static let statBar = LinearGradient(colors: [pink, pinkDeep], startPoint: .leading, endPoint: .trailing)

    static let sparkleColors: [Color] = [pinkDeep, legendaryGold, Color(hex: 0xB9F3FF), pink, Color(hex: 0xC8B6FF)]

    /// Border stroke style for a card/badge of the given rarity.
    static func rarityStyle(_ rarity: Rarity) -> AnyShapeStyle {
        switch rarity {
        case .common: AnyShapeStyle(pink)
        case .rare: AnyShapeStyle(rareBlue)
        case .holo: AnyShapeStyle(holoAngular)
        case .legendary: AnyShapeStyle(goldRing)
        }
    }

    enum MotionExtra {
        static let rise = Animation.spring(response: 0.3, dampingFraction: 0.75)
        static let squash = Animation.spring(response: 0.12, dampingFraction: 0.5)
        static let info = Animation.spring(response: 0.4, dampingFraction: 0.8)
    }
}

extension Text {
    /// DESIGN.md caption: 12 semibold, uppercase, tracking 1.
    func captionStyle() -> some View {
        self.font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
    }
}
