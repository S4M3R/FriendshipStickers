import Foundation

/// Web lore for a place, from Context.dev search (+ the brand API for the venue's official site).
struct PlaceContext: Sendable {
    /// Short text (titles + snippets + official description) fed into the OpenAI prompt.
    let summary: String
    /// How many web results came back. Few results suggests a hidden spot.
    let resultCount: Int
    /// Top web results, kept for the "Place lore" section.
    var results: [PlaceInfo.WebResult] = []
    /// Brand info (logo, colors, socials) for the venue's official domain, when one was found.
    var brand: PlaceInfo.Brand? = nil
}

/// Context.dev web search (POST https://api.context.dev/v1/web/search, Bearer key) and
/// brand lookup (GET https://api.context.dev/v1/brand/retrieve?domain=...).
/// Returns nil when there is no key or the call fails; the pipeline continues without lore.
enum ContextDevService {
    static let endpoint = URL(string: "https://api.context.dev/v1/web/search")!
    static let brandEndpoint = "https://api.context.dev/v1/brand/retrieve"
    /// Search timeout.
    static let timeout: TimeInterval = 8
    /// Extra time the optional brand call may add after search.
    static let brandTimeout: TimeInterval = 5
    /// Search + brand, for callers that wrap `lookup` in a timeout.
    static var totalTimeout: TimeInterval { timeout + brandTimeout }

    static func lookup(place: String, venueName: String? = nil) async -> PlaceContext? {
        let query = place.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let key = Secrets.contextDev, !query.isEmpty else { return nil }

        var request = URLRequest(url: endpoint, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["query": "\(query) reviews vibe history", "numResults": 6]
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                log("bad response: \(String(data: data, encoding: .utf8)?.prefix(300) ?? "")")
                return nil
            }
            let raw = (json["results"] as? [[String: Any]])
                ?? ((json["data"] as? [String: Any])?["results"] as? [[String: Any]])
                ?? []
            let results = raw.compactMap(webResult).prefix(5)

            // Official site among the results -> brand API (logo, colors, socials), short budget.
            let name = (venueName ?? query.components(separatedBy: ",").first ?? query)
            var brand: PlaceInfo.Brand?
            if let domain = officialDomain(in: Array(results), venue: name) {
                brand = await withTimeout(seconds: brandTimeout) { await fetchBrand(domain: domain, key: key) }
            }

            var lines = results.prefix(4).compactMap { r -> String? in
                let line = [r.title, r.snippet].filter { !$0.isEmpty }.joined(separator: ": ")
                return line.isEmpty ? nil : String(line.prefix(260))
            }
            if let brand, let desc = brand.description, !desc.isEmpty {
                lines.append("Official site (\(brand.domain)): \(desc.prefix(400))")
            }
            return PlaceContext(summary: lines.joined(separator: "\n"), resultCount: raw.count,
                                results: Array(results), brand: brand)
        } catch {
            log("error: \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: Parsing

    private static func webResult(_ r: [String: Any]) -> PlaceInfo.WebResult? {
        guard let urlString = r["url"] as? String, let url = URL(string: urlString),
              let host = url.host else { return nil }
        let title = ((r["title"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        var snippet = (r["description"] as? String) ?? ""
        if snippet.isEmpty {
            // `highlights` may be [String] or {"highlights": [String]?}.
            if let list = r["highlights"] as? [String] {
                snippet = list.joined(separator: " ")
            } else if let list = (r["highlights"] as? [String: Any])?["highlights"] as? [String] {
                snippet = list.joined(separator: " ")
            }
        }
        let image = (r["favicon"] as? String) ?? (r["image"] as? String)
        guard !title.isEmpty || !snippet.isEmpty else { return nil }
        return PlaceInfo.WebResult(title: title.isEmpty ? domain(of: host) : title, url: urlString,
                                   snippet: snippet.trimmingCharacters(in: .whitespacesAndNewlines),
                                   domain: domain(of: host), imageURL: image)
    }

    static func domain(of host: String) -> String {
        let h = host.lowercased()
        return h.hasPrefix("www.") ? String(h.dropFirst(4)) : h
    }

    /// Review sites, socials, maps, encyclopedias: never a venue's own site.
    private static let aggregators = [
        "yelp", "tripadvisor", "reddit", "quora", "google", "facebook", "instagram", "tiktok", "twitter",
        "x.com", "youtube", "wikipedia", "wikivoyage", "foursquare", "opentable", "timeout", "eater",
        "zomato", "ubereats", "doordash", "grubhub", "booking", "expedia", "hotels.com", "airbnb",
        "linkedin", "pinterest", "medium", "apple.com", "bing", "yahoo", "thrillist", "infatuation",
        "michelin", "restaurantguru", "untappd", "mapquest", "waze", "lonelyplanet", "atlasobscura",
    ]
    /// Words too generic to identify a venue's domain.
    private static let genericWords: Set<String> = [
        "the", "and", "coffee", "cafe", "café", "restaurant", "bar", "hotel", "shop", "store", "house",
        "kitchen", "grill", "pizza", "bakery", "market", "club", "center", "centre", "park", "museum",
        "street", "plaza", "company", "co", "inc", "llc", "san", "new", "city", "official",
    ]

    /// First non-aggregator result domain that contains a distinctive word of the venue name.
    static func officialDomain(in results: [PlaceInfo.WebResult], venue: String) -> String? {
        let folded = venue.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
        let words = folded.components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 4 && !genericWords.contains($0) }
        guard !words.isEmpty else { return nil }
        for r in results {
            let d = r.domain
            guard !aggregators.contains(where: { d.contains($0) }) else { continue }
            let label = d.components(separatedBy: ".").dropLast().joined(separator: ".")
            if words.contains(where: { label.contains($0) }) { return d }
        }
        return nil
    }

    // MARK: Brand

    private static func fetchBrand(domain: String, key: String) async -> PlaceInfo.Brand? {
        var comps = URLComponents(string: brandEndpoint)
        comps?.queryItems = [URLQueryItem(name: "domain", value: domain)]
        guard let url = comps?.url else { return nil }
        var request = URLRequest(url: url, timeoutInterval: brandTimeout)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let b = json["brand"] as? [String: Any]
            else {
                log("brand bad response for \(domain)")
                return nil
            }
            let logos = (b["logos"] as? [[String: Any]]) ?? []
            let logo = (logos.first { ($0["type"] as? String) == "icon" } ?? logos.first)?["url"] as? String
            let colors = ((b["colors"] as? [[String: Any]]) ?? []).compactMap { $0["hex"] as? String }
            let socials = ((b["socials"] as? [[String: Any]]) ?? []).compactMap { s -> PlaceInfo.Social? in
                guard let type = s["type"] as? String, let url = s["url"] as? String, !url.isEmpty else { return nil }
                return PlaceInfo.Social(type: type, url: url.hasPrefix("http") ? url : "https://\(url)")
            }
            return PlaceInfo.Brand(name: b["title"] as? String, domain: (b["domain"] as? String) ?? domain,
                                   description: b["description"] as? String, slogan: b["slogan"] as? String,
                                   logoURL: logo, colors: Array(colors.prefix(4)), socials: Array(socials.prefix(5)))
        } catch {
            log("brand error: \(error.localizedDescription)")
            return nil
        }
    }

    private static func log(_ message: String) {
        #if DEBUG
        print("[ContextDev] \(message)")
        #endif
    }
}
