import Foundation
import UIKit

/// OpenAI GPT Image edits: "turn this photo into a sticker in style X" with a real transparent background.
/// Picked in the Dec 2026 eval: best likeness + sticker look, no stray text, ~8-10s.
/// The result normally has alpha and a drawn white die-cut border, so the pipeline only trims it
/// (`trimTransparent`); if it ever comes back opaque, the pipeline re-runs the Vision cutout instead.
/// Returns nil without a key or on failure; the pipeline then tries `RunwareService`, then the local tint.
enum OpenAIImageService {
    static let endpoint = URL(string: "https://api.openai.com/v1/images/edits")!
    static let model = "gpt-image-2.6-flare"
    /// "medium" measured as fast as "low" (~8.7s) with cleaner detail.
    static let quality = "medium"
    /// Leaves room in the pipeline budget for the Runware fallback if this fails.
    static let timeout: TimeInterval = 13

    static func stylize(_ image: UIImage, kind: StickerKind, style: StickerStyle,
                        placeFlavor: String? = nil) async -> UIImage? {
        guard let key = Secrets.openAI, style.usesAI,
              let png = flattened(image).pngData() else { return nil }

        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()
        let fields: [(String, String)] = [
            ("model", model),
            ("prompt", style.editPrompt(kind: kind, transparent: true, placeFlavor: placeFlavor)),
            ("size", "1024x1024"),
            ("quality", quality),
            ("background", "transparent"),
            ("output_format", "png"),
            ("n", "1"),
        ]
        for (name, value) in fields {
            body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n")
        }
        body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"image[]\"; filename=\"photo.png\"\r\n")
        body.append("Content-Type: image/png\r\n\r\n")
        body.append(png)
        body.append("\r\n--\(boundary)--\r\n")

        var request = URLRequest(url: endpoint, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let first = (json["data"] as? [[String: Any]])?.first,
                  let b64 = first["b64_json"] as? String,
                  let imgData = Data(base64Encoded: b64, options: .ignoreUnknownCharacters),
                  let img = UIImage(data: imgData)
            else {
                log("bad response: \(String(data: data, encoding: .utf8)?.prefix(300) ?? "")")
                return nil
            }
            return img
        } catch {
            log("error: \(error.localizedDescription)")
            return nil
        }
    }

    /// Flattened onto white (what the eval used), longest side max 1024.
    static func flattened(_ image: UIImage) -> UIImage {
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

    /// Crops away transparent padding so the sticker fills its frame.
    /// Nil when the image has no real transparency (opaque corners) -> caller should re-cutout.
    static func trimTransparent(_ image: UIImage) -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        let w = cg.width, h = cg.height
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let drawn: Bool = pixels.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn else { return nil }
        let corners = [0, w - 1, (h - 1) * w, h * w - 1]
        guard corners.contains(where: { pixels[$0 * 4 + 3] <= 8 }) else { return nil }
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h {
            let row = y * w * 4
            for x in 0..<w where pixels[row + x * 4 + 3] > 8 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
        guard maxX >= minX, maxY >= minY else { return image }
        let pad = 4
        let rect = CGRect(x: max(0, minX - pad), y: max(0, minY - pad),
                          width: min(w, maxX + pad + 1) - max(0, minX - pad),
                          height: min(h, maxY + pad + 1) - max(0, minY - pad))
        guard rect.width < CGFloat(w) || rect.height < CGFloat(h),
              let cropped = cg.cropping(to: rect) else { return image }
        return UIImage(cgImage: cropped)
    }

    private static func log(_ message: String) {
        #if DEBUG
        print("[OpenAIImage] \(message)")
        #endif
    }
}

private extension Data {
    mutating func append(_ string: String) {
        append(Data(string.utf8))
    }
}
