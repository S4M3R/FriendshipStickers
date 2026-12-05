import CoreImage
import UIKit
import Vision

/// Output of the on-device subject lift.
struct CutoutResult: @unchecked Sendable {
    /// Subject with white die-cut border, transparent background, max ~1024px.
    let sticker: UIImage
    /// Subject only (no border), transparent background. Used as input for styling.
    let subject: UIImage
    /// False when Vision found nothing and we used the rounded-square fallback.
    let foundSubject: Bool
    /// Subject bounding box area / photo area (0...1). 0 when nothing was found.
    var coverage: CGFloat = 0

    /// A clear foreground subject worth sending alone to the edit model: found, not a speck,
    /// and not the whole frame (which usually means a scene/landscape).
    var isClearSubject: Bool { foundSubject && coverage >= 0.03 && coverage <= 0.9 }
}

/// Vision subject lift -> cropped transparent subject -> white die-cut border.
enum CutoutService {
    static let maxOutputSide: CGFloat = 1024
    /// Border thickness relative to the longest side of the sticker.
    static let borderFraction: CGFloat = 0.035

    private static let context = CIContext(options: [.useSoftwareRenderer: false])

    /// Runs off the main thread. Never fails: falls back to a rounded center crop.
    static func cutout(_ image: UIImage) async -> CutoutResult {
        await Task.detached(priority: .userInitiated) { process(image) }.value
    }

    static func process(_ image: UIImage) -> CutoutResult {
        let input = normalized(image, maxSide: 1536)
        guard let cg = input.cgImage, let subject = liftSubject(cg) else {
            return fallback(input)
        }
        // Leave room for the border inside the max output size.
        let coverage = (subject.extent.width * subject.extent.height)
            / max(1, CGFloat(cg.width) * CGFloat(cg.height))
        let longest = max(subject.extent.width, subject.extent.height)
        let target = maxOutputSide / (1 + 2 * borderFraction) - 8
        let scale = min(1, target / longest)
        let scaled = scale < 1 ? subject.transformed(by: CGAffineTransform(scaleX: scale, y: scale)) : subject
        let origin = scaled.extent.origin
        let subjectCI = scaled.transformed(by: CGAffineTransform(translationX: -origin.x, y: -origin.y))

        guard let subjectImage = render(subjectCI, rect: subjectCI.extent),
              let bordered = addBorder(to: subjectCI) else {
            return fallback(input)
        }
        return CutoutResult(sticker: bordered, subject: subjectImage, foundSubject: true,
                            coverage: min(1, coverage))
    }

    /// Adds the white die-cut border to an already transparent subject image.
    static func addBorder(to image: UIImage) -> UIImage {
        guard let ci = CIImage(image: image) else { return image }
        return addBorder(to: ci) ?? image
    }

    // MARK: - Vision

    private static func liftSubject(_ cg: CGImage) -> CIImage? {
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cg, orientation: .up, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        guard let observation = request.results?.first, !observation.allInstances.isEmpty,
              let buffer = try? observation.generateMaskedImage(
                ofInstances: observation.allInstances, from: handler, croppedToInstancesExtent: true)
        else { return nil }
        var ci = CIImage(cvPixelBuffer: buffer)
        ci = ci.transformed(by: CGAffineTransform(translationX: -ci.extent.minX, y: -ci.extent.minY))
        guard ci.extent.width >= 48, ci.extent.height >= 48 else { return nil }
        return ci
    }

    // MARK: - Border

    private static func addBorder(to subject: CIImage) -> UIImage? {
        let extent = subject.extent
        let radius = max(4, max(extent.width, extent.height) * borderFraction)
        let pad = radius + 6
        let canvas = extent.insetBy(dx: -pad, dy: -pad)
        let clear = CIImage(color: .clear).cropped(to: canvas)
        let padded = subject.composited(over: clear)

        // Silhouette: white RGB, subject alpha.
        let silhouette = padded.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
            "inputBiasVector": CIVector(x: 1, y: 1, z: 1, w: 0),
        ])
        // Dilate, soften the edge a touch, then firm up alpha so the border is solid.
        let border = silhouette
            .applyingFilter("CIMorphologyMaximum", parameters: [kCIInputRadiusKey: radius])
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 1.5])
            .applyingFilter("CIColorMatrix", parameters: [
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 2.5),
            ])
            .cropped(to: canvas)

        let composed = padded.composited(over: border).cropped(to: canvas)
        return render(composed, rect: canvas)
    }

    // MARK: - Fallback

    /// Center-cropped rounded square with a white border, for when no subject is found.
    static func fallback(_ image: UIImage) -> CutoutResult {
        let side: CGFloat = 900
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 1
        let size = CGSize(width: side, height: side)
        let src = image.size
        let fill = max(side / max(src.width, 1), side / max(src.height, 1))
        let drawSize = CGSize(width: src.width * fill, height: src.height * fill)
        let drawOrigin = CGPoint(x: (side - drawSize.width) / 2, y: (side - drawSize.height) / 2)

        let border = side * borderFraction
        let outer = CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4)
        let inner = outer.insetBy(dx: border, dy: border)

        let subject = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            UIBezierPath(roundedRect: inner, cornerRadius: side * 0.16).addClip()
            image.draw(in: CGRect(origin: drawOrigin, size: drawSize))
        }
        let sticker = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            UIColor.white.setFill()
            UIBezierPath(roundedRect: outer, cornerRadius: side * 0.19).fill()
            subject.draw(at: .zero)
        }
        return CutoutResult(sticker: sticker, subject: subject, foundSubject: false)
    }

    // MARK: - Helpers

    /// Redraws upright (fixes EXIF orientation) and downsizes to `maxSide`.
    static func normalized(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let size = image.size
        let scale = min(1, maxSide / max(size.width, size.height, 1))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    private static func render(_ image: CIImage, rect: CGRect) -> UIImage? {
        guard let cg = context.createCGImage(image, from: rect) else { return nil }
        return UIImage(cgImage: cg)
    }
}
