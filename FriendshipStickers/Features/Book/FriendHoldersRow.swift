import SwiftUI

/// Compact "who has it" row under a book slot: up to 3 overlapping friend avatars (white ring,
/// pink dot = has a spare) plus "+N". Empty when nobody has it, but always the same height.
struct FriendHoldersRow: View {
    let key: UUID
    var maxShown = 3

    static let height: CGFloat = 20
    private let size: CGFloat = 18

    var body: some View {
        let holders = FriendInventory.shared.holders(of: key)
        HStack(spacing: Theme.Space.xs) {
            if !holders.isEmpty {
                HStack(spacing: -size * 0.35) {
                    ForEach(holders.prefix(maxShown)) { h in
                        PersonAvatarView(image: h.image, size: size, isSticker: false)
                            .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: 1.5))
                            .overlay(alignment: .topTrailing) {
                                if h.hasSpare {
                                    Circle()
                                        .fill(Theme.pinkDeep)
                                        .frame(width: 7, height: 7)
                                        .overlay(Circle().strokeBorder(Theme.stickerBorder, lineWidth: 1))
                                        .offset(x: 2, y: -2)
                                }
                            }
                    }
                }
                if holders.count > maxShown {
                    Text("+\(holders.count - maxShown)")
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkInk)
                        .monospacedDigit()
                }
            }
        }
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(holders.isEmpty ? "" : "\(holders.count) friends have this, \(holders.filter(\.hasSpare).count) with a spare")
        .accessibilityHidden(holders.isEmpty)
    }
}
