# FriendshipStickers Design System

Candy, glossy, collectible. Everything orbits **#FFBAFF**. Stickers should feel like physical objects: thick white die-cut border, soft drop shadow, a gloss highlight, and holo foil on rare ones.

## Color tokens (`Theme`)
| Token | Hex | Use |
|-|-|-|
| `pink` (primary) | **#FFBAFF** | primary brand, tab tint, buttons, pack wrappers |
| `pinkDeep` | #F07CF0 | pressed states, emphasis, text on light pink |
| `pinkInk` | #7A1F7A | primary text on pink, headings |
| `pinkSoft` | #FFE6FF | screen backgrounds, cards |
| `pinkMist` | #FFF5FF | elevated surfaces |
| `ink` | #2B1630 | body text |
| `inkSecondary` | #2B1630 @ 60% | secondary text |
| `stickerBorder` | #FFFFFF | die-cut border |
| `shadow` | #7A1F7A @ 25% | sticker/card shadows (pink-tinted, never gray) |

Rarity colors:
| Rarity | Color | Treatment |
|-|-|-|
| Common | #FFBAFF | flat pink badge, no foil |
| Rare | #9EC5FF | blue badge, subtle gloss sweep |
| Holo | rainbow gradient (#FFBAFF → #B9F3FF → #FFF6A8 → #C8B6FF) | animated holo foil overlay, tilt-reactive |
| Legendary | #FFD36E gold + holo | gold border ring + holo foil + sparkle particles |

Background: vertical gradient `pinkMist → pinkSoft`. Dark mode is not supported for the demo; force light (`.preferredColorScheme(.light)`).

## Typography
SF Rounded everywhere (`.fontDesign(.rounded)`).
| Style | Spec |
|-|-|
| `display` | 34 / heavy, rounded, `pinkInk` (screen titles, sticker name on reveal) |
| `title` | 22 / bold (card names) |
| `headline` | 17 / semibold |
| `body` | 16 / regular |
| `flavor` | 15 / italic medium (flavor text on cards) |
| `stat` | 13 / bold, monospaced digits (stat values) |
| `caption` | 12 / semibold, uppercase, tracking 1 (rarity badge, labels) |

## Spacing & radii
Spacing scale (pt): `xs 4, s 8, m 12, l 16, xl 24, xxl 32`.
Radii: `chip 10, button 18, card 24, pack 28`. Buttons are capsules when standalone.
Screen horizontal padding: `l` (16).

## Sticker look
- Subject cutout (Vision mask), **white die-cut border** ~3% of image width (mask dilated), follows the silhouette.
- Pink drop shadow: `shadow` color, radius 8, y 6.
- **Gloss**: a white linear gradient (top-left 45% opacity → clear at 50%) masked to the sticker shape.
- Slight random resting rotation in the book (-4°…+4°) so it feels hand-placed.
- **Holo rarities**: angular rainbow gradient overlay, blend mode `.colorDodge`/`.overlay`, opacity ~0.5, masked to the sticker; its angle/offset tracks device tilt (CoreMotion) or drag.
- Card (detail view): `pinkMist` card, radius `card`, sticker on top, name (`title`), rarity badge (capsule, `caption`), flavor (`flavor`), stats as pink bars 0–10.

## Motion spec
All springs unless noted. Respect Reduce Motion (swap to fades).

| Moment | Spec | Haptic |
|-|-|-|
| **Make sticker (processing)** | pulsing pink blob + rotating sparkle, `easeInOut 1.2s` repeat | none |
| **Sticker peel** | sticker starts flat at scale 0.9 with a curled corner (rotation3D 60° on a corner-anchored axis), peels to 0° `spring(response 0.5, damping 0.7)` | `.impact(weight: .light)` at start |
| **Drop / land** | rises (y −40, scale 1.15), then drops to rest `spring(response 0.45, damping 0.55)` with a squash (scaleY 0.92 → 1) | `.impact(weight: .heavy)` on land; `.success` if Holo/Legendary |
| **Card flip** | `rotation3DEffect` Y 0→180° `spring(response 0.6, damping 0.8)`, back face shows stats; perspective 0.5 | `.selection` |
| **Pack tear** | drag/tap along a dashed tear line; top strip rotates −15° and flies off (y −300, opacity 0) `spring(0.4, 0.7)`; pack body shakes 3× before tear | `.impact(.medium)` on tear; `.impact(.light)` per shake |
| **Fan out** | 3 cards rise from pack, fan to −12°/0°/+12° with 0.12s stagger, `spring(0.5, 0.75)`; rarest revealed **last** with a 0.4s pause and a flash | `.impact(.soft)` per card, `.success` on rare |
| **Holo tilt shimmer** | foil gradient offset = device roll/pitch × 60pt, smoothed; idle shimmer sweep every 3s when no motion | none |
| **Tab / press** | buttons scale 0.96 on press `spring(0.25, 0.7)` | `.selection` |

Durations: nothing user-blocking longer than 1.2s, except the reveal sequence (≤2.5s total).
