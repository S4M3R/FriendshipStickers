import Foundation

/// Web lore for a place, from Context.dev search.
struct PlaceContext: Sendable {
    /// Short text (titles + snippets) fed into the OpenAI prompt.
    let summary: String
    /// How many web results came back. Few results suggests a hidden spot.
    let resultCount: Int
}

/// Context.dev web search (POST https://api.context.dev/v1/web/search, Bearer key).
/// Returns nil when there is no key or the call fails; the pipeline continues without lore.
enum ContextDevService {
    static let endpoint = URL(string: "https://api.context.dev/v1/web/search")!
    static let timeout: TimeInterval = 8

    static func lookup(place: String) async -> PlaceContext? {
        let name = place.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let key = Secrets.contextDev, !name.isEmpty else { return nil }

        var request = URLRequest(url: endpoint, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["query": "\(name) reviews vibe history", "numResults": 5]
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                log("bad response: \(String(data: data, encoding: .utf8)?.prefix(300) ?? "")")
                return nil
            }
            let results = (json["results"] as? [[String: Any]])
                ?? ((json["data"] as? [String: Any])?["results"] as? [[String: Any]])
                ?? []
            let lines = results.prefix(4).compactMap { r -> String? in
                let title = (r["title"] as? String) ?? ""
                let desc = (r["description"] as? String)
                    ?? ((r["highlights"] as? [String])?.joined(separator: " "))
                    ?? ""
                let line = [title, desc].filter { !$0.isEmpty }.joined(separator: ": ")
                return line.isEmpty ? nil : String(line.prefix(260))
            }
            guard !lines.isEmpty else { return PlaceContext(summary: "", resultCount: 0) }
            return PlaceContext(summary: lines.joined(separator: "\n"), resultCount: results.count)
        } catch {
            log("error: \(error.localizedDescription)")
            return nil
        }
    }

    private static func log(_ message: String) {
        #if DEBUG
        print("[ContextDev] \(message)")
        #endif
    }
}
