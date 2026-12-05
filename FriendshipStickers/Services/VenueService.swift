import CoreLocation
import Foundation
import MapKit

/// Nearest named venue around a coordinate (MapKit points of interest, ~150m), plus its city.
struct Venue: Sendable {
    let name: String
    let city: String?
    var address: String? = nil
    /// Friendly MapKit POI category ("Cafe", "Museum"...), when known.
    var category: String? = nil
    /// Meters from the shot.
    var distance: Double = 0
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
            let pm = best.0.placemark
            let street = [pm.subThoroughfare, pm.thoroughfare].compactMap { $0 }.joined(separator: " ")
            return Venue(name: name, city: pm.locality, address: street.isEmpty ? nil : street,
                         category: best.0.pointOfInterestCategory.map(categoryName), distance: best.1)
        } catch {
            #if DEBUG
            print("[Venue] \(error.localizedDescription)")
            #endif
            return nil
        }
    }

    /// "MKPOICategoryNightlife" -> "Nightlife", "MKPOICategoryAmusementPark" -> "Amusement Park".
    static func categoryName(_ category: MKPointOfInterestCategory) -> String {
        let raw = category.rawValue.replacingOccurrences(of: "MKPOICategory", with: "")
        var out = ""
        for ch in raw {
            if ch.isUppercase, !out.isEmpty { out.append(" ") }
            out.append(ch)
        }
        return out
    }
}
