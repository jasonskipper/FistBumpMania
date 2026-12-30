# Fist Bump Mania — Project Plan

Living document: design, architecture, and roadmap. Update the checkboxes and
"Decisions" as we go.

- **Platform:** iOS (iPhone, portrait only), iOS 17+
- **Tech:** Swift, SpriteKit (gameplay) inside SwiftUI (app shell), XcodeGen for the project file
- **Goal:** ship to the App Store
- **Repo:** github.com/jasonskipper/FistBumpMania

---

## 1. Game Design

### Premise
Two fists face off across the screen. Time your punch so they meet in the
middle for a perfect fist bump. Miss and you take damage.

### Core loop (implemented, v1)
1. Round starts: both fists at rest, bot idles for a random 0.7–1.5s.
2. Bot **winds up** (pulls back, shakes, glows red) for a fixed, learnable duration, then launches.
3. Player **taps** to launch their fist. Both fists fly at the same speed.
4. Where they collide is graded by **timing error** (how far from the center line):
   | Grade   | Timing error | Base points |
   |---------|--------------|-------------|
   | PERFECT | < 45 ms      | 100         |
   | GREAT   | < 100 ms     | 50          |
   | GOOD    | < 180 ms     | 25          |
   | WEAK    | otherwise    | 5           |
5. Outcomes:
   - **Bump** → points × combo multiplier (`1 + combo/3`); weak resets combo.
   - **Too early** (tapped before bot launched) → lose 1 heart.
   - **Ouch** (never tapped, bot punches you) → lose 1 heart.
   - 3 PERFECTs in a row → +1 heart (max 5).
6. Start with 3 hearts. Zero hearts → game over. Best score is saved locally.

### Difficulty
Level = `bumps / 4 + 1`.
- Fly speed: `480 + 28·(level-1)` pt/s, capped at 900.
- Wind-up: `0.65 − 0.03·(level-1)` s, floored at 0.28.

### Planned: vertical aiming (Milestone 2)
Fists no longer meet on a single line. The bot fist appears at varying heights
and slowly **bobs** up and down. The player **drags** their thumb to line up
their fist vertically, then **taps** to commit the punch.
- A bump now has two scores: **timing** (distance from center line, as today)
  and **alignment** (vertical offset between fists).
- Alignment grades mirror timing grades (Perfect/Great/Good); a large vertical
  miss means the fists **pass each other** → whiff / take damage.
- Final grade = the worse of the two (or a combined score — tune in playtests).
- Start with a forgiving alignment window; tighten with level.
- Why: stays one-handed in portrait, adds aiming skill on top of timing, and
  gives hazards/pickups meaningful positions on screen.
- Open question: drag anywhere vs. dedicated thumb zone at screen bottom.
  Playtest both.

### Planned: hazards, pickups, powerups (Milestone 3)
- **Hazards** (cost health if you bump them): spiky fist, bomb, ice glove (freezes your fist briefly).
- **Pickups:** heart (+1 health), coin/star (bonus points).
- **Powerups** (timed): Giant Fist (bigger hit area), Slow-Mo, Magnet (pulls bump toward center/alignment), Shield (absorbs one hit), Double Points.
- Spawn at varying heights/lanes between rounds or alongside the bot fist.

### Planned: bots and modes (Milestone 4)
- **Bot personalities:** Rookie (predictable), Trickster (feints — fake wind-ups), Speedster (short wind-up, fast), Bruiser (big, slow, heavy), Ninja (variable wind-up).
- **Modes:**
  - *Endless Rally* — survive as long as possible (current mode).
  - *Boss Bumps* — a campaign of opponents, each with a health bar.
  - *Duel* — best-of-5 vs. a bot.
  - *Daily Challenge* — fixed seed per day, shared leaderboard.
  - *Online 1v1* — Game Center real-time match (after launch).
- **Meta:** unlockable fist skins (robot, flaming, golden, cartoon), coins to buy them, stats screen.

---

## 2. Architecture

