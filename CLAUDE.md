# FriendshipStickers

Native iOS app (Draki Pink Hackathon). Turn friends and favorite places into pink collectible stickers: snap a photo, add a one-line story, get a sticker with a name, flavor text, stats and rarity. Friends' stickers come back in packs you open.

Full spec, build plan, demo script and cut list: `docs/SPEC.md`. Visual system and motion: `DESIGN.md`.

## Hard rules
- Native iOS, SwiftUI, **iOS 17+**. Must run on a real iPhone for the demo.
- **#FFBAFF is the primary color** (`Theme.pink`). Never hardcode colors in views, use tokens from `Theme`.
- Public repo: **never commit API keys.** Keys live only in `Secrets.xcconfig` (gitignored). `Secrets.example.xcconfig` is the committed template.
- Keep `main` building and runnable at all times. Commit and push small and often.

## Stack
| Concern | Tech |
|-|-|
| UI | SwiftUI (TabView, NavigationStack), `sensoryFeedback` haptics |
| Storage | SwiftData (`Sticker`, `Pack`), seeded friend packs on first launch |
| Cutout | Vision `VNGenerateForegroundInstanceMaskRequest` (on-device), white border by dilating the mask with Core Image |
| Styling | Runware image-to-image (pink glossy sticker prompt). Fallback: Core Image pink tint |
| Text | OpenAI chat completions, JSON mode → `{name, flavor, stats, rarity}` decoded with `Codable` |
| Places | Context.dev search on the place name, summary fed to OpenAI |
| Motion | springs, `rotation3DEffect`, CoreMotion tilt for holo shimmer |

Every network step must have an offline fallback so the pipeline always produces a sticker (no key → skip step).

## Folder structure
```
project.yml                     XcodeGen spec (source of truth for the .xcodeproj)
Secrets.example.xcconfig        template, copy to Secrets.xcconfig
FriendshipStickers/
  App/                          FriendshipStickersApp, RootTabView
  Theme/                        Theme tokens, StickerView, HoloShimmer, shared modifiers
  Models/                       SwiftData models, Rarity, StickerKind, Seed data
  Services/                     Secrets, CutoutService, RunwareService, OpenAIService, ContextDevService, StickerPipeline
  Features/
    Capture/                    camera/PhotosPicker, Friend/Place toggle, story input
    Reveal/                     peel/drop reveal
    Book/                       sticker book grid, filter, detail card
    Packs/                      pack list + tear-open animation
  Resources/                    Assets.xcassets, Info.plist
docs/SPEC.md
```

## Build & run
```sh
brew install xcodegen          # once
cp Secrets.example.xcconfig Secrets.xcconfig   # then fill in keys
xcodegen generate              # regenerate FriendshipStickers.xcodeproj after adding files
open FriendshipStickers.xcodeproj
# CLI build check:
xcodebuild -project FriendshipStickers.xcodeproj -scheme FriendshipStickers \
  -destination 'generic/platform=iOS Simulator' build -quiet
```
On device: set your Team in Signing & Capabilities (or `DEVELOPMENT_TEAM` in `Secrets.xcconfig`), plug in the iPhone, Run.

Keys are read at runtime from Info.plist entries populated by the xcconfig (`RUNWARE_API_KEY`, `OPENAI_API_KEY`, `CONTEXT_DEV_API_KEY`) via `Secrets.swift`.

## Conventions
- Swift 5.9+, SwiftUI only (UIKit only where needed: image picker/camera).
- One type per file, file named after the type. Feature code stays in its `Features/<Name>/` folder.
- `@Observable` for view models, `@Query` / `modelContext` for SwiftData.
- `async/await` for all networking with `URLSession`; no third-party dependencies.
- Images stored as `Data` on the model (`@Attribute(.externalStorage)`).
- Colors, fonts, radii, spacing, animations: always from `Theme` (see DESIGN.md).
- Prefer graceful degradation over error screens: if an API fails, fall back and still make the sticker.
- After adding/removing files run `xcodegen generate`; the `.xcodeproj` is generated, don't hand-edit it.
