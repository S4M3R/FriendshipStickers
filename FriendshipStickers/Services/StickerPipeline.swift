import Foundation
import Observation
import UIKit

/// Photo + story -> `StickerDraft`.
/// cutout (on-device) -> [style (OpenAI GPT Image | Runware Nano Banana | pink tint)] || [place lore (Context.dev) -> card text (OpenAI | local)].
/// Every network step has a fallback and a timeout; total time is capped at ~25s, so it always produces a sticker.
@MainActor
@Observable
final class StickerPipeline {
    /// Human-readable progress line for the processing screen.
    private(set) var stage: String = "Warming up the glitter"
    private(set) var isRunning = false

    /// Set false to skip AI styling (OpenAI / Runware) and keep the plain cutout + local pink tint.
    var useRunware = true

    /// Hard cap for the whole pipeline (demo safety).
    static let totalBudget: TimeInterval = 25

    /// `location`: coordinate grabbed at the shutter (nil: no location, no venue lore).
    func make(photo: UIImage, kind: StickerKind, story: String, placeName: String = "",
              style: StickerStyle = .pinkGloss,
              location: Task<GeoPoint?, Never>? = nil) async -> StickerDraft {
        isRunning = true
        defer { isRunning = false }
        let deadline = Date().addingTimeInterval(Self.totalBudget)
        let story = story.trimmingCharacters(in: .whitespacesAndNewlines)
        let placeName = placeName.trimmingCharacters(in: .whitespacesAndNewlines)

        // Speculative, in parallel with everything else: coordinate -> nearest venue -> web lore.
        // Only used if the text step decides the photo is a place.
        let geoTask = Task<GeoPoint?, Never> { await location?.value }
        let venueTask = Task<(Venue, PlaceContext?)?, Never> {
            guard let point = await geoTask.value,
                  let venue = await withTimeout(seconds: 4, { await VenueService.nearest(to: point) })
            else { return nil }
            let lore = await withTimeout(seconds: ContextDevService.totalTimeout) {
                await ContextDevService.lookup(place: venue.query, venueName: venue.name)
            }
            return (venue, lore)
        }

        stage = "Lifting the subject"
        let cut = await CutoutService.cutout(photo)
        let localSticker = await Task.detached(priority: .userInitiated) {
            CutoutService.addBorder(to: PinkTintStyler.style(cut.subject))
        }.value

        stage = kind == .place ? "Digging up lore + going pink" : "Making it pink and glossy"

        // Leave ~2s at the end for re-cutout/encoding.
        let remoteBudget = max(0, deadline.timeIntervalSinceNow - 2)
        let remote = useRunware && style.usesAI && (Secrets.openAI != nil || Secrets.runware != nil)
        // Clear foreground subject (person, pet, many objects): send the lift (cleaner likeness).
        // No subject, a speck, or the whole frame (a scene), or an explicit place (Vision tends to grab a
        // random passer-by): send the whole photo and let the edit model pick out the main subject.
        let editInput = (kind != .place && cut.isClearSubject) ? cut.subject : photo

        async let styledTask: UIImage? = remote
            ? Self.remoteStyle(image: editInput, kind: kind, style: style, budget: remoteBudget)
            : nil
        // Small JPEG of the original shot so the card text can riff on the photo (no story needed).
        let visionJPEG = Secrets.openAI == nil ? nil : await Task.detached(priority: .userInitiated) {
            OpenAIService.visionJPEG(photo)
        }.value
        async let textTask: (StickerText, PlaceContext?) = Self.cardText(kind: kind, story: story, placeName: placeName,
                                                       photoJPEG: visionJPEG, budget: remoteBudget)

        let (firstText, explicitLore) = await textTask
        var text = firstText
        var venueName: String?
        var placeInfo: PlaceInfo?
        // Place photo + a venue nearby: rewrite the card with the venue's name and web lore.
        // A "thing" that is really a scene (interior, storefront...) right at a venue (<= 60m) counts too.
        let looksLikePlace = text.kind == .place || (text.kind != .friend && text.isScene == true)
        if kind == .thing, looksLikePlace, deadline.timeIntervalSinceNow > 7 {
            let found = await withTimeout(seconds: max(0, deadline.timeIntervalSinceNow - 7)) { await venueTask.value }
            if let hit = found ?? nil, text.kind == .place || hit.0.distance <= Self.sceneVenueRadius {
                let (venue, lore) = hit
                venueName = venue.name
                placeInfo = Self.placeInfo(name: venue.name, venue: venue, lore: lore, facts: [])
                stage = "Digging up lore on \(venue.name)"
                let left = deadline.timeIntervalSinceNow - 2
                if left > 3, var placeText = await withTimeout(seconds: min(OpenAIService.timeout, left), {
                    await OpenAIService.writeCard(kind: .place, story: story, placeName: venue.name,
                                                  placeContext: lore, photoJPEG: visionJPEG)
                }) {
                    placeText.kind = .place
                    Self.applyRarity(&placeText, resolved: .place, story: story)
                    placeInfo?.facts = placeText.facts ?? []
                    text = placeText
                }
                // Promoted scene whose rewrite failed: still a thing, no place lore.
                if text.kind != .place { venueName = nil; placeInfo = nil }
            }
        } else if kind == .place, !placeName.isEmpty {
            venueName = placeName
            placeInfo = Self.placeInfo(name: placeName, venue: nil, lore: explicitLore, facts: text.facts ?? [])
        }
        venueTask.cancel()
        stage = "Writing the card"
        let styled = await styledTask

        stage = "Sticking it down"
        let finalImage = styled ?? localSticker
        let imageData = await Task.detached { finalImage.pngData() }.value

        // A `.thing` capture is a hint: the text step may classify it as a person or place.
        let finalKind = kind == .thing ? (text.kind ?? .thing) : kind
        let storyField: String
        switch kind {
        case .friend: storyField = story
        case .thing: storyField = (finalKind == .place && story.isEmpty) ? (venueName ?? "") : story
        case .place: storyField = story.isEmpty ? placeName : "\(placeName): \(story)"
        }
        let point = await geoTask.value
        return StickerDraft(kind: finalKind, imageData: imageData, name: text.name, flavor: text.flavor,
                            story: storyField, stats: text.stats, rarity: text.rarity,
                            latitude: point?.latitude, longitude: point?.longitude,
                            placeName: venueName,
                            placeInfo: finalKind == .place ? placeInfo : nil)
    }

