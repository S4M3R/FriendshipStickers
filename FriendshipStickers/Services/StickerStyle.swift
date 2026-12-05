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

    /// Style-specific part of the Runware prompt.
    var promptStyle: String {
        switch self {
        case .pinkGloss: "glossy candy pink #FFBAFF color palette, holographic shimmer highlights, cute collectible sticker art, soft studio lighting"
        case .cartoon: "bold flat cartoon illustration, thick clean outlines, bright pink #FFBAFF accents, playful sticker art"
        case .toy3D: "cute 3D vinyl toy figure render, smooth plastic, soft pink #FFBAFF tones, pixar-like lighting"
        case .anime: "anime cel-shaded illustration, big expressive eyes, pastel pink #FFBAFF palette, sparkles"
        case .pixel: "16-bit pixel art sprite, crisp pixels, limited pastel pink #FFBAFF palette"
        case .watercolor: "soft watercolor painting, delicate pink #FFBAFF washes, hand-painted paper texture"
        case .original: ""
        }
    }

    /// FLUX needs high strength to restyle; flatter styles need a bit more.
    var strength: Double {
        switch self {
        case .pinkGloss, .watercolor: 0.8
        case .cartoon, .anime, .toy3D, .pixel: 0.85
        case .original: 0
        }
    }
}
