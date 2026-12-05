import SwiftUI

/// Scale-on-press for chips and stickers in the Book (DESIGN.md: 0.96, press spring).
struct BookPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}
