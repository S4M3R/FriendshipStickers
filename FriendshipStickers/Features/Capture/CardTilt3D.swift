import SwiftUI

/// Yaw then pitch, both in perspective.
struct CardTilt3D: ViewModifier {
    var yaw: Double
    var pitch: Double
    var perspective: CGFloat

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(yaw), axis: (x: 0, y: 1, z: 0), perspective: perspective)
            .rotation3DEffect(.degrees(pitch), axis: (x: 1, y: 0, z: 0), perspective: perspective)
    }
}
