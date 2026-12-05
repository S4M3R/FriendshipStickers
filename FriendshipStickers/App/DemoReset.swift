import SwiftData
import SwiftUI
import UIKit

/// Hidden demo-rehearsal tool: shake the phone → confirm "Reset demo data" →
/// `SeedData.resetDemo` wipes everything (keeps your profile) and reseeds the friends' world.
struct DemoReset: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @State private var asking = false

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in asking = true }
            .confirmationDialog("Reset demo data?", isPresented: $asking, titleVisibility: .visible) {
                Button("Reset demo data", role: .destructive) {
                    SeedData.resetDemo(context: modelContext)
                    SponsorSeed.seedIfNeeded(modelContext)   // reset deletes the sponsors collection too
                    People.shared.reload(from: modelContext)
                    PackCredits.shared.refill()
                }
                Button("Refill credits") { PackCredits.shared.refill() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Deletes all stickers and packs, reseeds your friends and refills pack credits. Your profile stays.")
            }
    }
}

extension View {
    func demoResetOnShake() -> some View { modifier(DemoReset()) }
}

extension Notification.Name {
    static let deviceDidShake = Notification.Name("deviceDidShake")
}

extension UIWindow {
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake { NotificationCenter.default.post(name: .deviceDidShake, object: nil) }
        super.motionEnded(motion, with: event)
    }
}
