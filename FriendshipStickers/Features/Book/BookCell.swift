import SwiftUI

/// One hand-placed collected sticker in the album, with its name underneath. Static (no foil motion).
struct BookCell: View {
    let sticker: Sticker
    var number: Int? = nil

    /// Deterministic −4…+4° resting rotation seeded by the sticker id.
    private var restingAngle: Double {
        let b = sticker.id.uuid
        return Double((Int(b.0) &+ Int(b.5) &+ Int(b.15)) % 9) - 4
    }

    var body: some View {
        VStack(spacing: Theme.Space.xs) {
            StickerView(sticker: sticker, size: 96, animatesEffects: false) // grid: still foil, no per-cell motion
                .rotationEffect(.degrees(restingAngle))
                .overlay(alignment: .bottomTrailing) {
                    PersonAvatarView(image: People.shared.creator(of: sticker).image, size: 26)
                        .offset(x: 2, y: 2)
                }
                .overlay(alignment: .topLeading) {
                    if let number { BookSlotNumber(number: number, filled: true) }
                }
                .padding(.top, Theme.Space.s)
            Text(sticker.name)
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.pinkInk)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}
