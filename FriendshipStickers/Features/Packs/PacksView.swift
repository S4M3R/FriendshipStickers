import SwiftUI
import SwiftData

/// PLACEHOLDER — owned by the Packs track.
struct PacksView: View {
    @Query(filter: #Predicate<Pack> { !$0.opened }) private var packs: [Pack]
    var body: some View {
        NavigationStack {
            List(packs) { Text($0.title) }
                .navigationTitle("Packs")
        }
    }
}
