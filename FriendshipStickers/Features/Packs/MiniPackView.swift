import SwiftUI

/// Static, scaled-down pack wrapper for lists (no SceneKit, no sheen animation).
struct MiniPackView: View {
    let pack: Pack
    var width: CGFloat = 88

    private var scale: CGFloat { width / PackWrapperView.width }

    var body: some View {
        PackWrapperView(fromFriend: pack.fromFriend, count: pack.stickers.count, cover: pack.coverImage,
                        animatesSheen: false, label: pack.title)
            .scaleEffect(scale)
            .frame(width: width, height: PackWrapperView.height * scale)
            .shadow(color: Theme.shadow, radius: 6, y: 4)
    }
}
