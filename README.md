# Rise of the Iron King

An original, offline 2D side-scrolling action-platformer prototype built with Godot 4.8 and GDScript.

The playable slice is **Level 1: The Fall of Valdoria**. It uses an original armored-sorcerer protagonist, the Iron Regent, plus original robot enemies and the Ruin Colossus. It is not a Marvel/Doctor Doom product and has no Marvel names, artwork, logos, dialogue, or recordings.

> **Status (29 Dec 2026):** The original delivered package had never been opened in Godot. It was first repaired, tested, exported and emulator-tested (see commit history and [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md)). The 28 Dec pass added per-mode attack animations and VFX for every special and ultimate, flight, punch/kick combo chains with extra combo enders, and a tougher enemy roster. The 29 Dec pass added a defensive ward that blocks enemy fire bolts and reflects them back at reduced (60 %) damage, and rebuilt the three special attacks as longer multi-stage animations with new shockwave, starburst, shard and rift effects. This README and the test report describe the current build; every result quoted was executed on this machine.

## What is in this build

- Level 1 with **five encounter waves** and an evacuation-beacon victory condition:
  1. **Street Patrol** — two Iron Troopers and a Gunner (three-round burst).
  2. **Air Support** — Hover Drone, Reaver (airborne, three-way spread shot) and two Troopers.
  3. **Heavy Resistance** — Bulwark (takes 75 % from the front until staggered), Gunner and two Obsidian Guards (fast elites; 35 % from the front unless winding up or hit from behind).
  4. **Iron Sentinel** — an armoured Sentinel (armoured from the front, vulnerable from behind and while recovering after a charge) with a Reaver and a Drone.
  5. **The Ruin Colossus** — the boss; below 45 % health it enters phase 2 (faster movement, faster attacks, extra projectiles and fire, higher damage, slightly reduced damage taken).
- Three combat modes — Mystic, Armor and Arcane — each with its **own light combo chain, linked heavy ender, dash strike, dive kick, special and ultimate**. Every move has a named callout, a multi-pose procedural body animation and matching particle/ring/trail/sigil effects. The three specials play as staged 0.84–0.94 s sequences: **Arcane Nova** gathers orbs, levitates and bursts in spirit columns and pulses; **Seismic Hammerfist** charges overhead, leaps and slams down with a starburst, ground-plane shock arcs and flying rock shards; **Rift Kick** coils, blinks forward and cuts a vertical rift tear with streaks and rings.
- **Reflective guard ward:** hold Guard (`I` / touch `GUARD`) to raise a mode-coloured ward (HUD `WARD` badge, energy bar tinted in the mode colour).
  - **Melee hits** are absorbed as before: Armor takes 20 % (e.g. 20 → 4), Mystic and Arcane take 50 % (20 → 10); each blocked hit costs **5 energy**.
  - **Enemy fire bolts** — Gunner three-round burst, Drone shot, Reaver spread and the Ruin Colossus phase-2 fan — are blocked and **reflected back at 60 % damage** (rounded, minimum 1) while energy remains: 11 → 7, 12 → 7, 13 → 8, 14 → 8, 20 → 12. Each deflect costs 5 energy and charges ultimate (+3 in Armor, +2 otherwise). The returned bolt is a golden hero-team bolt that flies straight back along the incoming aim at ≥ 360 px/s, strikes the first enemy in its path for the reduced damage, adds score, +5 ultimate and an impact burst, then is consumed.
  - The ward reaches 46 px toward incoming bolts while raised (38 px otherwise), flashes gold with expanding shock rings, and shows a `WARD REFLECT -N` toast. At **zero energy** the ward fails: bolts are neither blocked nor reflected and deal full damage.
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
| Guard (blocks melee; reflects fire bolts at 60 %) | Hold I | Hold GUARD |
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
godot --headless --path . --script res://tests/smoke_test.gd   # 190 gameplay checks
godot --headless --path . --script res://tests/ui_test.gd      # 86 UI / input / persistence checks
GODOT_BIN=/path/to/godot python tools/validate_project.py      # 28 static checks + headless import/parse
```

Latest results on the build machine (29 Dec 2026): **smoke 190/190, UI 86/86, static 28/28 (0 errors)**. The headless tests cover flight, dive kick, every mode's light chain, linked heavy, dash strike, special and ultimate (damage, energy/meter cost, animation state and VFX kinds), pose-signature distinctness between moves, **guard ward reflection** (held guard blocks a 20-damage bolt and returns 12, 14 → 8, 11 → 7, energy/ultimate costs, empty-energy and lowered-guard gates, unshielded hits, reflected bolt damaging the shooter and being consumed), the new enemy AI patterns, boss phase 2, all five waves, and touch flight, touch GUARD reflection and touch specials/ultimate. The UI test backs up and restores `user://settings.cfg` and `user://progress.cfg`. Details, rendered-frame QA and emulator checks are in [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md).

