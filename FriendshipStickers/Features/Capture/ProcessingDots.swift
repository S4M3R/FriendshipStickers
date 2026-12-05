import SwiftUI

/// Three pink dots hopping in sequence under the stage title. Plain implicit offset animations
/// with staggered delays (no per-frame clock). Reduce Motion: they pulse opacity instead.
struct ProcessingDots: View {
    var isPaused = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hop = false

    var body: some View {
        HStack(spacing: Theme.Space.s) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Theme.pinkDeep)
                    .frame(width: 7, height: 7)
                    .offset(y: hop && !reduceMotion ? -6 : 0)
                    .opacity(hop ? 1 : 0.45)
                    .animation(hop
                               ? .easeInOut(duration: 0.42).repeatForever(autoreverses: true).delay(Double(i) * 0.14)
                               : nil,
                               value: hop)
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
        .onAppear { hop = !isPaused }
        .onChange(of: isPaused) { _, paused in hop = !paused }
    }
}