### Layout (current)
```
project.yml                  XcodeGen spec — source of truth for the Xcode project
generate.sh                  Runs xcodegen + patches project format for Xcode 15.x
FistBumpMania/
  FistBumpManiaApp.swift     SwiftUI @main; hosts GameScene in a SpriteView
  GameScene.swift            All gameplay: state machine, update loop, HUD, effects
  Art.swift                  Texture loading: asset-catalog image if present, else placeholder
  Assets.xcassets/           App icon + (future) fist/background art
ART.md                       Asset names and sizes
PLAN.md                      This file
```
The `.xcodeproj` is **generated and git-ignored**. Run `./generate.sh` after
cloning or after adding/removing files.

### Gameplay design
- **Manual simulation, no SpriteKit physics.** Fists are moved in `update(_:)`
  with delta-time; collisions are an overlap test on hit radius. This keeps
  timing deterministic, which matters for a timing game.
- **Phase state machine:** `menu → waiting → windup → flying → resolved → (round loop | gameOver)`.
- **Timing grade** is computed from contact point vs. center line, divided by
  fly speed, so grading windows are in milliseconds regardless of level speed.
- **Art abstraction:** all textures go through `Art`, so real artwork can be
  dropped in by name with no code changes.
- Persistence: `UserDefaults` (best score).

### Planned refactor (do at start of Milestone 3, once GameScene gets big)
Split `GameScene.swift` (~500 lines) into:
- `GameState` — score, combo, health, level (plain struct, unit-testable)
- `Grading` — timing/alignment → grade, points, multiplier (pure functions, unit-tested)
- `BotController` / `BotProfile` — wind-up, speed, feints, personality
- `Fist` node subclass — sprite, hit radius, skin
- `PickupSystem` / `Powerup` — spawning, effects, timers
- `HUD` node — score, hearts, combo, level
- `Effects` — shake, sparks, popups, flash
- `ModeConfig` — endless/boss/duel parameters
- `Haptics`, `Audio`, `Store` (persistence)
Add a unit-test target for `Grading` and difficulty curves.

### Online (after launch)
Use **Game Center** (GameKit): leaderboards, achievements, and real-time
1v1 matches. No custom server. For the match, both devices exchange tap
timestamps (synced to a shared clock estimate) and each computes the same
result; reconcile on disagreement. Needs the Game Center capability and an
App Store Connect entry. Bot fallback if matchmaking times out.

---

## 3. Milestones

### M1 — Core loop ✅ (done)
- [x] Xcode project via XcodeGen, SwiftUI shell + SpriteKit scene
- [x] Fists, wind-up, launch, collision, timing-based grading
- [x] Score, combo multiplier, health/hearts, levels
- [x] Menu and game-over screens, saved best score
- [x] Haptics, screen shake, impact sparks, popups
- [x] Placeholder art with drop-in real-art support (ART.md)
- [x] Git + GitHub

