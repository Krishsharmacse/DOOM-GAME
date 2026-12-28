# Rise of the Iron King

An original, offline 2D side-scrolling action-platformer prototype built with Godot 4.8 and GDScript.

The playable slice is **Level 1: The Fall of Valdoria**. It uses an original armored-sorcerer protagonist, the Iron Regent, plus original robot enemies and the Ruin Colossus. It is not a Marvel/Doctor Doom product and has no Marvel names, artwork, logos, dialogue, or recordings.

> **Status (28 Dec 2026):** The original delivered package had never been opened in Godot. It was first repaired, tested, exported and emulator-tested (see commit history and [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md)). A second pass then added per-mode attack animations and VFX for every special and ultimate, flight, punch/kick combo chains with extra combo enders, and a tougher enemy roster. This README and the test report describe the current build; every result quoted was executed on this machine.

## What is in this build

- Level 1 with **five encounter waves** and an evacuation-beacon victory condition:
  1. **Street Patrol** — two Iron Troopers and a Gunner (three-round burst).
  2. **Air Support** — Hover Drone, Reaver (airborne, three-way spread shot) and two Troopers.
  3. **Heavy Resistance** — Bulwark (takes 75 % from the front until staggered), Gunner and two Obsidian Guards (fast elites; 35 % from the front unless winding up or hit from behind).
  4. **Iron Sentinel** — an armoured Sentinel (armoured from the front, vulnerable from behind and while recovering after a charge) with a Reaver and a Drone.
  5. **The Ruin Colossus** — the boss; below 45 % health it enters phase 2 (faster movement, faster attacks, extra projectiles and fire, higher damage, slightly reduced damage taken).
- Three combat modes — Mystic, Armor and Arcane — each with its **own light combo chain, linked heavy ender, dash strike, dive kick, special and ultimate**. Every move has a named callout, a multi-pose procedural body animation and matching particle/ring/trail/sigil effects.
- **Flight:** press Jump/Space again in mid-air (or F, or JUMP twice on touch) to lift off. Hold Space/W/JUMP to ascend, S/Ctrl or hold nothing to hover/descend, Heavy while flying performs a dive kick that ends in a landing blast. Flight costs 6 energy to start and drains 11 energy per second, and ends on landing, energy depletion, taking a hit, or F. The HUD shows a FLYING/DIVE tag and the touch JUMP button relabels to RISE, then DIVE.
- Procedurally drawn hero, enemies, boss, Valdoria skyline, wreckage, fire, smoke and parallax layers, with procedural combat VFX.
- Local synthesized music, sound effects and voice lines with on-screen subtitles.
- Drawn UI (no image assets needed): title menu, rewritten How to Play page (fits within the panel; long lines shrink to fit instead of clipping), Settings page, in-game HUD with move callouts and combo/score, pause, victory and defeat screens, toasts and subtitles.
- Settings persisted to `user://settings.cfg`: master / music / SFX / voice volume sliders and a screen-shake toggle. Changes apply immediately.
- Lightweight progress persisted to `user://progress.cfg`: best score and victory count, shown on the title screen. This is not a level-save, save-slot or upgrade system.
- Keyboard + mouse controls on desktop; multitouch joystick and eight action buttons on Android, plus a touch pause button.
- Android Back: returns from How to Play / Settings to the title, pauses/resumes during play, exits from the root title page.
- Landscape canvas: 1280×720 logical base with `canvas_items` stretch and `expand` aspect, so 20:9 phones fill the screen without letterboxing. `project.godot` forces landscape (`window/handheld/orientation=0`).
- Godot Compatibility (OpenGL ES 3) renderer.

## Controls

| Action | Keyboard / mouse | Touchscreen |
|---|---|---|
| Move | A/D or Left/Right | Left virtual joystick |
| Run | Shift + move | Push joystick fully to the edge |
| Jump | Space | JUMP |
| Start / stop flight | Press Space again in mid-air, or F to lift off / land | Tap JUMP again in mid-air; while flying, F is unavailable so land with HEAVY, energy-out or landing — tapping RISE only ascends |
| Ascend / descend while flying | Hold Space or W to rise; S or Ctrl to sink; release to hover | Hold JUMP (RISE) to rise; release to hover |
| Dive kick | K (HEAVY) while flying | HEAVY while flying |
| Light combo | J (tap repeatedly within the chain window) | HIT |
| Heavy / combo ender | K | HEAVY |
| Dash | L (L then J = dash strike) | DASH (DASH then HIT = dash strike) |
| Guard | Hold I | Hold GUARD |
| Special | U | SPEC |
| Switch mode | Q or Tab | MODE |
| Ultimate (100 meter) | O | ULT |
| Pause / resume | Esc, P, or tap the pause circle | Pause circle (top-right) / Android Back |
| Menus | Mouse click, or Enter (start; on subpages it goes back) | Tap buttons |
| Restart level (paused) | R | RESTART LEVEL |
| Return to title (paused) | M | MAIN MENU |

