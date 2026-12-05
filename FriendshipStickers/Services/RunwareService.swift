import Foundation
import UIKit

/// Runware image-to-image: restyles the subject as a pink glossy sticker.
/// Returns nil when there is no key or anything fails; callers fall back to `PinkTintStyler`.
/// Output is opaque (white background), so re-run `CutoutService` on it.
enum RunwareService {
    static let endpoint = URL(string: "https://api.runware.ai/v1")!
    /// FLUX.1 [dev]. Guidance-distilled: strength below ~0.8 changes little, so keep it high-ish.
    static let model = "runware:101@1"
    static let timeout: TimeInterval = 20

    /// FLUX ignores negative prompts, so "no text" must live in the positive prompt.
    static func prompt(for style: StickerStyle) -> String {
        "die-cut sticker of the same subject, keep the exact likeness, face and pose, \(style.promptStyle), " +
        "clean bold outline, plain white background, centered. " +
        "Absolutely no text, no letters, no words, no names, no captions, no labels, no logos, no watermark."
    }
    static let negativePrompt = "text, letters, words, typography, caption, name, label, logo, watermark, extra people, distorted face, extra limbs, busy background, frame"

    static func stylize(_ subject: UIImage, style: StickerStyle = .pinkGloss) async -> UIImage? {
        guard let key = Secrets.runware else { return nil }
        let (seed, width, height) = seedImage(from: subject)
        guard let png = seed.pngData() else { return nil }

        let task: [String: Any] = [
            "taskType": "imageInference",
            "taskUUID": UUID().uuidString.lowercased(),
            "model": model,
            "positivePrompt": prompt(for: style),
            "negativePrompt": negativePrompt,
            "seedImage": "data:image/png;base64," + png.base64EncodedString(),
            "strength": style.strength,
            "width": width,
            "height": height,
            "steps": 24,
            "numberResults": 1,
            "outputType": "base64Data",
            "outputFormat": "PNG",
        ]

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

    /// Subject flattened onto white, padded to a canvas whose sides are multiples of 64 (max 1024).
    private static func seedImage(from subject: UIImage) -> (UIImage, Int, Int) {
        let size = subject.size
        let longest = max(size.width, size.height, 1)
        let scale = 896 / longest
        let fitted = CGSize(width: size.width * scale, height: size.height * scale)
        func round64(_ v: CGFloat) -> Int { min(1024, max(512, Int(((v + 128) / 64).rounded(.up)) * 64)) }
        let w = round64(fitted.width), h = round64(fitted.height)
        let canvas = CGSize(width: w, height: h)
        let format = UIGraphicsImageRendererFormat()
        format.opaque = true
        format.scale = 1
        let img = UIGraphicsImageRenderer(size: canvas, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvas))
            let origin = CGPoint(x: (canvas.width - fitted.width) / 2, y: (canvas.height - fitted.height) / 2)
            subject.draw(in: CGRect(origin: origin, size: fitted))
        }
        return (img, w, h)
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
