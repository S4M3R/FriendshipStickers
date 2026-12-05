import SwiftUI

/// Two-faced container rotating around Y. Animate `angle` 0 → 180 (e.g. with `Theme.Motion.flip`);
/// the faces swap exactly at 90° because the view is Animatable.
struct FlipView<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let front: Front
    let back: Back

    init(angle: Double, @ViewBuilder front: () -> Front, @ViewBuilder back: () -> Back) {
        self.angle = angle
        self.front = front()
        self.back = back()
    }

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let showingBack = angle.truncatingRemainder(dividingBy: 360) > 90
            && angle.truncatingRemainder(dividingBy: 360) < 270
        ZStack {
            front
                .opacity(showingBack ? 0 : 1)
                .accessibilityHidden(showingBack)
            back
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(showingBack ? 1 : 0)
                .accessibilityHidden(!showingBack)
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}
