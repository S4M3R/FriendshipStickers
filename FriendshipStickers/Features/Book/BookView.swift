import SwiftUI
import SwiftData

/// PLACEHOLDER — owned by the Reveal/Book track.
struct BookView: View {
    @Query(filter: #Predicate<Sticker> { $0.inBook }, sort: \Sticker.createdAt, order: .reverse)
    private var stickers: [Sticker]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))]) {
                    ForEach(stickers) { StickerView(sticker: $0, size: 130) }
                }.padding()
            }
            .background(Theme.background)
            .navigationTitle("Sticker Book")
        }
    }
}
