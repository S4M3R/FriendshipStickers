import SwiftUI

/// Time-driven "floating card" pose shared by the processing card and its contact shadow, so the
/// two stay in sync without passing state around (both sample the same clock).
enum CardFloat {
    struct Pose {
        /// Rotation around Y, degrees (positive turns the right edge away).
        var yaw: Double = 0
        /// Rotation around X, degrees (positive tips the top edge away).
        var pitch: Double = 0
        /// How far the card has risen off the "table", points.
        var lift: CGFloat = 0
        /// 0 at rest/landing … 1 fully alive. Effects fade in with it.
        var amount: Double = 0

        static let rest = Pose()
    }

    /// Eases the motion in after the card lands, so the fly-in from the camera stays clean.
    static func ramp(at date: Date, since start: Date?) -> Double {
        guard let start else { return 0 }
        let x = min(1, max(0, (date.timeIntervalSince(start) - 0.45) / 1.1))
        return x * x * (3 - 2 * x)
    }

    static func pose(at date: Date, since start: Date?, tilt: CGSize) -> Pose {
        let k = ramp(at: date, since: start)
        guard k > 0 else { return .rest }
        let t = date.timeIntervalSinceReferenceDate
        // Incommensurate periods so the sway never visibly loops.
        let yaw = sin(t * 2 * .pi / 5.6) * 14 + Double(tilt.width) * 16
        // Resting pitch of +6° so we always look slightly down onto the card and see its edge.
        let pitch = 6 + sin(t * 2 * .pi / 4.3 + 1.1) * 6 - Double(tilt.height) * 14
        let lift = (sin(t * 2 * .pi / 3.4) * 0.5 + 0.5) * 12
        return Pose(yaw: yaw * k, pitch: pitch * k, lift: CGFloat(lift * k), amount: k)
    }
}
