import CoreImage
import UIKit

/// Offline styling: a gentle #FFBAFF soft-light tint + vibrance + a top-left gloss, keeping transparency.
enum PinkTintStyler {
    private static let context = CIContext()

    static func style(_ subject: UIImage) -> UIImage {
        guard let input = CIImage(image: subject) else { return subject }
        let extent = input.extent

        let vivid = input.applyingFilter("CIVibrance", parameters: ["inputAmount": 0.45])
        let pink = CIImage(color: CIColor(red: 1, green: 0.729, blue: 1)).cropped(to: extent)
        let softLight = pink.applyingFilter("CISoftLightBlendMode", parameters: [kCIInputBackgroundImageKey: vivid])
        let tinted = softLight.applyingFilter("CIDissolveTransition", parameters: [
            kCIInputTargetImageKey: vivid, kCIInputTimeKey: 0.4,
        ])

        // Gloss: white diagonal gradient from top-left, fading out by the middle.
        let gloss = CIFilter(name: "CILinearGradient", parameters: [
            "inputPoint0": CIVector(x: extent.minX, y: extent.maxY),
            "inputPoint1": CIVector(x: extent.midX, y: extent.midY),
            "inputColor0": CIColor(red: 1, green: 1, blue: 1, alpha: 0.35),
            "inputColor1": CIColor(red: 1, green: 1, blue: 1, alpha: 0),
        ])?.outputImage?.cropped(to: extent)
        let glossy = gloss.map { $0.composited(over: tinted) } ?? tinted

        // Re-apply the original alpha so the background stays transparent.
        let clear = CIImage(color: .clear).cropped(to: extent)
        let out = glossy.applyingFilter("CIBlendWithAlphaMask", parameters: [
            kCIInputBackgroundImageKey: clear, kCIInputMaskImageKey: input,
        ])
        guard let cg = context.createCGImage(out, from: extent) else { return subject }
        return UIImage(cgImage: cg)
    }
}
