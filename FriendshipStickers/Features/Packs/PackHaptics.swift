import UIKit

/// Imperative haptics for the timed pack-opening sequence.
enum PackHaptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let g = UIImpactFeedbackGenerator(style: style)
        g.prepare()
        g.impactOccurred()
    }
    private static let rip = UIImpactFeedbackGenerator(style: .rigid)
    /// One fiber giving way. Fire rapidly with uneven intensity for a ripping feel.
    static func ripTick(_ intensity: CGFloat) {
        rip.impactOccurred(intensity: min(1, max(0.2, intensity)))
    }
    static func prepareRip() { rip.prepare() }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
