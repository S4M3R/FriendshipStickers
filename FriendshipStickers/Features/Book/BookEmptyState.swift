import SwiftUI

/// Big friendly placeholder: whole Book empty, or a filtered list with nothing in it.
struct BookEmptyState: View {
    var title: String = "Your book is empty"
    var message: String = "Snap anything on the Make tab, or open a pack from a friend."

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Image("IllustrationEmptyAlbum")
                .resizable()
                .scaledToFit()
                .frame(width: 140, height: 140)
                .accessibilityHidden(true)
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
