import SwiftUI

/// Pink capsule progress bar for collection completion. Static, no animation loop.
struct CollectionProgressBar: View {
    let fraction: Double
    var height: CGFloat = 10

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.pinkSoft)
                    .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 1))
                Capsule()
                    .fill(LinearGradient(colors: [Theme.pink, Theme.pinkDeep], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(fraction > 0 ? height : 0, geo.size.width * min(max(fraction, 0), 1)))
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityValue("\(Int((fraction * 100).rounded())) percent")
    }
}
