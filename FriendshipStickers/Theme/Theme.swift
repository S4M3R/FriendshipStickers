import SwiftUI

/// Design tokens. See DESIGN.md. Never hardcode colors/fonts in views.
enum Theme {
    // MARK: Colors
    static let pink = Color(hex: 0xFFBAFF)        // primary
    static let pinkDeep = Color(hex: 0xF07CF0)
    static let pinkInk = Color(hex: 0x7A1F7A)
    static let pinkSoft = Color(hex: 0xFFE6FF)
    static let pinkMist = Color(hex: 0xFFF5FF)
    static let ink = Color(hex: 0x2B1630)
    static let inkSecondary = Color(hex: 0x2B1630).opacity(0.6)
    static let stickerBorder = Color.white
    static let shadow = Color(hex: 0x7A1F7A).opacity(0.25)

    static let rareBlue = Color(hex: 0x9EC5FF)
    static let legendaryGold = Color(hex: 0xFFD36E)
    static let holoColors: [Color] = [
        Color(hex: 0xFFBAFF), Color(hex: 0xB9F3FF), Color(hex: 0xFFF6A8),
        Color(hex: 0xC8B6FF), Color(hex: 0xFFBAFF),
    ]

    static let background = LinearGradient(
        colors: [pinkMist, pinkSoft], startPoint: .top, endPoint: .bottom)

    // MARK: Typography (SF Rounded)
    enum Fonts {
        static let display = Font.system(size: 34, weight: .heavy, design: .rounded)
        static let title = Font.system(size: 22, weight: .bold, design: .rounded)
        static let headline = Font.system(size: 17, weight: .semibold, design: .rounded)
        static let body = Font.system(size: 16, weight: .regular, design: .rounded)
        static let flavor = Font.system(size: 15, weight: .medium, design: .rounded).italic()
        static let stat = Font.system(size: 13, weight: .bold, design: .rounded).monospacedDigit()
        static let caption = Font.system(size: 12, weight: .semibold, design: .rounded)
    }

    // MARK: Spacing
    enum Space {
        static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12
        static let l: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 32
    }

    // MARK: Radii
    enum Radius {
        static let chip: CGFloat = 10, button: CGFloat = 18, card: CGFloat = 24, pack: CGFloat = 28
    }

    // MARK: Motion
    enum Motion {
        static let peel = Animation.spring(response: 0.5, dampingFraction: 0.7)
        static let drop = Animation.spring(response: 0.45, dampingFraction: 0.55)
        static let flip = Animation.spring(response: 0.6, dampingFraction: 0.8)
        static let tear = Animation.spring(response: 0.4, dampingFraction: 0.7)
        static let fan = Animation.spring(response: 0.5, dampingFraction: 0.75)
        static let press = Animation.spring(response: 0.25, dampingFraction: 0.7)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// Pink capsule primary button with press scale.
struct PinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.Fonts.headline)
            .foregroundStyle(Theme.pinkInk)
            .padding(.vertical, Theme.Space.l)
            .padding(.horizontal, Theme.Space.xl)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(configuration.isPressed ? Theme.pinkDeep : Theme.pink))
            .shadow(color: Theme.shadow, radius: 8, y: 6)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}
