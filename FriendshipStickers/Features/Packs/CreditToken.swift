import SwiftUI

/// One pack credit: a glossy pink coin with a tiny pack notch when filled, a dashed ring when empty.
struct CreditToken: View {
    let filled: Bool
    var size: CGFloat = 18

    var body: some View {
        ZStack {
            if filled {
                Circle()
                    .fill(LinearGradient(colors: [Theme.pink, Theme.pinkDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                Circle()
                    .strokeBorder(Theme.stickerBorder, lineWidth: size * 0.12)
                RoundedRectangle(cornerRadius: size * 0.08)
                    .fill(Theme.stickerBorder)
                    .frame(width: size * 0.32, height: size * 0.42)
                Circle()
                    .trim(from: 0.6, to: 0.8)
                    .stroke(Theme.stickerBorder.opacity(0.7), style: StrokeStyle(lineWidth: size * 0.08, lineCap: .round))
                    .padding(size * 0.22)
            } else {
                Circle()
                    .fill(Theme.pinkMist)
                Circle()
                    .strokeBorder(Theme.pink, style: StrokeStyle(lineWidth: size * 0.1, dash: [size * 0.16, size * 0.12]))
            }
        }
        .frame(width: size, height: size)
        .shadow(color: filled ? Theme.shadow : .clear, radius: 2, y: 1)
    }
}
