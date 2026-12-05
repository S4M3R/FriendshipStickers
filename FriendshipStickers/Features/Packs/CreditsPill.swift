import SwiftUI

/// Packs header pill: 3 credit tokens, "2/3", and a live "Next credit in 5h 12m" when not full.
/// Ticks once a second only while a credit is pending (cheap: a few small views).
struct CreditsPill: View {
    /// Header variant: tokens + "2/3" only (the countdown lives on the get-pack card).
    var compact = false
    private let tokenSize: CGFloat = 24
    private let credits = PackCredits.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if credits.nextCreditDate == nil {
            content(at: .now)
        } else {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                content(at: context.date)
            }
        }
    }

    /// 0...1 progress toward the next credit.
    private func progress(to next: Date, at date: Date) -> CGFloat {
        let remaining = next.timeIntervalSince(date)
        return CGFloat(min(1, max(0.04, 1 - remaining / PackCredits.interval)))
    }

    private func content(at date: Date) -> some View {
        let balance = credits.balance(at: date)
        let next = credits.nextCreditDate(at: date)
        return HStack(spacing: Theme.Space.s) {
            HStack(spacing: Theme.Space.xs) {
                ForEach(0..<PackCredits.maxCredits, id: \.self) { i in
                    Image(i < balance ? "CreditToken" : "CreditTokenEmpty")
                        .resizable()
                        .scaledToFit()
                        .frame(width: tokenSize, height: tokenSize)
                        .scaleEffect(i < balance ? 1 : 0.82)
                        .overlay {
                            // The next credit fills up as a ring while it's on its way.
                            if i == balance, let next {
                                Circle()
                                    .trim(from: 0, to: progress(to: next, at: date))
                                    .stroke(Theme.pinkDeep, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                    .frame(width: tokenSize + 4, height: tokenSize + 4)
                            }
                        }
                        .animation(reduceMotion ? .easeOut(duration: 0.2) : Theme.Motion.drop, value: balance)
                }
            }
            Text("\(balance)/\(PackCredits.maxCredits)")
                .font(Theme.Fonts.stat)
                .foregroundStyle(Theme.pinkInk)
                .contentTransition(.numericText(value: Double(balance)))
                .animation(Theme.Motion.press, value: balance)
            if let next, !compact {
                Text("Next credit in \(PackCredits.countdown(to: next, from: date))")
                    .font(Theme.Fonts.caption)
                    .foregroundStyle(Theme.inkSecondary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, Theme.Space.s)
        .padding(.horizontal, Theme.Space.m)
        .background(Capsule().fill(Theme.pinkMist))
        .overlay(Capsule().strokeBorder(Theme.pink, lineWidth: 1.5))
        .sensoryFeedback(.impact(flexibility: .soft), trigger: balance)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(balance) of \(PackCredits.maxCredits) pack credits"
                            + (next.map { ", next in \(PackCredits.countdown(to: $0, from: date))" } ?? ""))
    }
}
