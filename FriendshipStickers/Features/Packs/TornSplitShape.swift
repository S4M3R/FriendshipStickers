import SwiftUI

/// Mask for one half of a pack split along a jagged tear at `splitY`.
/// `isTop == true` keeps everything above the tear, otherwise everything below.
/// Extends well past the frame so shadows aren't clipped.
struct TornSplitShape: Shape {
    var splitY: CGFloat
    var isTop: Bool
    var teeth: Int = 22
    var depth: CGFloat = 4

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let step = rect.width / CGFloat(teeth)
        let pad: CGFloat = 400
        let farY = isTop ? rect.minY - pad : rect.maxY + pad
        p.move(to: CGPoint(x: rect.minX - pad, y: farY))
        p.addLine(to: CGPoint(x: rect.maxX + pad, y: farY))
        p.addLine(to: CGPoint(x: rect.maxX + pad, y: splitY))
        p.addLine(to: CGPoint(x: rect.maxX, y: splitY))
        for i in 0..<teeth {
            let x0 = rect.maxX - CGFloat(i) * step
            p.addLine(to: CGPoint(x: x0 - step / 2, y: splitY + (i.isMultiple(of: 2) ? depth : -depth)))
            p.addLine(to: CGPoint(x: x0 - step, y: splitY))
        }
        p.addLine(to: CGPoint(x: rect.minX - pad, y: splitY))
        p.closeSubpath()
        return p
    }
}