    /// Max distance for promoting a "scene" photo to a place sticker.
    static let sceneVenueRadius: Double = 60

    nonisolated private static func placeInfo(name: String, venue: Venue?, lore: PlaceContext?,
                                              facts: [String]) -> PlaceInfo {
        PlaceInfo(venueName: name, city: venue?.city, address: venue?.address, category: venue?.category,
                  summary: lore?.brand?.description ?? lore?.results.first?.snippet ?? "",
                  facts: facts, results: Array((lore?.results ?? []).prefix(5)), brand: lore?.brand)
    }

    /// Image-only pass (no card text, no model): cutout + white die-cut border + the chosen style,
    /// with the same fallbacks and timeouts as `make`. Used for the profile picture. Never fails:
    /// worst case it returns the local pink-tinted cutout. Output is downscaled to `maxSide` px.
    nonisolated static func stylizeOnly(photo: UIImage, style: StickerStyle,
                                        maxSide: CGFloat = 512) async -> UIImage {
        let cut = await CutoutService.cutout(photo)
        let local = await Task.detached(priority: .userInitiated) {
            CutoutService.addBorder(to: PinkTintStyler.style(cut.subject))
        }.value
        var result = local
        if style.usesAI, Secrets.openAI != nil || Secrets.runware != nil {
            let input = cut.isClearSubject ? cut.subject : photo
            if let styled = await remoteStyle(image: input, kind: .friend, style: style,
                                              budget: totalBudget - 2) {
                result = styled
            }
        }
        let final = result
        return await Task.detached(priority: .userInitiated) { downscaled(final, maxSide: maxSide) }.value
    }

