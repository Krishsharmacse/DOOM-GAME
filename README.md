# Rise of the Iron King

An original, offline 2D side-scrolling action-platformer prototype built with Godot 4.8 and GDScript.

The playable slice is **Level 1: The Fall of Valdoria**. It uses an original armored-sorcerer protagonist, the Iron Regent, plus original robot enemies and the Ruin Colossus. It is not a Marvel/Doctor Doom product and has no Marvel names, artwork, logos, dialogue, or recordings.

> **Status (27 Dec 2026):** The delivered source package had never been opened in Godot. It has now been repaired, run, tested headlessly, exported as a debug APK and exercised on an Android emulator. See [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md) for exactly what was verified and what was not.

## What is in this build

- Level 1: four encounter waves (street troopers / Hover Sentinels / Bulwark + Obsidian Guard / Ruin Colossus boss) and an evacuation-beacon victory condition.
- Three combat modes — Mystic, Armor and Arcane — with light and heavy attacks, jump, dash, guard, special and ultimate.
- Procedurally drawn hero, enemies, boss, Valdoria skyline, wreckage, fire, smoke and parallax layers.
- Local synthesized music, sound effects and voice lines with on-screen subtitles.
- Drawn UI (no image assets needed): title menu, How to Play page, Settings page, in-game HUD, pause, victory and defeat screens, toasts and subtitles.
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
| Light attack | J | HIT |
| Heavy attack | K | HEAVY |
| Dash | L | DASH |
| Guard | Hold I | Hold GUARD |
| Special | U | SPEC |
| Switch mode | Q or Tab | MODE |
| Ultimate | O | ULT |
| Pause / resume | Esc, P, or tap the pause circle | Pause circle (top-right) / Android Back |
| Menus | Mouse click, or Enter (start; on subpages it goes back) | Tap buttons |
| Restart level (paused) | R | RESTART LEVEL |
| Return to title (paused) | M | MAIN MENU |

Full details are in [`docs/CONTROLS.md`](docs/CONTROLS.md).

## Run on desktop

1. Install Godot **4.8 stable** (standard build, not .NET).
2. Import this folder's `project.godot`, or run `run_project.bat` / `run_project.sh` with `godot` on PATH (or `GODOT_EXE` / `GODOT_BIN` set).
3. Press F5. The title screen appears; click START GAME or press Enter.
4. To preview the touch overlay on desktop, pass the user argument `--touch-ui` after `--`, for example:
   `godot --path . -- --touch-ui` (the executable name depends on your Godot install).

## Tests

Run from this folder with Godot 4.8:

```bash
godot --headless --path . --script res://tests/smoke_test.gd   # 35 gameplay checks
godot --headless --path . --script res://tests/ui_test.gd      # 59 UI / input / persistence checks
GODOT_BIN=/path/to/godot python tools/validate_project.py      # 28 static checks + headless import/parse
```

Latest results on the repair machine: **smoke 35/35, UI 59/59, static 28/28 (0 errors)**. The UI test backs up and restores `user://settings.cfg` and `user://progress.cfg`. Details, emulator checks and gaps are in [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md).

## Android debug build

The debug APK is at [`build/RiseOfTheIronKing-debug.apk`](build/RiseOfTheIronKing-debug.apk): debug-signed, 54,875,362 bytes, version 0.1.0 (versionCode 1), minSdk 24, targetSdk 36, ABIs arm64-v8a + x86_64.

```bash
adb install -r build/RiseOfTheIronKing-debug.apk
```

It was verified on a `Pixel_7` emulator (Android 17 / API 37, x86_64, 1080×2400): install, landscape launch, title / how-to / settings pages, persisted settings, START GAME, touch joystick movement, MODE switch, HIT attacks, touch pause / resume and Android Back behavior. It has **not** been run on a physical phone, audio has **not** been listened to (the emulator ran with `-no-audio`), and no release APK has been produced. Build and signing instructions are in [`docs/ANDROID_EXPORT.md`](docs/ANDROID_EXPORT.md).

## Project structure

```text
project.godot           Godot 4.8 project settings (landscape, expand aspect, ETC2/ASTC)
export_presets.cfg      Android Debug + Android Release presets
scenes/main.tscn        main scene (wires game, HUD, audio, background, player)
scripts/
  game.gd               wave sequencing, combat routing, projectiles, state flow, progress
  player.gd             player controller and procedural character rig
  enemy.gd              enemy AI and boss telegraphs
  background.gd         procedural Valdoria environment and layered parallax
  hud.gd                drawn menus/HUD/touch controls and input routing
  audio_manager.gd      music, SFX, voice playback, subtitles, volume/shake settings
assets/audio/           original synthesized music, SFX and voice WAVs
data/                   level and dialogue configuration
tests/                  headless smoke test, UI test, visual-capture helpers
tools/                  static validator and Android build helper
docs/                   test report, export guide, controls, credits, roadmap, screenshots
build/                  exported debug APK
```

## Repair summary

The original source archive contained no tests, no export preset and no build. Running it in Godot 4.8 exposed blocking script errors and unfinished UI. Repairs in this folder:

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
