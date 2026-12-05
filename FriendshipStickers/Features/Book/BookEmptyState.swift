import SwiftUI

/// Big friendly placeholder: whole Book empty, or a filtered list with nothing in it.
struct BookEmptyState: View {
    var symbol: String = "sparkles"
    var title: String = "Your book is empty"
    var message: String = "Snap anything on the Make tab, or open a pack from a friend."

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            ZStack {
                Circle().fill(Theme.pink.opacity(0.5)).frame(width: 140, height: 140)
                Image(systemName: symbol)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.pinkInk)
            }
            Text(title)
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
            Text(message)
                .font(Theme.Fonts.body)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.Space.xl)
    }
}
