import SwiftUI

/// Small album number tag ("#3") in a slot's corner.
struct BookSlotNumber: View {
    let number: Int
    let filled: Bool

    var body: some View {
        Text("#\(number)")
            .font(Theme.Fonts.stat)
            .foregroundStyle(filled ? Theme.pinkInk : Theme.inkSecondary)
            .padding(.horizontal, Theme.Space.xs + 2)
            .padding(.vertical, 2)
            .background(Capsule().fill(filled ? Theme.pink : Theme.pinkMist))
            .overlay(Capsule().strokeBorder(Theme.stickerBorder, lineWidth: 1.5))
    }
}
