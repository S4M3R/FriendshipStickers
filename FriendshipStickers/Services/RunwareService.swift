import Foundation
import UIKit

/// Runware instruction-based image editing: "turn this photo into a sticker in style X".
/// Nano Banana 2 Lite (Gemini Flash Image, ~7s, keeps faces, no stray text). Runner-up in the Dec 2026
/// eval, used when `OpenAIImageService` fails or has no key.
/// Returns nil when there is no key or it fails; callers fall back to `PinkTintStyler`.
/// Output is opaque (white background), so re-run `CutoutService` on it.
enum RunwareService {
    static let endpoint = URL(string: "https://api.runware.ai/v1")!
    /// Nano Banana 2 Lite: 6.6-8.3s in the eval.
    static let model = "google:nano-banana@2-lite"
    /// Per-request cap; the pipeline also caps the whole step.
    static let timeout: TimeInterval = 12

    /// `image`: the lifted subject (flattened on white here) or, for scenes/places, the full photo.
    static func stylize(_ image: UIImage, kind: StickerKind = .thing,
                        style: StickerStyle = .pinkGloss, placeFlavor: String? = nil) async -> UIImage? {
        guard let key = Secrets.runware, style.usesAI else { return nil }
        guard let png = inputImage(from: image).pngData() else { return nil }
        let dataURI = "data:image/png;base64," + png.base64EncodedString()
        return await request(key: key, task: task(prompt: style.editPrompt(kind: kind, placeFlavor: placeFlavor), image: dataURI))
    }

    private static func task(prompt: String, image: String) -> [String: Any] {
        [
            "taskType": "imageInference",
            "taskUUID": UUID().uuidString.lowercased(),
            "model": model,
            "positivePrompt": prompt,
            "inputs": ["referenceImages": [image]],
            "resolution": "1K",
            "settings": ["thinking": "MINIMAL"],
            "numberResults": 1,
            "outputType": "base64Data",
            "outputFormat": "PNG",
        ]
    }

    private static func request(key: String, task: [String: Any]) async -> UIImage? {
        var request = URLRequest(url: endpoint, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: [task])
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let first = (json["data"] as? [[String: Any]])?.first
            else {
                log("bad response: \(String(data: data, encoding: .utf8)?.prefix(300) ?? "")")
                return nil
            }
            if let b64 = first["imageBase64Data"] as? String, let img = decodeBase64(b64) {
                return img
            }
            if let dataURI = first["imageDataURI"] as? String, let img = decodeBase64(dataURI) {
                return img
            }
            if let urlString = first["imageURL"] as? String, let url = URL(string: urlString) {
                let (imgData, _) = try await URLSession.shared.data(from: url)
                return UIImage(data: imgData)
            }
            return nil
        } catch {
            log("error: \(error.localizedDescription)")
            return nil
        }
    }

    /// Flattened onto white (transparent cutouts confuse edit models), longest side max 1024.
    private static func inputImage(from image: UIImage) -> UIImage {
        let size = image.size
        let scale = min(1, 1024 / max(size.width, size.height, 1))
        let canvas = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.opaque = true
        format.scale = 1
        return UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvas))
            image.draw(in: CGRect(origin: .zero, size: canvas))
        }
    }

    private static func decodeBase64(_ string: String) -> UIImage? {
        let raw = string.range(of: "base64,").map { String(string[$0.upperBound...]) } ?? string
        guard let data = Data(base64Encoded: raw, options: .ignoreUnknownCharacters) else { return nil }
        return UIImage(data: data)
    }

    private static func log(_ message: String) {
        #if DEBUG
        print("[Runware] \(message)")
        #endif
    }
}
