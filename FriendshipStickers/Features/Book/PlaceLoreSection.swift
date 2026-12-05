import SwiftUI

/// "Place lore" card under the map in the sticker detail: venue header (brand logo), brand colors,
/// summary, grounded fun facts, top web results and socials, all from Context.dev. Static, no motion.
struct PlaceLoreSection: View {
    let info: PlaceInfo

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            header
            if !brandColors.isEmpty { colorStrip }
            if !info.summary.isEmpty {
                Text(info.summary)
                    .font(Theme.Fonts.body)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(6)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !info.facts.isEmpty { facts }
            if !info.results.isEmpty { webResults }
            if let socials = info.brand?.socials, !socials.isEmpty { socialRow(socials) }
            credit
        }
        .padding(Theme.Space.l)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .fill(Theme.pinkMist)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .stroke(Theme.stickerBorder, lineWidth: 3)
        )
        .shadow(color: Theme.shadow, radius: 6, y: 3)
        .accessibilityIdentifier("detail.placeLore")
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: Theme.Space.m) {
            logo
            VStack(alignment: .leading, spacing: 2) {
                Text("Place lore")
                    .captionStyle()
                    .foregroundStyle(Theme.pinkDeep)
                Text(info.venueName)
                    .font(Theme.Fonts.title)
                    .foregroundStyle(Theme.pinkInk)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                if !info.subtitle.isEmpty {
                    Text(info.subtitle)
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.inkSecondary)
                        .lineLimit(1)
                }
                if let slogan = info.brand?.slogan, !slogan.isEmpty {
                    Text("“\(slogan)”")
                        .font(Theme.Fonts.flavor)
                        .foregroundStyle(Theme.inkSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var logo: some View {
        ZStack {
            Circle().fill(Theme.pinkSoft)
            if let s = info.brand?.logoURL, let url = URL(string: s) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        pinIcon
                    }
                }
            } else {
                pinIcon
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(Circle())
        .overlay(Circle().stroke(Theme.stickerBorder, lineWidth: 3))
        .shadow(color: Theme.shadow, radius: 3, y: 2)
    }

    private var pinIcon: some View {
        Image(systemName: "mappin.circle.fill")
            .font(.system(size: 30, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.pinkDeep)
    }

    // MARK: Brand colors

    private var brandColors: [Color] {
        (info.brand?.colors ?? []).compactMap(Color.init(hexString:))
    }

    private var colorStrip: some View {
        HStack(spacing: 0) {
            ForEach(Array(brandColors.enumerated()), id: \.offset) { _, color in
                color
            }
        }
        .frame(height: 8)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Theme.stickerBorder, lineWidth: 1.5))
        .accessibilityHidden(true)
    }

    // MARK: Facts

    private var facts: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            sectionLabel("Fun facts", symbol: "sparkles")
            ForEach(info.facts, id: \.self) { fact in
                HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
                    Image(systemName: "heart.fill")
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.pinkDeep)
                    Text(fact)
                        .font(Theme.Fonts.body)
                        .foregroundStyle(Theme.pinkInk)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.vertical, Theme.Space.s)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                        .fill(Theme.pinkSoft)
                )
            }
        }
    }

    // MARK: Web results

    private var webResults: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            sectionLabel("From the web", symbol: "globe")
            ForEach(info.results.prefix(3), id: \.url) { result in
                if let url = URL(string: result.url) {
                    Link(destination: url) { resultRow(result) }
                        .buttonStyle(.plain)
                } else {
                    resultRow(result)
                }
            }
        }
    }

    private func resultRow(_ result: PlaceInfo.WebResult) -> some View {
        HStack(alignment: .top, spacing: Theme.Space.m) {
            AsyncImage(url: result.faviconURL) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFit()
                } else {
                    Image(systemName: "globe")
                        .foregroundStyle(Theme.pinkDeep)
                }
            }
            .frame(width: 22, height: 22)
            .padding(5)
            .background(Circle().fill(Theme.stickerBorder))

            VStack(alignment: .leading, spacing: 2) {
                Text(result.title)
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(result.domain)
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkDeep)
                    .lineLimit(1)
                if !result.snippet.isEmpty {
                    Text(result.snippet)
                        .font(Theme.Fonts.caption)
                        .foregroundStyle(Theme.inkSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "arrow.up.right")
                .font(Theme.Fonts.caption)
                .foregroundStyle(Theme.pinkDeep)
        }
        .padding(Theme.Space.s)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                .fill(Theme.stickerBorder.opacity(0.7))
        )
        .contentShape(Rectangle())
    }

    // MARK: Socials

    private func socialRow(_ socials: [PlaceInfo.Social]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Space.s) {
                ForEach(socials, id: \.url) { social in
                    if let url = URL(string: social.url) {
                        Link(destination: url) {
                            Label(Self.socialName(social.type), systemImage: Self.socialSymbol(social.type))
                                .font(Theme.Fonts.caption)
                                .foregroundStyle(Theme.pinkInk)
                                .padding(.horizontal, Theme.Space.m)
                                .padding(.vertical, Theme.Space.s)
                                .background(Capsule().fill(Theme.pink))
                        }
                    }
                }
            }
        }
    }

    static func socialName(_ type: String) -> String {
        switch type.lowercased() {
        case "x", "twitter": "X"
        case "instagram": "Instagram"
        case "facebook": "Facebook"
        case "tiktok": "TikTok"
        case "youtube": "YouTube"
        case "linkedin": "LinkedIn"
        default: type.capitalized
        }
    }

    static func socialSymbol(_ type: String) -> String {
        switch type.lowercased() {
        case "instagram": "camera.fill"
        case "youtube", "tiktok": "play.rectangle.fill"
        case "x", "twitter": "bubble.left.fill"
        default: "link"
        }
    }

    // MARK: Bits

    private func sectionLabel(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(Theme.Fonts.caption)
            .textCase(.uppercase)
            .tracking(1)
            .foregroundStyle(Theme.pinkInk)
    }

    private var credit: some View {
        HStack(spacing: Theme.Space.xs) {
            Image(systemName: "sparkle.magnifyingglass")
            Text("Lore by Context.dev")
        }
        .font(Theme.Fonts.caption)
        .foregroundStyle(Theme.inkSecondary)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

extension Color {
    /// "#06a4e3" / "06A4E3" -> Color (brand colors from Context.dev data). Nil if malformed.
    init?(hexString: String) {
        let s = hexString.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "#", with: "")
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(hex: v)
    }
}