### M2 — Vertical aiming ✅ (built; needs real-device playtest to tune)
- [x] Bot fist spawns at random height, slow vertical bob
- [x] Drag input moves player fist vertically (smoothed, clamped to play area)
- [x] Tap launches; fists fly along their own lines
- [x] Alignment scoring + pass-by whiff when too far apart
- [x] Combined grade/points; feedback text for "too high / too low"
- [x] Intro hint per mode
- [ ] Playtest on a real device and tune timing/alignment windows
- [x] Alignment guide visual (faint line/arrow from bot's height)

### M3 — Hazards, pickups, powerups ✅
- [x] Refactor GameScene into the components listed in Architecture
- [x] Hazards (spiky fist, bomb)
- [ ] Ice glove hazard (not built; not scheduled)
- [x] Heart and coin pickups
- [x] Powerups: Giant Fist, Focus (replaced Slow-Mo), Magnet, Shield, Double Points
- [x] Unit tests for grading and difficulty

### M4 — Bots and modes ✅ (settings: haptics toggle only)
- [x] Bot profiles with distinct behavior (feints, speed, size)
- [x] Mode select screen; Endless, Boss Bumps, Duel
- [x] Daily Challenge (seeded)
- [x] Haptics toggle on menu
- [x] Full settings screen (M5 step 2)

### M5 — Polish: sound, juice, skins, accessibility ✅ (needs a real-device playtest)
One PR, one commit per step, in this order. Every step must pass CI before the next starts.

**Step 0 — CI on GitHub's Mac runners**
- [x] `.github/workflows/ios.yml`: on each push, unit tests on an iPhone simulator plus a Release build
- [x] Autoplay all four modes, fail if the app dies, upload screenshots
- Done when: a run is green and its screenshots show real gameplay.

**Step 1 — Fair Daily Challenge**
- [x] Bug: "try again" continues the old random stream, so a retry is a different run
- [x] Bug: health, early punches and level-ups change which random numbers get used
- [x] Fix: a pure `RoundPlan` built from (day, round number) holds everything random in a round:
      bot height, wait, wind-up, spikes, feints, orb. Daily difficulty follows round number, not bumps
- [x] Hearts are rolled regardless of health (at full health they already pay points instead)
- [x] Build the day key with the Gregorian calendar, whatever calendar the phone uses
- Done when: tests show the same day gives the same rounds, on retries and regardless of play.

**Step 2 — Sound effects and settings**
- [x] `Audio`: short effects synthesized in code (no licensing): four bump grades, wind-up, punch,
      hurt, pickup, powerup, dodge, win, game over
- [x] Respects the silent switch and doesn't stop the player's own music
- [x] Settings screen: sound, haptics, reduced effects (replaces the menu's haptics toggle)
- Done when: tests cover sound generation and saved settings. How it sounds needs human ears.

**Step 3 — Impact**
- [x] Short slow-motion on PERFECT, applied only after the grade is decided, so timing is unaffected
- [x] Better impact particles, combo milestones, animated menu
- Done when: grading tests are unchanged and autoplay still passes.

**Step 4 — Coins and fist skins**
- [x] Coins earned from score at the end of a run; saved locally; no real-money purchases
- [x] Skins: Classic (free), Golden, Robot, Flaming, Ice. Cosmetic only
- [x] Skins are recolors/effects on the current fist until final art exists
- [x] Skin shop screen reached from the menu
- Done when: tests cover earning, buying, not enough coins, and saved selection.

**Step 5 — Accessibility**
- [x] Follow the system Reduce Motion setting, plus the in-game toggle: no shake, flash or slow-motion
- [x] Colorblind-safe grade colors; grades always have text as well as color
- [x] Check layout on a small iPhone (SE size)
- Done when: CI screenshots look right on a small and a large iPhone.

**Step 6 — PR write-up**
- [x] How to run it on a Mac, a checklist per feature, tuning values and where they live,
      and what could not be verified automatically

**Needs a person with a phone:** timing feel, sound quality, haptics, difficulty.

**Not in M5:** final artwork and app icon (art style not chosen), music, launch screen.

### M6 — More game
Goal: new things to master, bigger moments, and reasons to come back. Two PRs.

**PR 1: bosses, hazards, Fever**
- [x] Step 1: `FistSim` holds the punch rules (unit-tested); `GameScene` split into files
- [x] Step 2: a signature move per boss, anger at half health, three new bosses, boss select
      (Tina double feint, Sam second punch, Bruno stomp, Niko fading guide, Mirror Max, Frosty Fay, The Champ mixes all)
- [x] Step 3: hazards: ice glove (sluggish next round), decoy (two fists, one real), wind
- [x] Step 4: Fever: a 10-hit combo gives a few rounds of double points and bigger impacts

Achievements, streaks and music moved to the milestones below.

Rules: one new idea at a time, with a one-line tip the first time; every move gives a visible or
audible warning; the Daily Challenge stays the same for everyone.

### M7 — Feel and first minute
Goal: a new player understands the game and wants another go within a minute.
- [x] Music generated in code: menu, game and boss tracks, with its own setting
- [x] Playable tutorial before the first game (skippable, replayable from Settings)
- [x] Smoother difficulty: no hard cap, and each new opponent starts a little easier
- [ ] Tune difficulty after people have played it

### M8 — Art
Goal: our own look. Apple has rejected apps that use its emoji as artwork, so none is left in the app.
- [x] Style: chunky cartoon, picked from three mockups
- [x] The player's fist and skins with four expressions; eight bosses with three each
- [x] Spiked, icy and frozen fists, orbs, hearts, icons, impact burst
- [x] Ray backgrounds, one color per mode; outlined text; Lilita One font
- [x] App icon and launch screen

### M9 — Reasons to come back
- [ ] About 15 achievements that pay coins, and a stats screen
- [ ] Daily streak bonus and a shareable daily result

### M10 — Game Center
- [ ] Apple Developer Program enrollment ($99/yr); also unlocks TestFlight, so it can come earlier
- [ ] Sign-in, leaderboards (high score, daily), achievements

### M11 — Launch
- [ ] App Store name check, bundle ID, signing, capabilities
- [ ] TestFlight beta with friends; tune from feedback
- [ ] Physical-device testing (performance, haptics, small screens)
- [ ] Privacy policy page and App Privacy answers
- [ ] Screenshots, description, keywords, age rating
- [ ] Submit for review; handle feedback

### After launch
- [ ] Real-time 1v1 matches with bot fallback, network timing sync

---

## 4. Decisions Log
- **2026-11-07** Portrait only. SpriteKit over Unity/Godot: native, small, App Store-friendly, no extra tooling.
- **2026-11-07** Manual simulation instead of SpriteKit physics, for deterministic timing.
- **2026-11-07** XcodeGen: project file generated from `project.yml`, git-ignored, so diffs stay readable.
- **2026-11-07** Vertical gameplay: bot varies/bobs in height, player drags + taps (Option A). Alternatives considered: both fists bobbing (B), discrete lanes (C) — lanes may return for hazards.
- **2026-11-07** Online via Game Center rather than a custom backend.

## 5. Open Questions
- Drag anywhere vs. thumb zone for vertical aiming?
- Monetization: paid, free with ads, or free with cosmetic-only IAP? (Decide before M11; affects design of coins/skins.)
- Sound/music: effects will be generated in code (M5); music too (M7).
- Final art style: cartoon, pixel, or flat/vector?
- App Store name availability for "Fist Bump Mania".

## 6. As-built notes (M2–M4)
- **Controls:** press + drag anywhere moves your fist up/down (relative drag, so your thumb never covers it); **release = punch**. A quick tap punches at the current height.
- **Bot:** wanders vertically while idle, then **locks** its height (a guide line appears) and winds up, so alignment is readable. Fake wind-ups (feints) for Trickster/Ninja.
- **Grade** = worse of timing grade and alignment grade. Too far apart vertically = fists slide past (miss).
- **Spiked fist:** bumping it hurts; **dodge** it by parking your fist away from its line and not releasing.
- **Orbs:** float mid-screen; your flying fist collects them (heart, star, powerup, or bomb). Reaching one costs you alignment on the bot — a risk/reward choice.
- **Powerups (rounds):** Giant Fist, Focus (wider timing), Magnet, Shield (until hit), Double Points.
- **Modes:** Endless Rally, Boss Bumps (5 bosses), Duel (first to 3), Daily Challenge (date-seeded RNG).
- **Code layout:** `Game/` (pure logic + scene), `UI/` (HUD, effects, menu, art). Unit tests in `FistBumpManiaTests/` cover grading, state, powerups, RNG.
- **Debug autopilot:** debug builds accept `-autoplay` and `-mode <endless|boss|duel|daily>` launch args for simulator soak testing (compiled out of release builds).
- **M5:** `RoundPlan` (a round's randomness), `SoundSynth`/`Audio`, `Skins` (skins + wallet), `ScreenScene` (base for menu, settings, shop).
- **M7:** `MusicSynth` (tracks written as text patterns), `Lesson` + `GameScene+Tutorial`, `Difficulty` (speed and wind-up curves).
- **M8:** art is drawn by scripts in `art/` (see ART.md); `Art` maps moods to images.
- Known gaps: GameScene is still large (~700 lines) and could be split further.
