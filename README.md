<p align="center"><img src="docs/images/icon.png" width="140" alt="Sticky Pals icon"></p>

<h1 align="center">Sticky Pals</h1>
<p align="center"><b>Turn your friends, places and favorite things into pink collectible stickers.</b><br>
Native iOS app built for the <b>Draki Pink Hackathon</b> · primary color <code>#FFBAFF</code></p>

---

Your camera roll is full of people, places and things you love, but none of it feels collectible.
Sticky Pals turns any photo into a die-cut, glossy, holo sticker with its own name, flavor text and
secret rarity. You seal it into a pack, rip packs open to fill your sticker book, and collect and
trade the stickers your friends make.

<p align="center">
  <img src="docs/screenshots/book-collections.jpg" width="180" alt="Sticker Book: collections per sponsor and friend">
  <img src="docs/screenshots/collection-have-missing.jpg" width="180" alt="A collection: what you have, what you're missing, which friends have each">
  <img src="docs/screenshots/packs.jpg" width="180" alt="Packs: featured 3D pack, credits, get a new pack">
  <img src="docs/screenshots/sticker-card.jpg" width="180" alt="Sticker card">
  <img src="docs/screenshots/get-pack-chooser.jpg" width="180" alt="Get a pack from a friend">
</p>

## The loop

1. **Snap anything.** The Make tab opens straight into a live camera. Pick a style (Pink Gloss, Cartoon, 3D Toy, Anime, Pixel, Watercolor or Original) and tap the shutter.
2. **It becomes a sticker.** The photo flies into a floating 3D card while the subject is cut out on-device with a white die-cut border, restyled by AI, and given a fun name, flavor line and stats that fit what's in it: person, place or thing.
3. **Seal it in a pack.** Its rarity (Common, Rare, Holo, Legendary) stays secret. Every new sticker goes into one of your packs.
4. **Rip packs open.** Real 3D foil packs that you tear by hand, with foil crinkle sounds and haptics. Cards fan out, the rarest flips last, and Legendaries burst into confetti.
5. **Fill your book.** Collections per friend and per sponsor show what you have and what you're missing.
6. **Collect and trade.** Credits (1 every 8h, max 3) get you packs from friends. See which friends collect the same stickers, who has a spare, and trade with them.
7. **Share.** Copy or send stickers to iMessage and WhatsApp, or export your book as a WhatsApp sticker pack.

## Sponsor packs

Every sponsor has its own collection and a sealed pack on top of the Packs tab, with real logos
(fetched through Context.dev's brand API) and lore stickers. OpenAI, Runware and Context.dev, the
three we built on, come first.

<p align="center"><img src="docs/images/sponsor-lore.jpg" width="640" alt="Sponsor lore stickers"></p>

## Friends

The demo is seeded with 7 friends, each with their own vibe and 6 stickers (coffee nerd, dog dad,
plant person, skater, foodie, music head, bookworm). Portraits and stickers are AI-generated, and all
friends are fictional.

<p align="center"><img src="docs/images/friends-stickers.jpg" width="640" alt="Seeded friends and stickers"></p>

## Design gallery

Everything visual in the app was generated for it and matches one glossy, holographic #FFBAFF sticker style.

| | |
|-|-|
| **Camera and style icons**<br><img src="docs/images/camera-icons.jpg" width="340" alt="Camera and style icons"> | **Illustrations**<br><img src="docs/images/illustrations.jpg" width="340" alt="Illustrations"> |
| **Pack credits**<br><img src="docs/images/credit-tokens.jpg" width="340" alt="Credit tokens"> | **New collection stickers**<br><img src="docs/images/new-stickers.jpg" width="340" alt="New stickers"> |

**Picking the image model:** we ran 8 image-editing models on the same photos (likeness, sticker look, no text, latency) and chose GPT Image with Nano Banana 2 Lite as the fallback.

<p align="center"><img src="docs/images/model-comparison.jpg" width="640" alt="Image model comparison"></p>

## How it's built

| Piece | Tech |
|-|-|
| App | SwiftUI (iOS 17+), SwiftData, XcodeGen |
| Camera | AVFoundation live capture, PhotosPicker |
| Cutout | Vision `VNGenerateForegroundInstanceMaskRequest` on-device subject lift, Core Image die-cut border |
| Styling | OpenAI GPT Image edits (transparent output), Runware Nano Banana 2 Lite fallback, local Core Image pink tint offline |
| Card text | OpenAI chat with a small image of the photo → JSON `{name, flavor, stats, rarity, kind}` |
| Places / brands | Place stickers: location at the shutter → nearest venue (MapKit points of interest) → Context.dev web search lore fed into the card text; sponsor brands via Context.dev's brand API |
| 3D packs | SceneKit with a procedural pillow mesh, hand-rip tear, studio lighting |
| Motion | springs, `rotation3DEffect`, CoreMotion holo tilt, Canvas confetti, synthesized sound effects, haptics |
| Sharing | pasteboard / share sheet, WhatsApp sticker-pack import with a pure-Swift WebP encoder |

Every network step has a timeout and an offline fallback, so a sticker always comes out (25s cap).

## Run it

```sh
brew install xcodegen
cp Secrets.example.xcconfig Secrets.xcconfig   # add OPENAI_API_KEY, RUNWARE_API_KEY, CONTEXT_DEV_API_KEY, DEVELOPMENT_TEAM
xcodegen generate                              # the committed .xcodeproj also works as-is
open FriendshipStickers.xcodeproj               # pick your iPhone and Run
```

Without keys the app still works: it falls back to on-device styling and local card text.
API keys only live in the gitignored `Secrets.xcconfig`.

**Demo tip:** shake the phone for "Reset demo data" and "Refill credits".

Docs: [`docs/SPEC.md`](docs/SPEC.md) (spec and demo script) · [`DESIGN.md`](DESIGN.md) (visual system and motion) · [`CLAUDE.md`](CLAUDE.md) (code conventions).
