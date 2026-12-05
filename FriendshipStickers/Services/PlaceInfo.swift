import Foundation

/// Everything we learned about a place sticker's venue (MapKit + Context.dev + grounded fun facts).
/// Stored JSON-encoded on `Sticker.placeInfoData`; every field is optional-tolerant so old blobs keep decoding.
struct PlaceInfo: Codable, Sendable, Hashable {
    struct WebResult: Codable, Sendable, Hashable {
        var title: String
        var url: String
        var snippet: String
        var domain: String
        /// Favicon / thumbnail URL from the API, when it gives one.
        var imageURL: String?

        /// Favicon: API image if present, else Google's favicon service for the domain.
        var faviconURL: URL? {
            if let imageURL, let url = URL(string: imageURL) { return url }
            return URL(string: "https://www.google.com/s2/favicons?domain=\(domain)&sz=64")
        }
    }

    struct Social: Codable, Sendable, Hashable {
        var type: String
        var url: String
    }

    /// Context.dev brand API result for the venue's official domain.
    struct Brand: Codable, Sendable, Hashable {
        var name: String?
        var domain: String
        var description: String?
        var slogan: String?
        var logoURL: String?
        /// Hex strings like "#06a4e3".
        var colors: [String]
        var socials: [Social]
    }

    var venueName: String
    var city: String?
    var address: String?
    var category: String?
    var summary: String
    var facts: [String]
    var results: [WebResult]
    var brand: Brand?
    var fetchedAt: Date

    init(venueName: String, city: String? = nil, address: String? = nil, category: String? = nil,
         summary: String = "", facts: [String] = [], results: [WebResult] = [], brand: Brand? = nil,
         fetchedAt: Date = .now) {
        self.venueName = venueName
        self.city = city
        self.address = address
        self.category = category
        self.summary = summary
        self.facts = facts
        self.results = results
        self.brand = brand
        self.fetchedAt = fetchedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        venueName = (try? c.decode(String.self, forKey: .venueName)) ?? ""
        city = try? c.decode(String.self, forKey: .city)
        address = try? c.decode(String.self, forKey: .address)
        category = try? c.decode(String.self, forKey: .category)
        summary = (try? c.decode(String.self, forKey: .summary)) ?? ""
        facts = (try? c.decode([String].self, forKey: .facts)) ?? []
        results = (try? c.decode([WebResult].self, forKey: .results)) ?? []
        brand = try? c.decode(Brand.self, forKey: .brand)
        fetchedAt = (try? c.decode(Date.self, forKey: .fetchedAt)) ?? .distantPast
    }

    /// "Category · City" line (either part may be missing).
    var subtitle: String {
        [category, city].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    /// Something worth showing beyond the name.
    var hasLore: Bool { !summary.isEmpty || !facts.isEmpty || !results.isEmpty || brand != nil }

    var encoded: Data? { try? JSONEncoder().encode(self) }
    static func decode(_ data: Data?) -> PlaceInfo? {
        data.flatMap { try? JSONDecoder().decode(PlaceInfo.self, from: $0) }
    }
}
