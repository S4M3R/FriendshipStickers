import Foundation

/// Art style picked on the Make screen. `.original` skips AI styling (local pink tint only).
enum StickerStyle: String, CaseIterable, Identifiable {
    case pinkGloss, cartoon, toy3D, anime, pixel, watercolor, original
    var id: String { rawValue }

    var label: String {
        switch self {
        case .pinkGloss: "Pink Gloss"
        case .cartoon: "Cartoon"
        case .toy3D: "3D Toy"
        case .anime: "Anime"
        case .pixel: "Pixel"
        case .watercolor: "Watercolor"
        case .original: "Original"
        }
    }

    var iconAsset: String {
        switch self {
        case .pinkGloss: "StyleIconPinkGloss"
        case .cartoon: "StyleIconCartoon"
        case .toy3D: "StyleIconToy3D"
        case .anime: "StyleIconAnime"
        case .pixel: "StyleIconPixel"
        case .watercolor: "StyleIconWatercolor"
        case .original: "StyleIconOriginal"
        }
    }

    var symbol: String {
        switch self {
        case .pinkGloss: "sparkles"
        case .cartoon: "face.smiling"
        case .toy3D: "cube.fill"
        case .anime: "star.fill"
        case .pixel: "square.grid.3x3.fill"
        case .watercolor: "paintbrush.fill"
        case .original: "camera.fill"
        }
    }

    var usesAI: Bool { self != .original }

    /// Style description dropped into the edit instruction. No hex codes: edit models tend to print them as text.
    var promptStyle: String {
        switch self {
        case .pinkGloss: "glossy candy-pink collectible sticker art, pastel pink palette, holographic shimmer highlights, soft studio lighting"
        case .cartoon: "bold flat cartoon illustration, thick clean outlines, bright pastel pink accents, playful"
        case .toy3D: "cute 3D vinyl toy figure render, smooth glossy plastic, soft pastel pink tones, warm studio lighting"
        case .anime: "anime cel-shaded illustration, expressive eyes, pastel pink palette, little sparkles"
        case .pixel: "16-bit pixel art sprite, crisp visible pixels, limited pastel pink palette"
        case .watercolor: "soft watercolor painting, delicate pastel pink washes, hand-painted paper texture"
        case .original: ""
        }
    }

    /// Instruction for an image-editing model (GPT Image / Nano Banana), which follow plain-language edits.
    /// `transparent`: the model outputs real alpha, so it draws the white die-cut border itself.
    /// Otherwise the background must stay plain white so the on-device Vision cutout can lift the result
    /// again (CutoutService then adds the border).
    /// `placeFlavor`: optional `PlaceFlavor` clause (venue vibe, motifs, brand accent colors).
    func editPrompt(kind: StickerKind, transparent: Bool = false, placeFlavor: String? = nil) -> String {
        var subject = "Turn the main subject of this photo (a person, pet, object, food, plant, place, anything) " +
            "into a die-cut sticker in this style: \(promptStyle). " +
            "Keep it clearly recognisable; if it's a person, keep their exact face, identity, hairstyle and expression. "
        if kind == .place {
            subject += "Draw the place as a single compact object or vignette. "
        }
        let background = transparent
            ? "Thick white die-cut sticker border around the silhouette, centered, on a transparent background. "
            : "Centered, isolated on a plain pure white background. "
        let flavor = placeFlavor.map { $0 + " " } ?? ""
        return subject + flavor + background +
            "No text, no letters, no words, no names, no logos, no watermark."
    }
}
