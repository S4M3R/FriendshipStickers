import SwiftUI

/// Foil pack wrapper art: #FFBAFF pink wrapper, crimped top/bottom seals, holo sheen,
/// "from {friend}" label and sticker count. Fixed size; scale it from outside.
struct PackWrapperView: View {
    static let width: CGFloat = 220
    static let height: CGFloat = 320
    static let crimpHeight: CGFloat = 18
    /// Y of the dashed tear line (the top strip lives above it).
    static let tearY: CGFloat = 60

    let fromFriend: String
    let count: Int
    /// Printed on the front. Falls back to the sender's avatar so there's always an image.
    var cover: UIImage? = nil
    var showsTearLine: Bool = false
    var animatesSheen: Bool = true
    /// False renders just the foil + seals (the back of the 3D pack).
    var showsContent: Bool = true
    /// Overrides the "from {friend}" line (used by the user's own packs).
    var label: String? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sheen = false

    private var W: CGFloat { Self.width }
    private var H: CGFloat { Self.height }
    private var C: CGFloat { Self.crimpHeight }

    private var bodyShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
    }

    var body: some View {
        ZStack(alignment: .top) {
            // Wrapper body
            bodyShape
                .fill(LinearGradient(colors: [Theme.pink, Theme.pinkDeep.opacity(0.75), Theme.pink],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    // Holo foil
                    bodyShape
                        .fill(LinearGradient(colors: Theme.holoColors,
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .blendMode(.overlay)
                        .opacity(0.6)
                }
                .overlay {
                    // Moving sheen band
                    Rectangle()
                        .fill(LinearGradient(colors: [Theme.stickerBorder.opacity(0),
                                                      Theme.stickerBorder.opacity(0.5),
                                                      Theme.stickerBorder.opacity(0)],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: 70, height: H * 1.6)
                        .rotationEffect(.degrees(20))
                        .offset(x: sheen ? W : -W)
                        .clipShape(bodyShape)
                }
                .overlay {
                    bodyShape.strokeBorder(Theme.stickerBorder.opacity(0.5), lineWidth: 1.5)
                }
                .frame(width: W, height: H - C * 1.2)
                .offset(y: C * 0.6)

            // Crimped seals
            crimp(.top)
            crimp(.bottom).offset(y: H - C)

            if showsContent { content }
            if showsTearLine { tearLine }
        }
        .frame(width: W, height: H, alignment: .top)
        .compositingGroup()
        .onAppear {
            guard animatesSheen, !reduceMotion else { return }
            withAnimation(.linear(duration: 2.6).repeatForever(autoreverses: false)
                .delay(Double(abs(fromFriend.hashValue) % 100) / 100)) { // deterministic so split halves stay in sync
                sheen = true
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sticker pack \(label ?? "from \(fromFriend)"), \(count) stickers")
    }

    private func crimp(_ edge: CrimpedEdgeShape.Edge) -> some View {
        CrimpedEdgeShape(edge: edge)
            .fill(LinearGradient(colors: [Theme.pinkDeep, Theme.pink, Theme.pinkDeep],
                                 startPoint: .leading, endPoint: .trailing))
            .overlay {
                // Vertical ridges pressed into the seal
                HStack(spacing: 4.5) {
                    ForEach(0..<36, id: \.self) { _ in
                        Rectangle().fill(Theme.pinkInk.opacity(0.18)).frame(width: 1.5)
                    }
                }
                .frame(width: W)
                .clipShape(CrimpedEdgeShape(edge: edge))
            }
            .frame(width: W, height: C)
    }

    private var content: some View {
        VStack(spacing: Theme.Space.s) {
            Text("Friendship Stickers")
                .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                .foregroundStyle(Theme.pinkInk.opacity(0.8))
                .padding(.top, Self.tearY + Theme.Space.m)

            Spacer(minLength: 0)

            coverSticker

            Text(label ?? "from \(fromFriend)")
                .font(Theme.Fonts.title)
                .foregroundStyle(Theme.pinkInk)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, Theme.Space.l)

            Text("\(count) sticker\(count == 1 ? "" : "s")")
                .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                .foregroundStyle(Theme.pinkInk)
                .padding(.horizontal, Theme.Space.m).padding(.vertical, Theme.Space.xs)
                .background(Capsule().fill(Theme.pinkMist.opacity(0.85)))

            Spacer(minLength: Theme.Space.l)
        }
        .frame(width: W, height: H - C)
    }

    @ViewBuilder
    private var coverSticker: some View {
        if let image = cover ?? FriendAvatar.image(for: fromFriend) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: 112, height: 112)
                .rotationEffect(.degrees(-4))
                .shadow(color: Theme.shadow, radius: 6, y: 4)
        }
    }

    /// A torn-open notch in the left edge plus a small printed "tear" hint: you rip the
    /// pack from here by hand (no dashed cut line, no scissors).
    private var tearLine: some View {
        ZStack(alignment: .topLeading) {
            Path { p in
                p.move(to: CGPoint(x: 0, y: Self.tearY - 6))
                p.addLine(to: CGPoint(x: 9, y: Self.tearY))
                p.addLine(to: CGPoint(x: 0, y: Self.tearY + 6))
                p.closeSubpath()
            }
            .fill(Theme.ink)
            .blendMode(.destinationOut)

            HStack(spacing: 3) {
                Text("tear")
                    .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                Image(systemName: "chevron.right.2")
                    .font(.system(size: 9, weight: .heavy))
            }
            .foregroundStyle(Theme.pinkInk.opacity(0.5))
            .offset(x: 14, y: Self.tearY - 8)
        }
        .frame(width: W, height: H, alignment: .topLeading)
    }
}

#Preview {
    PackWrapperView(fromFriend: "Maria", count: 3, showsTearLine: true)
        .shadow(color: Theme.shadow, radius: 12, y: 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
}
