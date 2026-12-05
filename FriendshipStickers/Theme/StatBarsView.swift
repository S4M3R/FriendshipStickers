import SwiftUI

/// Stats as pink bars 0–10. Bars grow (staggered) when `filled` flips to true.
struct StatBarsView: View {
    let stats: [StickerStat]
    var filled: Bool = true

    var body: some View {
        VStack(spacing: Theme.Space.m) {
            ForEach(Array(stats.enumerated()), id: \.offset) { i, stat in
                let value = min(10, max(0, stat.value))
                HStack(spacing: Theme.Space.m) {
                    Text(stat.name)
                        .captionStyle()
                        .foregroundStyle(Theme.pinkInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: 96, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.pinkSoft)
                            Capsule()
                                .fill(Theme.statBar)
                                .frame(width: filled ? max(10, geo.size.width * CGFloat(value) / 10) : 0)
                        }
                    }
                    .frame(height: 10)
                    Text("\(value)")
                        .font(Theme.Fonts.stat)
                        .foregroundStyle(Theme.pinkInk)
                        .frame(width: 22, alignment: .trailing)
                }
                .animation(Theme.Motion.fan.delay(Double(i) * 0.08), value: filled)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(stat.name): \(value) out of 10")
            }
        }
    }
}
