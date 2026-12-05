import SwiftUI

/// Three pink dots hopping in sequence under the stage title. Reduce Motion: they fade instead.
struct ProcessingDots: View {
    var isPaused = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: isPaused)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: Theme.Space.s) {
                ForEach(0..<3, id: \.self) { i in
                    let phase = max(0, sin((t * 2 * .pi / 1.2) - Double(i) * 0.9))
                    Circle()
                        .fill(Theme.pinkDeep)
                        .frame(width: 7, height: 7)
                        .offset(y: reduceMotion ? 0 : -6 * phase)
                        .opacity(0.45 + 0.55 * phase)
                }
            }
            .frame(height: 14)
        }
        .accessibilityHidden(true)
    }
}
