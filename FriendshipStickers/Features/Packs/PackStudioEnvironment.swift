import SwiftUI
import UIKit

/// A tiny procedural "photo studio" used as the SceneKit lighting environment for the
/// 3D packs: soft pink room with a few bright softboxes. The glossy wrapper reflects it,
/// so highlights slide across the foil as the pack tilts.
enum PackStudioEnvironment {
    /// Equirectangular (2:1) image. Built once and shared by every pack.
    static let image: UIImage = {
        let size = CGSize(width: 1024, height: 512)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            // Bright all the way down: a dark floor made packs look grey/shadowed whenever
            // the phone tilted them toward it.
            let colors = [UIColor(Theme.pinkMist).cgColor,
                          UIColor(Theme.pink).cgColor,
                          UIColor(Theme.pinkSoft).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: colors, locations: [0, 0.5, 1]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }

            // Softboxes: big diffuse key, a rim strip, and a small hot spot for sparkle.
            let white = UIColor(Theme.stickerBorder)
            func softbox(_ rect: CGRect, alpha: CGFloat, blur: CGFloat) {
                cg.saveGState()
                cg.setShadow(offset: .zero, blur: blur, color: white.cgColor)
                white.withAlphaComponent(alpha).setFill()
                UIBezierPath(roundedRect: rect, cornerRadius: 24).fill()
                cg.restoreGState()
            }
            softbox(CGRect(x: 440, y: 95, width: 110, height: 60), alpha: 0.6, blur: 60)
            softbox(CGRect(x: 120, y: 120, width: 70, height: 220), alpha: 0.85, blur: 30)
            softbox(CGRect(x: 760, y: 90, width: 120, height: 60), alpha: 0.9, blur: 24)
            softbox(CGRect(x: 0, y: 300, width: 1024, height: 18), alpha: 0.35, blur: 20)
        }
    }()
}
