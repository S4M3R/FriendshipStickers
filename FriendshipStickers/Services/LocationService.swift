import CoreLocation
import Foundation

/// A coordinate that can cross actors.
struct GeoPoint: Sendable, Equatable {
    let latitude: Double
    let longitude: Double
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}

/// One-shot, when-in-use location for tagging stickers. Never blocks long: nil when denied,
/// unavailable or slow. Permission is requested lazily (first time the Make tab appears).
@MainActor
final class LocationService: NSObject, CLLocationManagerDelegate {
    static let shared = LocationService()

    private let manager = CLLocationManager()
    private var waiters: [CheckedContinuation<CLLocation?, Never>] = []
    private var authWaiters: [CheckedContinuation<Bool, Never>] = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    private var authorized: Bool {
        let s = manager.authorizationStatus
        return s == .authorizedWhenInUse || s == .authorizedAlways
    }

    /// Ask for permission if undecided; warm up a fix if already allowed.
    func prepare() {
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        default: break
        }
    }

    /// Asks for when-in-use permission if undecided and waits (up to `timeout`) for the answer.
    /// True when location is allowed.
    func ensureAuthorized(timeout: TimeInterval = 30) async -> Bool {
        guard manager.authorizationStatus == .notDetermined else { return authorized }
        return await withCheckedContinuation { cont in
            authWaiters.append(cont)
            if authWaiters.count == 1 { manager.requestWhenInUseAuthorization() }
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(timeout))
                self?.resolveAuth()
            }
        }
    }

    private func resolveAuth() {
        let pending = authWaiters
        authWaiters = []
        pending.forEach { $0.resume(returning: authorized) }
    }

    /// Current coordinate (recent cached fix, else a fresh one-shot fix), or nil within `timeout`.
    func current(timeout: TimeInterval = 4) async -> GeoPoint? {
        guard authorized else { return nil }
        if let loc = manager.location, -loc.timestamp.timeIntervalSinceNow < 120,
           loc.horizontalAccuracy >= 0, loc.horizontalAccuracy < 200 {
            return GeoPoint(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude)
        }
        let fallback = manager.location
        let fix: CLLocation? = await withCheckedContinuation { cont in
            waiters.append(cont)
            if waiters.count == 1 { manager.requestLocation() }
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(timeout))
                self?.resolve(nil)
            }
        }
        guard let loc = fix ?? fallback, loc.horizontalAccuracy >= 0, loc.horizontalAccuracy < 1000 else { return nil }
        return GeoPoint(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude)
    }

    private func resolve(_ location: CLLocation?) {
        let pending = waiters
        waiters = []
        pending.forEach { $0.resume(returning: location) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let last = locations.last
        Task { @MainActor in self.resolve(last) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.resolve(nil) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            if self.manager.authorizationStatus != .notDetermined { self.resolveAuth() }
            if self.authorized { self.manager.requestLocation() } else { self.resolve(nil) }
        }
    }
}