#if DEBUG
extension PlaceInfo {
    static let sample = PlaceInfo(
        venueName: "Blue Bottle Coffee", city: "San Francisco", address: "66 Mint St", category: "Cafe",
        summary: "Specialty coffee company with carefully sourced, roasted single-origins, blends and pour-overs, served at its cafes.",
        facts: ["Calls itself “Coffee, at its best.”", "Famous for slow pour-overs", "Started in Oakland, CA",
                "Reviewers love the calm café vibe"],
        results: [
            .init(title: "Blue Bottle Coffee - San Francisco", url: "https://www.tripadvisor.com",
                  snippet: "The pour-over was smooth and flavorful, and the café's calm vibe made my coffee break feel special.",
                  domain: "tripadvisor.com"),
            .init(title: "Our Story", url: "https://bluebottlecoffee.com/us/eng/our-story",
                  snippet: "Our story is a reflection of our roots, our obsession with exceptional coffee...",
                  domain: "bluebottlecoffee.com"),
            .init(title: "What's the deal with Blue Bottle?", url: "https://www.reddit.com/r/AskSF",
                  snippet: "", domain: "reddit.com"),
        ],
        brand: .init(name: "Blue Bottle Coffee", domain: "bluebottlecoffee.com", description: nil,
                     slogan: "Coffee, at its best.",
                     logoURL: "https://media.brand.dev/8aa1b6ae-1d20-423a-abf0-d022f49a2ae9.png",
                     colors: ["#0d6efd", "#06a4e3", "#5dc5ec"],
                     socials: [.init(type: "instagram", url: "https://instagram.com/bluebottle"),
                               .init(type: "x", url: "https://x.com/bluebottleroast"),
                               .init(type: "youtube", url: "https://youtube.com")]))
}

#Preview("Place lore") {
    ScrollView {
        PlaceLoreSection(info: .sample).padding(Theme.Space.l)
    }
    .background(Theme.background)
}
#endif
