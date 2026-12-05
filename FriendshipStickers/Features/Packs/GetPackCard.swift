import SwiftUI

/// "Get a new pack" card: costs 1 credit; when out of credits it shows the live countdown
/// to the next one (ticks once a second only then).
struct GetPackCard: View {
    var title = "Get a new pack"
    var subtitle = "1 credit · pick who it's from"
    var identifier = "packs.getNew"
    var action: () -> Void
    private let credits = PackCredits.shared

    var body: some View {
        Button(action: action) {
            if credits.nextCreditDate == nil {
                content(subtitle: subtitle, enabled: true) // full: no timer to show
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let wait = credits.nextCreditDate(at: context.date)
                        .map { PackCredits.countdown(to: $0, from: context.date) } ?? "a bit"
                    if credits.balance(at: context.date) > 0 {
                        content(subtitle: timedSubtitle(wait), enabled: true)
                    } else {
                        content(subtitle: "Out of credits · next in \(wait)", enabled: false)
                    }
                }
            }
        }
        .buttonStyle(GetPackPressStyle())
        .accessibilityIdentifier(identifier)
    }

    /// Subtitle while a credit is on its way; drops the long default hint to stay on one line.
    private func timedSubtitle(_ wait: String) -> String {
        subtitle == "1 credit · pick who it's from" ? "1 credit · +1 in \(wait)" : "\(subtitle) · +1 in \(wait)"
    }

    private func content(subtitle: String, enabled: Bool) -> some View {
        HStack(spacing: Theme.Space.m) {
            ZStack {
                Circle().fill(Theme.stickerBorder).frame(width: 48, height: 48)
                Image("GetPackIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                    .saturation(enabled ? 1 : 0)
                    .opacity(enabled ? 1 : 0.55)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.Fonts.headline)
                    .foregroundStyle(Theme.pinkInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(subtitle)
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.pinkInk.opacity(0.75))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Image(systemName: enabled ? "plus.circle.fill" : "clock.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Theme.pinkInk)
        }
        .padding(Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .fill(enabled ? Theme.pink : Theme.pinkSoft))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .strokeBorder(Theme.stickerBorder.opacity(0.7), lineWidth: 2))
        .shadow(color: Theme.shadow, radius: 8, y: 5)
    }
}

private struct GetPackPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}
