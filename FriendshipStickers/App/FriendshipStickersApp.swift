import SwiftUI
import SwiftData

@main
struct FriendshipStickersApp: App {
    let container: ModelContainer = {
        let c = try! ModelContainer(for: Sticker.self, Pack.self)
        SeedData.seedIfNeeded(c.mainContext)
        return c
    }()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(.light)
                .fontDesign(.rounded)
                .tint(Theme.pinkDeep)
        }
        .modelContainer(container)
    }
}
