import CoreLocation
import Foundation
import MapKit

/// Nearest named venue around a coordinate (MapKit points of interest, ~150m), plus its city.
struct Venue: Sendable {
    let name: String
    let city: String?
    /// "<name>, <city>" for the web lore search.
    var query: String { [name, city].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ") }
}

enum VenueService {
    static let radius: CLLocationDistance = 150

    static func nearest(to point: GeoPoint) async -> Venue? {
        let center = CLLocation(latitude: point.latitude, longitude: point.longitude)
        let request = MKLocalPointsOfInterestRequest(center: point.coordinate, radius: radius)
        do {
            let response = try await MKLocalSearch(request: request).start()
            let best = response.mapItems
                .compactMap { item -> (MKMapItem, CLLocationDistance)? in
                    guard let name = item.name, !name.isEmpty, let loc = item.placemark.location else { return nil }
                    return (item, loc.distance(from: center))
                }
                .min { $0.1 < $1.1 }
            guard let best, best.1 <= radius, let name = best.0.name else { return nil }
            return Venue(name: name, city: best.0.placemark.locality)
        } catch {
            #if DEBUG
            print("[Venue] \(error.localizedDescription)")
            #endif
            return nil
        }
    }
}
