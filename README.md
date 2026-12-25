# 🤜🤛 Fist Bump Mania

A fast, juicy one-thumb timing game for iPhone. An opponent's fist winds up —
line up your fist, time your punch, and meet in the middle for the perfect
fist bump. Miss and you take the hit.

<p align="center">
  <img src="docs/screenshots/menu.png" width="260" alt="Mode select menu">
  &nbsp;&nbsp;
  <img src="docs/screenshots/boss-bump.png" width="260" alt="A PERFECT bump against a boss, wearing the Golden skin">
  &nbsp;&nbsp;
  <img src="docs/screenshots/skins.png" width="260" alt="Skin shop">
</p>

> **Status:** playable prototype (milestones 1–7 of 11). Art is placeholder emoji.
> See [PLAN.md](PLAN.md) for the roadmap.

## How to play

The first game starts with a short playable tutorial. Replay it any time from Settings.

1. Watch the opponent. It wanders up and down, then **locks onto a height**
   (a colored guide line appears) and winds up.
2. **Press and drag** anywhere to move your fist up and down. Line it up with the guide.
3. **Release** to punch — right as the opponent's fist launches. A quick tap punches at your current height.
4. The closer you are to perfect **timing** and perfect **height**, the better the grade:
   **PERFECT → GREAT → GOOD → WEAK**. Combos multiply your score.

Miss, punch too early, or get hit and you lose a heart. Three PERFECTs in a row win one back.

### Hazards, pickups, powerups
- **⚠️ Spiked fists** hurt if you bump them — dodge by parking your fist away from the line and *not* releasing.
- **💨 Wind** pushes your fist up or down while you aim.
- **❄️ Ice gloves** make your next round sluggish if you bump them. A PERFECT shatters the ice, or just dodge.
- **👥 Decoys:** two fists wind up, but the fake fades away before the punch.
- **Orbs** float mid-screen and are collected by your flying fist: ❤️ hearts, ⭐ stars, 💣 bombs, and powerups.
  Grabbing one means aiming off the bot's line — risk and reward.
- **Powerups:** 🍄 Giant Fist · 🎯 Focus (wider timing) · 🧲 Magnet · 🛡️ Shield · 💎 Double Points

### Fever
Ten clean hits (GREAT, PERFECT or a dodge) without a WEAK bump or taking a hit start **Fever**: five rounds of double points.

### Modes
| Mode | Goal |
|------|------|
| ♾️ Endless Rally | Survive as long as you can; opponents get faster and trickier |
| 👑 Boss Bumps | Beat 8 bosses, each with their own trick — PERFECT hits hurt them most. Start from any boss you have reached |
| ⚔️ Duel | First to 3 round wins against a bot |
| 📅 Daily Challenge | A date-seeded run, the same for everyone that day |

### Coins and skins
Every 100 points earns a coin. Spend them on fist skins: Ice, Golden, Robot, Flaming.
Skins are cosmetic only, and coins can't be bought.

### Settings
Sound, music, haptics, and **Reduced Effects** (no shaking, flashing or slow-mo). The iPhone's own
Reduce Motion setting is respected too.

### Opponents
Rookie · Trickster (fake wind-ups) · Speedster · Bruiser (big and slow) · Ninja (unpredictable timing)

## Building and running

**Requirements:** macOS, Xcode 15+, [Homebrew](https://brew.sh), iOS 17+ simulator or device.

```sh
brew install xcodegen        # one-time
./generate.sh                # creates FistBumpMania.xcodeproj from project.yml
open FistBumpMania.xcodeproj # then press ▶ in Xcode
```

The Xcode project is **generated and git-ignored** — `project.yml` is the source of
truth. Re-run `./generate.sh` after adding or removing source files.
(`generate.sh` also downgrades the project format so Xcode 15.x can open it;
that step is harmless on newer Xcode.)

To run on a real iPhone, select your device in Xcode and set your Apple ID under
*Signing & Capabilities* (a free account works for testing).

### Tests
```sh
xcodebuild -project FistBumpMania.xcodeproj -scheme FistBumpMania \
  -destination 'platform=iOS Simulator,name=iPhone 15' test
```
Unit tests cover grading windows, scoring/combo/health rules, powerups, and the seeded RNG.

Every push also runs these tests on GitHub's Mac runners. Put `[full]` in a commit message to also build
for release, autoplay the game on a large and a small iPhone, and save screenshots to the run's page
(see `.github/workflows/ios.yml`).

### Debug autopilot
Debug builds accept launch arguments for simulator soak testing:
`-autoplay` (a bot plays for you) and `-mode endless|boss|duel|daily` (skip the menu).
Also `-screen settings|skins|bosses`, `-boss 1..8`, `-hazard spike|wind|ice|decoy`, `-fever`, `-tutorial` (with `-mode`; add `-lesson 1..4` to start further in), `-skin ice|golden|robot|flaming` (resets coins), and `-gameover` (with `-mode`).
These are compiled out of release builds.

## Project layout
```
project.yml                 XcodeGen spec (source of truth for the Xcode project)
generate.sh                 Regenerates the Xcode project
FistBumpMania/
  FistBumpManiaApp.swift    SwiftUI entry point hosting the SpriteKit scenes
  Game/                     Game logic: GameScene, grading, state, bots, modes, pickups, RNG, storage
  UI/                       HUD, effects/haptics, menu scene, art loading
  Assets.xcassets/          App icon and (future) artwork
FistBumpManiaTests/         Unit tests
PLAN.md                     Design, architecture, milestones, decisions
ART.md                      How to swap in real artwork
```

Built with **Swift**, **SpriteKit** (gameplay) and **SwiftUI** (app shell). Gameplay uses a
manual, delta-time simulation instead of SpriteKit physics so timing stays deterministic.

## Using your own art
The game falls back to emoji and a gradient, but real images are picked up automatically —
drop PNGs into `Assets.xcassets` named `fist_player`, `fist_bot`, and `background`.
Details and free-asset sources are in [ART.md](ART.md).

## Roadmap
- [x] M1 Core loop · M2 Vertical aiming · M3 Hazards & powerups · M4 Bots & modes
- [x] M5 Sound, settings, impact effects, coins and skins, accessibility
- [x] M6 Boss moves, new bosses and hazards, Fever
- [x] M7 Music, tutorial, smoother difficulty
- [ ] M8 Real art · M9 Achievements, streaks, sharing · M10 Game Center · M11 App Store launch

Full details in [PLAN.md](PLAN.md).

## License
Not yet decided. Until a license is added, all rights are reserved.