## Android debug build

The debug APK is at [`build/RiseOfTheIronKing-debug.apk`](build/RiseOfTheIronKing-debug.apk): debug-signed, 54,949,090 bytes, SHA-256 `42D85D438F09915564F0F5FC9A6A22F67FEFA15F1CCF727BF61638721F026391`, version 0.1.0 (versionCode 1), minSdk 24, targetSdk 36, ABIs arm64-v8a + x86_64.

```bash
adb install -r build/RiseOfTheIronKing-debug.apk
```

It was verified on a `Pixel_7` emulator (Android 17 / API 37, x86_64, 1080×2400): install, landscape launch, title / how-to / settings pages, persisted settings (Master 40 %, Music 40 %, Screen Shake off survive a force-stop and relaunch, checked on the 28 Dec build), START GAME, touch joystick walking into wave 1 (STREET PATROL), MODE switch, touch punch/kick combo (COMBO 5 with ROUNDHOUSE KICK on screen), **touch flight** (double-tap JUMP, hold to rise, FLYING tag + RISE button + energy drain, hover after release), **dive kick** (HEAVY in flight: DIVE tag, DIVE KICK callout, landing blast rings), **touch GUARD reflection** on the 29 Dec build (held GUARD shows the WARD badge and guard ring; a Gunner/Drone fire bolt produced the `WARD REFLECT -7` toast, gold shock rings, two gold bolts flying back, score +7 and no health loss while guarding), **all three touch specials** (ARCANE NOVA levitation burst, SEISMIC HAMMERFIST starburst/ground waves, RIFT KICK rift tear and streaks) and the defeat screen with MAIN MENU return. It has **not** been run on a physical phone, audio has **not** been listened to (the emulator ran with `-no-audio`), and no release APK has been produced. The software-GL emulator runs the game at only a few simulated frames per second, so timing-dependent sequences on the emulator need generous sleeps. Build and signing instructions are in [`docs/ANDROID_EXPORT.md`](docs/ANDROID_EXPORT.md).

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
tests/                  headless smoke test (190), UI test (86), visual-capture helpers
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

## Guard ward and special update (29 Dec 2026)

Requested: a defensive shield that defends against fire and can also reflect attacks with a smaller amount of attack, and a better animation when the special attack is pressed.

What was done (all in the project's own scripts; no external assets or code):

- **Reflective guard ward** — `scripts/player.gd` gained `guard_projectile()` and `_ward_block_fx()` plus a ward flash timer; `scripts/game.gd` handles enemy bolts reaching a raised ward, flips them into hero-team `reflected_bolt` projectiles at 60 % damage (minimum 1), reverses their velocity along the incoming aim (at least 360 px/s), and draws them as gold ringed bolts; hitting an enemy with one adds score, +5 ultimate and an impact burst. See the "What is in this build" section for the exact rules and numbers. Verified in headless tests (smoke and UI) and on the emulator; stills: `docs/screenshots/desktop_25_shield_reflect.png`, `desktop_26_shield_reflect_touch.png`, `emulator_16_guard_ward.png`, `emulator_17_shield_reflect.png`.
- **HUD feedback** — `scripts/hud.gd` shows a `WARD` badge in the health plate and tints the energy bar with the mode colour while guarding, adds the toast `WARD REFLECT -N`, updates the keyboard hint line to `I SHIELD (REFLECTS FIRE)`, and rewrites the How to Play guard lines to explain the 60 % reflection and 5-energy cost.
- **Better special-attack animations** — the three specials now run longer choreographed sequences (Mystic 0.92 s, Armor 0.94 s, Arcane 0.84 s; the old 0.62 / 0.62 / 0.58 s versions were single-pulse casts) with new full-body pose stages (gather → levitate burst → pulse → settle; overhead charge → leap → slam → settle; coil → blink kick → double follow-through → settle) and new procedural FX kinds: rotating `star` starburst, ground-plane `groundwave` shock arcs, spinning gravity-driven rock `shard`s and a vertical `rift` lens tear, layered with extra rings, pillars, sigils, slashes, streaks, orbs and crack decals. Damage, energy cost, radius and names are unchanged. Stills: `desktop_13/14/15_special_*.png` and `emulator_18/19/20_special_*.png`.
- **Tests** — smoke test grew from 150 to **190** checks and the UI test from 83 to **86**; the debug APK was rebuilt, verified on the emulator, and the docs/screenshots were refreshed.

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
