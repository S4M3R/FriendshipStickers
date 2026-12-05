import CoreMotion
import Observation
import SwiftUI

/// Shared, smoothed device-tilt provider for holo foil effects.
/// Ref-counted: call `start()` on appear and `stop()` on disappear (HoloShimmer does this for you).
/// `tilt` is roughly -1...1 on each axis (width = left/right roll, height = forward/back pitch),
/// relative to how the phone is being held (a slowly drifting baseline is subtracted).
/// On the simulator (no device motion) `isActive` stays false and views fall back to an idle sweep.
@Observable
final class MotionManager {
    static let shared = MotionManager()

    private(set) var tilt: CGSize = .zero
    private(set) var isActive = false

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var users = 0
    @ObservationIgnored private var baseline: CGSize?
    @ObservationIgnored private var smoothed: CGSize = .zero

    private init() {}

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start() {
        users += 1
        guard users == 1, manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let g = motion?.gravity else { return }
            self.ingest(CGSize(width: g.x, height: g.y))
        }
        isActive = true
    }

    func stop() {
        users = max(0, users - 1)
        guard users == 0 else { return }
        manager.stopDeviceMotionUpdates()
        isActive = false
        baseline = nil
        smoothed = .zero
        tilt = .zero
    }

    private func ingest(_ raw: CGSize) {
        var base = baseline ?? raw
        // Baseline drifts slowly toward the current pose so "how you hold it" reads as neutral.
        base.width += (raw.width - base.width) * 0.01
        base.height += (raw.height - base.height) * 0.01
        baseline = base

        let target = CGSize(width: clamp((raw.width - base.width) * 2.5),
                            height: clamp((raw.height - base.height) * 2.5))
        smoothed.width += (target.width - smoothed.width) * 0.18
        smoothed.height += (target.height - smoothed.height) * 0.18

        // Only publish visible changes (~0.5pt of foil travel): every write invalidates every
        // view reading `tilt`, and sensor noise alone used to republish on every 60Hz sample.
        if abs(smoothed.width - tilt.width) > 0.008 || abs(smoothed.height - tilt.height) > 0.008 {
            tilt = smoothed
        }
    }

    private func clamp(_ v: CGFloat) -> CGFloat { min(1, max(-1, v)) }
}