    /// Keeps transparency; no-op when already small enough.
    nonisolated private static func downscaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let w = image.size.width * image.scale, h = image.size.height * image.scale
        let longest = max(w, h)
        guard longest > maxSide, longest > 0 else { return image }
        let k = maxSide / longest
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: w * k, height: h * k), format: format).image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: w * k, height: h * k))
        }
    }

    /// AI restyle: OpenAI GPT Image (transparent, just trimmed) -> else Runware Nano Banana 2 Lite
    /// (white background, re-cut with Vision). Nil -> caller uses the local pink tint.
    nonisolated private static func remoteStyle(image: UIImage, kind: StickerKind, style: StickerStyle,
                                                budget: TimeInterval) async -> UIImage? {
        let start = Date()
        if Secrets.openAI != nil,
           let styled = await withTimeout(seconds: min(budget, OpenAIImageService.timeout), {
               await OpenAIImageService.stylize(image, kind: kind, style: style)
           }),
           let sticker = await finish(styled) {
            return sticker
        }
        let left = budget - Date().timeIntervalSince(start)
        // Nano Banana 2 Lite takes ~7s; not worth starting with less time than this.
        guard Secrets.runware != nil, left >= 8 else { return nil }
        return await withTimeout(seconds: min(left, RunwareService.timeout)) { () async -> UIImage? in
            guard let styled = await RunwareService.stylize(image, kind: kind, style: style) else { return nil }
            return await finish(styled)
        }
    }

    /// Real transparency -> trim; opaque -> Vision re-cutout + border. Nil if no subject comes back.
    nonisolated private static func finish(_ styled: UIImage) async -> UIImage? {
        if let trimmed = await Task.detached(priority: .userInitiated, operation: {
            OpenAIImageService.trimTransparent(styled)
        }).value {
            return trimmed
        }
        let recut = await CutoutService.cutout(styled)
        return recut.foundSubject ? recut.sticker : nil
    }

    /// Place lore (short budget) feeding OpenAI, with local fallback. Never fails.
    nonisolated private static func cardText(kind: StickerKind, story: String, placeName: String,
                                             photoJPEG: Data?, budget: TimeInterval) async -> (StickerText, PlaceContext?) {
        let start = Date()
        var context: PlaceContext?
        if kind == .place {
            context = await withTimeout(seconds: min(ContextDevService.totalTimeout, budget * 0.45)) {
                await ContextDevService.lookup(place: placeName)
            }
        }
        let remaining = budget - Date().timeIntervalSince(start)
        let lore = context
        var text = await withTimeout(seconds: min(OpenAIService.timeout, remaining)) {
            await OpenAIService.writeCard(kind: kind, story: story, placeName: placeName, placeContext: lore,
                                       photoJPEG: photoJPEG)
        } ?? FallbackTextGenerator.make(kind: kind, story: story, placeName: placeName, placeContext: lore)

        let resolved = kind == .thing ? (text.kind ?? .thing) : kind
        applyRarity(&text, resolved: resolved, story: story)
        return (text, context)
    }

    nonisolated private static func applyRarity(_ text: inout StickerText, resolved: StickerKind, story: String) {
        switch resolved {
        case .friend, .thing:
            // Spec: friend/thing rarity is random, weighted by the story (flat weights when there's none).
            text.rarity = FallbackTextGenerator.friendRarity(story: story)
        case .place:
            // Rarity follows how hidden the spot is.
            if let hidden = text.stats.first(where: { $0.name.lowercased().hasPrefix("hidden") })?.value {
                text.rarity = FallbackTextGenerator.placeRarity(hiddenness: hidden)
            }
        }
    }
}