Full details, including every combo and special, are in [`docs/CONTROLS.md`](docs/CONTROLS.md).

## Run on desktop

1. Install Godot **4.8 stable** (standard build, not .NET).
2. Import this folder's `project.godot`, or run `run_project.bat` / `run_project.sh` with `godot` on PATH (or `GODOT_EXE` / `GODOT_BIN` set).
3. Press F5. The title screen appears; click START GAME or press Enter.
4. To preview the touch overlay on desktop, pass the user argument `--touch-ui` after `--`, for example:
   `godot --path . -- --touch-ui` (the executable name depends on your Godot install).

## Tests

Run from this folder with Godot 4.8:

```bash
godot --headless --path . --script res://tests/smoke_test.gd   # 150 gameplay checks
godot --headless --path . --script res://tests/ui_test.gd      # 83 UI / input / persistence checks
GODOT_BIN=/path/to/godot python tools/validate_project.py      # 28 static checks + headless import/parse
```

Latest results on the build machine (28 Dec 2026): **smoke 150/150, UI 83/83, static 28/28 (0 errors)**. The headless tests cover flight, dive kick, every mode's light chain, linked heavy, dash strike, special and ultimate (damage, energy/meter cost, animation state and VFX), pose-signature distinctness between moves, the new enemy AI patterns, boss phase 2, all five waves, and touch flight plus touch specials/ultimate. The UI test backs up and restores `user://settings.cfg` and `user://progress.cfg`. Details, rendered-frame QA and emulator checks are in [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md).

## Android debug build

The debug APK is at [`build/RiseOfTheIronKing-debug.apk`](build/RiseOfTheIronKing-debug.apk): debug-signed, 54,936,802 bytes, SHA-256 `3AC00E8190F8C9C70569D27A50F1B25E63FFEEB1188BA1469FF08A7FC8C79316`, version 0.1.0 (versionCode 1), minSdk 24, targetSdk 36, ABIs arm64-v8a + x86_64.

```bash
adb install -r build/RiseOfTheIronKing-debug.apk
```

It was verified on a `Pixel_7` emulator (Android 17 / API 37, x86_64, 1080×2400): install, landscape launch, title / how-to / settings pages, persisted settings (Master 40 %, Music 40 %, Screen Shake off survive a force-stop and relaunch), START GAME, touch joystick walking into wave 1 (STREET PATROL), MODE switch, touch punch/kick combo (COMBO 5 with ROUNDHOUSE KICK on screen), **touch flight** (double-tap JUMP, hold to rise, FLYING tag + RISE button + energy drain, hover after release) and **dive kick** (HEAVY in flight: DIVE tag, DIVE KICK callout, landing blast rings), touch pause / resume and Android Back behavior. It has **not** been run on a physical phone, audio has **not** been listened to (the emulator ran with `-no-audio`), and no release APK has been produced. The software-GL emulator runs the game at only a few simulated frames per second, so timing-dependent sequences on the emulator need generous sleeps. Build and signing instructions are in [`docs/ANDROID_EXPORT.md`](docs/ANDROID_EXPORT.md).

## Project structure

```text
project.godot           Godot 4.8 project settings (landscape, expand aspect, ETC2/ASTC)
export_presets.cfg      Android Debug + Android Release presets
scenes/main.tscn        main scene (wires game, HUD, audio, background, player)
scripts/
  game.gd               five-wave sequencing, combat routing, projectiles, state flow, progress
  player.gd             player controller, combos, flight, pose solver, procedural rig, move VFX
  enemy.gd              enemy AI for 8 enemy kinds, boss phases, telegraphs, procedural drawing
  background.gd         procedural Valdoria environment and layered parallax
  hud.gd                drawn menus/HUD/touch controls/How To Play page and input routing
  audio_manager.gd      music, SFX, voice playback, subtitles, volume/shake settings
assets/audio/           original synthesized music, SFX and voice WAVs
data/                   level and dialogue configuration (level_01.json mirrors the wave table)
tests/                  headless smoke test (150), UI test (83), visual-capture helpers
tools/                  static validator and Android build helper
docs/                   test report, export guide, controls, credits, roadmap, screenshots
build/                  exported debug APK
```

