import SwiftUI

/// "My packs": the user's own packs as static mini wrappers in a horizontal row.
/// Tapping one pushes `MyPackDetailView` (via the parent's `navigationDestination(for: Pack.self)`).
struct MyPacksSection: View {
    let packs: [Pack]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("My packs")
                .font(Theme.Fonts.caption).textCase(.uppercase).tracking(1)
                .foregroundStyle(Theme.inkSecondary)
                .padding(.horizontal, Theme.Space.l)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: Theme.Space.l) {
                    ForEach(packs) { pack in
                        NavigationLink(value: pack) {
                            VStack(spacing: Theme.Space.s) {
                                MiniPackView(pack: pack, width: 110)
                                Text(pack.title)
                                    .font(Theme.Fonts.headline)
                                    .foregroundStyle(Theme.pinkInk)
                                    .lineLimit(1)
                                    .frame(width: 120)
                            }
                        }
                        .buttonStyle(.plain)
                        .simultaneousGesture(TapGesture().onEnded { PackHaptics.selection() })
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.vertical, Theme.Space.s)
            }
        }
    }
}
