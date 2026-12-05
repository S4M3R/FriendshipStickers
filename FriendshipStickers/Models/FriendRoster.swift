import Foundation

/// The fake friends and their sticker collections (catalog originals).
/// Names of the old seed stickers are kept so legacy rows can be linked by name.
enum FriendRoster {
    struct Item {
        let kind: StickerKind
        let emoji: String
        let name: String
        let flavor: String
        let stats: [(String, Int)]
        let rarity: Rarity
    }

    struct Entry {
        let name: String
        let emoji: String
        let items: [Item]
    }

    private static func i(_ kind: StickerKind, _ emoji: String, _ name: String, _ flavor: String,
                          _ stats: [(String, Int)], _ rarity: Rarity) -> Item {
        Item(kind: kind, emoji: emoji, name: name, flavor: flavor, stats: stats, rarity: rarity)
    }

    static let all: [Entry] = [
        Entry(name: "Maria", emoji: "💃🏻", items: [
            i(.friend, "🌶️", "Spicy Maria", "Orders the weirdest latte on the menu, every time.", [("Chaos", 9), ("Loyalty", 10), ("Taste", 3)], .legendary),
            i(.place, "🌮", "Taco Hideout", "No sign, no menu, best al pastor in town.", [("Coziness", 7), ("Hidden-ness", 10), ("Salsa", 9)], .holo),
            i(.friend, "😎", "Lazy Leo", "Has a nap scheduled for after his nap.", [("Chaos", 2), ("Loyalty", 8), ("Naps", 10)], .common),
            i(.thing, "🪴", "Plant Mom Fern", "Has a name, a playlist and a better skincare routine than you.", [("Leafiness", 9), ("Drama", 6), ("Thirst", 8)], .rare),
            i(.place, "💅", "Glitter Nails", "Walk in plain, leave a disco ball.", [("Sparkle", 10), ("Gossip", 9), ("Wait", 4)], .common),
            i(.thing, "🧁", "Cupcake Crisis", "Baked at 2am for a birthday nobody remembered.", [("Sugar", 10), ("Chaos", 7), ("Frosting", 9)], .rare),
        ]),
        Entry(name: "Sam", emoji: "🧢", items: [
            i(.friend, "🎸", "Riff Sam", "Plays Wonderwall at every party. Every. Party.", [("Chaos", 6), ("Loyalty", 7), ("Volume", 10)], .rare),
            i(.place, "🌸", "Petal Park", "The bench under the cherry tree is always free at 7am.", [("Coziness", 8), ("Hidden-ness", 7), ("Bloom", 10)], .holo),
            i(.place, "🍕", "Slice Corner", "Open till 4am. Questionable. Perfect.", [("Coziness", 5), ("Hidden-ness", 3), ("Grease", 9)], .common),
            i(.thing, "🛹", "Grip Tape Gus", "Sam's board. Has more scars than Sam.", [("Speed", 8), ("Scrapes", 10), ("Style", 7)], .common),
            i(.friend, "🏀", "Buzzer Beater", "Misses every shot except the one that matters.", [("Clutch", 10), ("Aim", 3), ("Hype", 9)], .legendary),
        ]),
        Entry(name: "Juno", emoji: "🪐", items: [
            i(.friend, "🪩", "Disco Juno", "First on the dance floor, last to leave.", [("Chaos", 8), ("Loyalty", 9), ("Moves", 10)], .legendary),
            i(.friend, "🐸", "Froggy Fede", "Knows a fun fact about every single amphibian.", [("Chaos", 4), ("Loyalty", 10), ("Trivia", 9)], .rare),
            i(.place, "📚", "Dusty Pages", "Secret reading room behind the poetry shelf.", [("Coziness", 10), ("Hidden-ness", 9), ("Quiet", 8)], .common),
            i(.thing, "🔭", "Stargazer 3000", "Has seen Saturn twice and won't stop talking about it.", [("Zoom", 9), ("Wonder", 10), ("Dust", 5)], .holo),
            i(.place, "🌙", "Rooftop Moon", "Best view in the city if you ignore the AC units.", [("Vibes", 10), ("Hidden-ness", 8), ("Wind", 7)], .common),
        ]),
        Entry(name: "Leo", emoji: "🦁", items: [
            i(.friend, "🦁", "Lion Mode Leo", "Gym at 5am, nap at 5:15.", [("Gains", 9), ("Naps", 10), ("Roar", 7)], .rare),
            i(.thing, "🎮", "Controller Carl", "Stick drift since 2019. Still undefeated.", [("Drift", 8), ("Wins", 9), ("Rage", 6)], .common),
            i(.place, "🍜", "Noodle Nook", "Six seats, one cook, zero regrets.", [("Coziness", 9), ("Slurp", 10), ("Hidden-ness", 8)], .holo),
            i(.thing, "🐶", "Biscuit", "Leo's dog. The real main character.", [("Fluff", 10), ("Loyalty", 10), ("Chaos", 7)], .legendary),
            i(.place, "🏖️", "Secret Cove", "Twenty-minute hike, zero tourists.", [("Sun", 9), ("Hidden-ness", 10), ("Sand", 8)], .common),
        ]),
        Entry(name: "Cami", emoji: "🌻", items: [
            i(.friend, "🌻", "Sunny Cami", "Makes everyone a playlist for their feelings.", [("Warmth", 10), ("Loyalty", 9), ("Playlists", 10)], .holo),
            i(.thing, "📷", "Film Cam Flo", "Twenty-four shots, twenty-three of thumbs.", [("Grain", 9), ("Nostalgia", 10), ("Focus", 2)], .rare),
            i(.place, "🍦", "Swirl Shack", "Pink sprinkles are free if you ask nicely.", [("Sweetness", 10), ("Coziness", 7), ("Queue", 5)], .common),
            i(.thing, "🧶", "Yarn Ball Yuki", "A scarf in progress since last winter.", [("Coziness", 10), ("Progress", 2), ("Knots", 8)], .common),
            i(.friend, "🦄", "Uni Cami", "Wore the unicorn onesie to brunch. On purpose.", [("Chaos", 9), ("Sparkle", 10), ("Shame", 0)], .legendary),
        ]),
        Entry(name: "Nico", emoji: "🛹", items: [
            i(.friend, "🛼", "Roller Nico", "Late to everything, but on wheels.", [("Speed", 10), ("Punctuality", 1), ("Style", 9)], .rare),
            i(.place, "☕️", "Bean Machine", "The barista knows your order and your secrets.", [("Coziness", 9), ("Caffeine", 10), ("Wifi", 6)], .common),
            i(.thing, "🎧", "Big Cans", "Noise cancelling, friend cancelling.", [("Bass", 10), ("Vibes", 9), ("Battery", 4)], .holo),
            i(.place, "🎡", "Pier Wheel", "Stuck at the top once. Best ten minutes ever.", [("Views", 10), ("Fear", 6), ("Churros", 8)], .rare),
            i(.thing, "🍩", "Donut Dave", "Sprinkles only. Do not offer glazed.", [("Sugar", 9), ("Sprinkles", 10), ("Crumbs", 8)], .common),
        ]),
    ]
}
