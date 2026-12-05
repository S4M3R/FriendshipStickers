import SwiftUI

/// A band whose outer edge (top or bottom) is a zigzag crimp, like a foil wrapper seal.
struct CrimpedEdgeShape: Shape {
    enum Edge { case top, bottom }
    var edge: Edge
    var teeth: Int = 18
    var depth: CGFloat = 6

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let step = rect.width / CGFloat(teeth)
        switch edge {
        case .top:
            p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + depth))
            for i in 0..<teeth {
                let x0 = rect.minX + CGFloat(i) * step
                p.addLine(to: CGPoint(x: x0 + step / 2, y: rect.minY))
                p.addLine(to: CGPoint(x: x0 + step, y: rect.minY + depth))
            }
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        case .bottom:
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - depth))
            for i in 0..<teeth {
                let x0 = rect.maxX - CGFloat(i) * step
                p.addLine(to: CGPoint(x: x0 - step / 2, y: rect.maxY))
                p.addLine(to: CGPoint(x: x0 - step, y: rect.maxY - depth))
            }
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        }
        p.closeSubpath()
        return p
    }
}
