import Foundation
import Observation
import UIKit

/// Photo + story -> `StickerDraft`.
/// cutout (on-device) -> [style (Runware | pink tint)] || [place lore (Context.dev) -> card text (OpenAI | local)].
/// Every network step has a fallback and a timeout; total time is capped at ~25s, so it always produces a sticker.
@MainActor
@Observable
final class StickerPipeline {
    /// Human-readable progress line for the processing screen.
    private(set) var stage: String = "Warming up the glitter"
    private(set) var isRunning = false

    /// Set false to skip Runware styling and keep the plain cutout + local pink tint (faster, most reliable).
    var useRunware = true

    /// Hard cap for the whole pipeline (demo safety).
    static let totalBudget: TimeInterval = 25

    func make(photo: UIImage, kind: StickerKind, story: String, placeName: String = "",
              style: StickerStyle = .pinkGloss) async -> StickerDraft {
        isRunning = true
        defer { isRunning = false }
        let deadline = Date().addingTimeInterval(Self.totalBudget)
        let story = story.trimmingCharacters(in: .whitespacesAndNewlines)
        let placeName = placeName.trimmingCharacters(in: .whitespacesAndNewlines)

        stage = "Lifting the subject"
        let cut = await CutoutService.cutout(photo)
        let localSticker = await Task.detached(priority: .userInitiated) {
            CutoutService.addBorder(to: PinkTintStyler.style(cut.subject))
        }.value

        stage = kind == .place ? "Digging up lore + going pink" : "Making it pink and glossy"

        // Leave ~2s at the end for re-cutout/encoding.
        let remoteBudget = max(0, deadline.timeIntervalSinceNow - 2)
        let runware = useRunware && style.usesAI && Secrets.runware != nil && cut.foundSubject

        async let styledTask: UIImage? = runware
            ? Self.remoteStyle(subject: cut.subject, style: style, budget: min(remoteBudget, RunwareService.timeout))
            : nil
        async let textTask: StickerText = Self.cardText(kind: kind, story: story, placeName: placeName,
                                                       budget: remoteBudget)

        let text = await textTask
        stage = "Writing the card"
        let styled = await styledTask

        stage = "Sticking it down"
        let finalImage = styled ?? localSticker
        let imageData = await Task.detached { finalImage.pngData() }.value

        let storyField: String
        switch kind {
        case .friend: storyField = story
        case .place: storyField = story.isEmpty ? placeName : "\(placeName): \(story)"
        }
        return StickerDraft(kind: kind, imageData: imageData, name: text.name, flavor: text.flavor,
                            story: storyField, stats: text.stats, rarity: text.rarity)
    }

    /// Runware restyle, then re-run the cutout to recover transparency + border. Nil -> use local tint.
    nonisolated private static func remoteStyle(subject: UIImage, style: StickerStyle, budget: TimeInterval) async -> UIImage? {
        await withTimeout(seconds: budget) { () async -> UIImage? in
            guard let styled = await RunwareService.stylize(subject, style: style) else { return nil }
            let recut = await CutoutService.cutout(styled)
            return recut.foundSubject ? recut.sticker : nil
        }
    }

    /// Place lore (short budget) feeding OpenAI, with local fallback. Never fails.
    nonisolated private static func cardText(kind: StickerKind, story: String, placeName: String,
                                             budget: TimeInterval) async -> StickerText {
        let start = Date()
        var context: PlaceContext?
        if kind == .place {
            context = await withTimeout(seconds: min(8, budget * 0.4)) {
                await ContextDevService.lookup(place: placeName)
            }
        }
        let remaining = budget - Date().timeIntervalSince(start)
        let lore = context
        var text = await withTimeout(seconds: min(OpenAIService.timeout, remaining)) {
            await OpenAIService.writeCard(kind: kind, story: story, placeName: placeName, placeContext: lore)
        } ?? FallbackTextGenerator.make(kind: kind, story: story, placeName: placeName, placeContext: lore)

        switch kind {
        case .friend:
            // Spec: friend rarity is random, weighted by the story.
            text.rarity = FallbackTextGenerator.friendRarity(story: story)
        case .place:
            // Rarity follows how hidden the spot is.
            if let hidden = text.stats.first(where: { $0.name.lowercased().hasPrefix("hidden") })?.value {
                text.rarity = FallbackTextGenerator.placeRarity(hiddenness: hidden)
            }
        }
        return text
    }
}
