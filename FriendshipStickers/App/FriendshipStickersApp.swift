import SwiftUI
import SwiftData

@main
struct FriendshipStickersApp: App {
    let container: ModelContainer = {
        let c = try! ModelContainer(for: Sticker.self, Pack.self, Friend.self)
        SeedData.seedIfNeeded(c.mainContext)
        SponsorSeed.seedIfNeeded(c.mainContext)
        People.shared.reload(from: c.mainContext)
        return c
    }()

    init() {
        SoundFX.preload()
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .demoResetOnShake()
                .preferredColorScheme(.light)
                .fontDesign(.rounded)
                .tint(Theme.pinkDeep)
        }
        .modelContainer(container)
    }
}
