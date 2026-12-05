import SwiftUI

/// Small "Next credit in 7h 37m" line shown under the compact credits pill.
/// Hidden when credits are full; ticks once a second only while a credit is on its way.
struct NextCreditCaption: View {
    private let credits = PackCredits.shared

    var body: some View {
        if credits.nextCreditDate != nil {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                if let next = credits.nextCreditDate(at: context.date) {
                    Label("Next credit in \(PackCredits.countdown(to: next, from: context.date))",
                          systemImage: "clock")
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.inkSecondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                }
            }
        }
    }
}
