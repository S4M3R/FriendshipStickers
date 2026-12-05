import Foundation

/// API keys injected via Secrets.xcconfig -> Info.plist. Empty string means "not configured, use fallback".
enum Secrets {
    static var runware: String? { value("RUNWARE_API_KEY") }
    static var openAI: String? { value("OPENAI_API_KEY") }
    static var contextDev: String? { value("CONTEXT_DEV_API_KEY") }

    private static func value(_ key: String) -> String? {
        guard let v = Bundle.main.object(forInfoDictionaryKey: key) as? String else { return nil }
        let t = v.trimmingCharacters(in: .whitespacesAndNewlines)
        return (t.isEmpty || t.hasPrefix("$(")) ? nil : t
    }
}