## Feature update (28 Dec 2026)

Requested: proper animation for each special and ultimate, flight, more powerful enemies, punch and kick combos with extra combos, and — if matching material exists online — import a blueprint/template.

What was done, all in the project's own procedural scripts (no external code, sprite sheets, animation packs or assets were added):

- **Per-move animation:** every light-chain link, linked heavy, dash strike, dive kick, special and ultimate has its own action state, a staged full-body pose (wind-up, strike, recovery, and mid-air/levitating variants where appropriate) and layered VFX (rings, sigils, slashes, trails, beams, shockwaves, pillars, flashes). `player.gd` gained a procedural pose solver and per-move FX functions; the headless test asserts that each move cycles through at least four distinct full-body poses and that the three specials and three ultimates have unique mid-cast poses.
- **Flight:** described above, with keyboard and touch bindings, HUD tags, relabelled RISE/DIVE button, energy cost, ceiling, hover, and dive kick.
- **Combos:** Armor is a five-hit punch/kick chain (Iron Jab, Gauntlet Cross, Roundhouse Kick, Axe Kick, Meteor Fist) with a Rising Titan Kick ender after two quick hits; Arcane is a four-hit chain (Rift Jab, Slip Kick, Phase Kick, Arcane Breaker) with a Cyclone Kick ender; Mystic switches between a three-step ranged bolt chain and a three-hit melee chain with a Dragon Kick heavy. Tapping Heavy after an incomplete chain gives each mode a distinct standalone heavy. Dash + light gives a mode-specific dash strike.
- **Specials / ultimates:** each mode has its own named, animated special (Arcane Nova, Seismic Hammerfist, Rift Kick) and ultimate (Celestial Cataclysm, Titan Breaker, Rift Tempest) with distinct VFX, timing, cost and damage.
- **Stronger enemies:** Gunner (burst rifle), Reaver (airborne spread), Sentinel (armoured charger, stagger/recover window), Bulwark front-armour rule, and a phase-2 Ruin Colossus; the five waves mix them and `data/level_01.json` was updated to match.
- **Internet blueprint search:** the web-search tool was unavailable in the session (the search request failed with HTTP 402 Payment Required), so no internet blueprint, template or reference was retrieved or copied. The features above were designed from this project's existing architecture and verified locally.

## Repair summary (first pass, 27 Dec 2026)

The original source archive contained no tests, no export preset and no build. Running it in Godot 4.8 exposed blocking script errors and unfinished UI. Repairs in that pass:

- Fixed a GDScript indentation error in `game.gd` (`_on_player_area_attack`), an untyped variable in enemy spawning, and return typing for `spawn_enemy`.
- Fixed projectile hit radius against hovering drones, allowed area blasts to hit airborne enemies, and reduced light-hit knockback so combos connect.
- Pausing now freezes enemies (and resumes them); victory and defeat freeze enemies too.
- Rebuilt `hud.gd`: drawn main / how-to / settings / pause / victory / defeat screens, mouse and touch buttons, virtual joystick plus eight action buttons, touch pause button, centered text, slider dragging, toasts, subtitles, boss bar.
- Rebuilt `audio_manager.gd`: separate Master / Music / SFX / Voice buses wired to a persisted settings file, mute at zero, debounced save and flush on pause/close.
- Added `user://progress.cfg` persistence for best score and victories.
- Fixed `project.godot`: forced landscape orientation, `expand` aspect for 20:9 screens, ETC2/ASTC import for Android, and disabled mouse/touch event emulation.
- Added Android export presets and produced a signed debug APK.
- Fixed Android Back on title subpages exiting the app; it now returns to the title, while Back in play pauses/resumes. Verified on the emulator.

## Scope notes

This is the **first-level vertical slice**, not the full five-level game specification. Levels 2–5 and their bosses, checkpoints, upgrade forge, collectibles/caches, grading/ranking, cinematics, multi-slot saves and control remapping are not implemented. Art is procedural placeholder art, and voice lines are generic synthesized speech (see [`docs/ASSET_CREDITS.md`](docs/ASSET_CREDITS.md)).
