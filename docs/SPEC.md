# Sticker Collector: build spec

## One-liner
Turn your friends and favorite places into pink collectible stickers. Snap a photo, add a one-line story, and it becomes a sticker you can collect, open in packs and trade.

## Constraints (from the hackathon)
- Native mobile app, demo runs on a phone
- **#FFBAFF** is the primary color
- Max 2 people; ~4h15m; submit public GitHub repo by **8:45 PM**

## Core loop
1. **Capture**: take a photo of a friend or a place
2. **Story**: type one line ("Maria always orders the weirdest latte")
3. **Make**: the cutout and pink styling turn it into a sticker with a name, text, stats and rarity
4. **Reveal**: a peel/drop animation with haptics, and it lands in your sticker book
5. **Packs**: friends' stickers come back to you in packs you open (the reason to return)

## Sticker types
| Type | Input | Enrichment | Example stats |
|-|-|-|-|
| Friend | photo + story | OpenAI writes text from the story | Chaos 8, Loyalty 10 |
| Place | photo + place name | Context.dev pulls web info (vibe, reviews, history) | Coziness 9, Hidden-ness 7 |

**Rarity:** Common / Rare / Holo / Legendary. For places, rarity is based on how hidden the spot is. For friends, it's random with a weighting from the story.

## Screens (MVP)
1. **Capture**: camera, shutter, toggle between Friend and Place
2. **Story input**: one text field and a "Make sticker" button
3. **Reveal**: animation of the sticker peeling off, flipping and landing, with a holo shimmer if it's rare
4. **Sticker book**: grid of stickers with a filter (Friends / Places), tap to see the full card
5. **Pack opening**: tap the pack, it tears open, 3 stickers fan out and the rare one is shown last

Stretch: trade/send a sticker to a friend, a share card, and combo stickers (friend × place).

## Tech
- **App:** native iOS, **SwiftUI** (iOS 17+), Xcode, run on your iPhone over cable
- **Camera:** `PhotosPicker` + `UIImagePickerController` (fast) or AVFoundation if time
- **Cutout:** Vision `VNGenerateForegroundInstanceMaskRequest` (on-device subject lift, no API, works offline). Add a white sticker border by dilating the mask.
- **Styling:** Runware image-to-image ("pink #FFBAFF sticker, glossy, holo" prompt) via `URLSession`; fallback is a Core Image pink tint
- **Text:** OpenAI returns JSON `{name, flavor, stats{}, rarity}`, decoded with `Codable`
- **Places:** Context.dev search on the place name (or `CLLocation` + MapKit `MKLocalSearch` for the name), with a summary passed to OpenAI
- **Storage:** **SwiftData** locally, with seeded friend collections to fake friends' packs
- **Animation:** SwiftUI `matchedGeometryEffect`, `rotation3DEffect` for the flip, springs for the drop; CoreMotion tilt for the holo shimmer (`MetalKit` shader if time); `sensoryFeedback` / `UIImpactFeedbackGenerator` haptics on landing
- **Secrets:** API keys in an untracked `Secrets.xcconfig` (the repo must be public)

## Data model
```
Sticker { id, type: friend|place, imageUrl, name, flavor, stats: {k: v}, rarity, createdBy, createdAt }
Pack    { id, stickers: Sticker[], opened: bool }
```

## Build plan (~4h)
| Time | Task |
|-|-|
| 0:00–0:30 | Xcode SwiftUI project, TabView, pink `Color` tokens, camera running on the iPhone (signing set up) |
| 0:30–1:30 | Pipeline: photo → Vision cutout → Runware style → OpenAI JSON → SwiftData `Sticker` |
| 1:30–2:30 | Reveal animation and sticker book |
| 2:30–3:15 | Pack opening and seeded friend packs; Context.dev place enrichment |
| 3:15–3:45 | Polish: haptics, holo shimmer, empty states, icon |
| 3:45–4:00 | Push to GitHub, record backup video, rehearse |
| **8:45 PM** | **Submit** |

## Demo script (60s)
1. "Your camera roll is full of friends and places you love, but none of it feels collectible."
2. Snap a **judge** live, type a one-line story, and the sticker peels out
3. Snap the **venue** to make a place sticker with real lore from the web
4. Open a pack, and the judge comes out as a **Holo Legendary**
5. "You come back every day to open your friends' packs."

**Backup:** pre-generated stickers cached plus a recorded video in case the Wi-Fi or the APIs are slow.

## Cut list (if behind)
Drop in this order: trading, Context.dev places, Runware styling (fall back to Vision cutout + Core Image pink frame), pack opening (use the reveal only).
