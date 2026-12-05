import Foundation
import UIKit

/// Short "place flavour" clause appended to the image-edit instruction: the venue's vibe,
/// 1-2 visual motifs taken from its web lore, and its brand colors (as color *names*: edit
/// models tend to print hex codes as text) as accents next to the app's pink.
enum PlaceFlavor {
    static func clause(category: String?, summary: String, brandColors: [String]) -> String? {
        var parts: [String] = []
        if let category, !category.isEmpty {
            parts.append("The sticker was made at \(article(for: category)) \(category.lowercased()); let that vibe show.")
        }
        let lore = cleaned(summary)
        if !lore.isEmpty {
            parts.append("Add 1-2 small visual motifs or props inspired by this description of the place " +
                         "(objects only, never any writing): \"\(lore)\".")
        }
        let colors = Array(NSOrderedSet(array: brandColors.compactMap(colorName)).compactMap { $0 as? String }.prefix(2))
        if !colors.isEmpty {
            parts.append("Use \(colors.joined(separator: " and ")) as accent colors alongside the pastel pink.")
        }
        guard !parts.isEmpty else { return nil }
        return "Place flavour: " + parts.joined(separator: " ") +
            " Keep the main subject dominant. No text, letters, signage or logos from the place."
    }

    static func clause(info: PlaceInfo) -> String? {
        clause(category: info.category, summary: info.summary, brandColors: info.brand?.colors ?? [])
    }

    /// Lore text trimmed to a short single line (no URLs, no quotes that would break the prompt).
    private static func cleaned(_ text: String) -> String {
        let flat = text.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\"", with: "'")
            .components(separatedBy: " ")
            .filter { !$0.lowercased().hasPrefix("http") && !$0.contains(".com") }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard flat.count > 220 else { return flat }
        let cut = flat.prefix(220)
        return String(cut[..<(cut.lastIndex(of: " ") ?? cut.endIndex)])
    }

    private static func article(for word: String) -> String {
        guard let first = word.lowercased().first else { return "a" }
        return "aeiou".contains(first) ? "an" : "a"
    }

    /// "#06a4e3" -> "bright sky blue"-ish name. Nil for unparseable or near-white values.
    static func colorName(_ hex: String) -> String? {
        var s = hex.trimmingCharacters(in: .whitespaces).lowercased()
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        let color = UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                            blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        var h: CGFloat = 0, sat: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getHue(&h, saturation: &sat, brightness: &b, alpha: &a)
        if sat < 0.12 {
            if b > 0.9 { return nil }   // white: already the sticker border
            if b < 0.2 { return "black" }
            return b < 0.55 ? "charcoal grey" : "silver grey"
        }
        let deg = h * 360
        let hue: String
        switch deg {
        case ..<15, 345...: hue = "red"
        case ..<40: hue = b < 0.6 ? "brown" : "orange"
        case ..<65: hue = b < 0.6 ? "olive" : "yellow"
        case ..<160: hue = "green"
        case ..<195: hue = "teal"
        case ..<250: hue = "blue"
        case ..<290: hue = "purple"
        default: hue = "magenta"
        }
        let shade = b < 0.45 ? "deep " : (sat < 0.45 ? "soft " : "bright ")
        return shade + hue
    }
}
