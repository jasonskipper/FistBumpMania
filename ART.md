# Art guide

All art is original and drawn by code, so there is nothing to license and any piece can be changed.

| File | What it draws |
|---|---|
| `art/cast.js` | The player, skins, bosses, and the spiked, icy and frozen fists, with their expressions |
| `art/items.js` | Orbs, hearts, icons, the impact burst, the app icon and the launch image |
| `art/export.js` | Writes everything into `FistBumpMania/Assets.xcassets` |
| `art/sheet.js` | Makes `art/cast.png`, one picture of the whole cast |

To change something, edit the drawing and run `node art/export.js` (needs [Playwright](https://playwright.dev)).
A fist must keep its knuckles at the same spot: the game lines them up with where a punch lands.

Backgrounds, boxes and outlined text are drawn in Swift: see `UI/Art.swift` and `UI/Effects.swift`.

The font is [Lilita One](https://fonts.google.com/specimen/Lilita+One), under the SIL Open Font License.
Its license ships with the app in `FistBumpMania/Fonts/`.
