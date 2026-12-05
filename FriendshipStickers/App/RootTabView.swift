import SwiftUI

enum AppTab: Hashable { case book, make, packs }

struct RootTabView: View {
    @State private var tab: AppTab = .book

    var body: some View {
        TabView(selection: $tab) {
            BookView()
                .tabItem { Label("Book", systemImage: "book.closed.fill") }
                .tag(AppTab.book)
            CaptureView(onFinished: { tab = .packs })
                .tabItem { Label("Make", systemImage: "camera.fill") }
                .tag(AppTab.make)
            PacksView()
                .tabItem { Label("Packs", systemImage: "gift.fill") }
                .tag(AppTab.packs)
        }
    }
}
