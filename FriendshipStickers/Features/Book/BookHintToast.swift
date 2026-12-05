import SwiftUI

/// Bottom capsule toast for locked-slot hints ("Get packs from Maria to find this one").
struct BookHintToast: View {
    let text: String
    let onTap: () -> Void

    var body: some View {
        Label(text, systemImage: "lock.fill")
            .font(Theme.Fonts.headline)
            .foregroundStyle(Theme.pinkInk)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Theme.Space.l)
            .padding(.vertical, Theme.Space.m)
            .background(Capsule().fill(Theme.pinkMist))
            .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 2))
            .shadow(color: Theme.shadow, radius: 10, y: 4)
            .padding(.horizontal, Theme.Space.l)
            .padding(.bottom, Theme.Space.l)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .onTapGesture(perform: onTap)
    }
}
