# Test report

Last updated: 27 Dec 2026.

The original package shipped with 28 static checks and stated that Godot had never been run and no APK had been built. This report records what was actually executed on the repaired project, and what remains unverified. Screenshots referenced below are in [`screenshots/`](screenshots/).

## Environment used

- Windows host, **Godot 4.8.stable.official.6b1d9928d** (standard console build).
- Microsoft OpenJDK 17.0.19, Android SDK `platforms;android-36`, `build-tools;36.1.0` and `36.0.0`, platform-tools.
- Godot 4.8 export templates (standard, non-C#).
- Emulator: AVD `Pixel_7` (`sdk_gphone16k_x86_64`), **Android 17 / API 37**, 1080×2400 @ 420 dpi, started headless with `-gpu swiftshader_indirect -no-audio -no-boot-anim`. The activity rotates to landscape on a 2400×1080 surface (`ROTATION_90`).
- APK under test: `build/RiseOfTheIronKing-debug.apk`, debug-signed with a local debug keystore, 54,875,362 bytes, SHA-256 `633F8FAA8B71633F350D3180A510EF076CB59BE0610B0C6F64DEF93449C5191E`.

## 1. Static checks + Godot import/parse

Command: `GODOT_BIN=<godot> python tools/validate_project.py`

Result: **28 checks, 0 errors**, including `Godot headless import/parse check passed`. The validator was updated to honor `GODOT_BIN`.

## 2. Gameplay smoke test (headless)

Command: `godot --headless --path . --script res://tests/smoke_test.gd`

Result: **35 passed, 0 failed.** Covers:

- Boots into main menu; start; walking; jump and landing; dash and cooldown.
- Armor three-hit combo (18 / 18 / 32 damage, combo counter 3, shard and score rewards).
- Mystic bolt vs a hovering drone (22 damage, energy cost); piercing beam hitting two enemies in a line.
- Arcane strike (12) and burst (50).
- Shielding: Armor reduces a 20 damage hit to 4, Mystic to 10, unshielded takes 20.
- Ultimate: 220 area damage, meter consumed, wind-up invulnerability.
- Pause disables player control and freezes enemies; resume restores both.
- Wave 1–4 spawn counts and titles; Ruin Colossus defeat removes the boss.
- Reaching the beacon after the boss enters victory; lethal damage enters defeat.

## 3. UI / input / persistence test (headless)

Command: `godot --headless --path . --script res://tests/ui_test.gd`

Result: **59 passed, 0 failed.** Synthetic mouse, touch and key events are pushed through the game viewport. Covers:

- Main menu → How to Play → BACK, SETTINGS page, mouse clicks on buttons.
- MUSIC slider click at 25 % updates the stored percentage, bus dB and mute state; dragging to 0 % mutes the bus; SFX slider drag updates live; values are written to `user://settings.cfg`.
- Screen-shake toggle flips the setting; camera offset moves with shake enabled and stays zero when disabled.
- START GAME resets the menu page; tapping the pause circle pauses; RESUME, RESTART LEVEL and MAIN MENU pause buttons work; returning to title clears enemies.
- Enter on subpages goes back instead of starting; Enter on the main page starts; a Back request on a title subpage returns to the main page without quitting; Back pauses while playing and resumes while paused; Esc, P, R and M bindings.
- Touch joystick sets axis, walks the hero right, reverses when dragged left, stops on release.
- All eight touch action buttons: HIT (armor light), HEAVY (48 damage punch), SPEC (45 damage / 25 energy), MODE cycles, DASH + cooldown, JUMP lifts the hero, GUARD raises the shield and cuts damage to 4, ULT fires, consumes the meter and grants wind-up invulnerability.
- Victory / defeat buttons: PLAY AGAIN restarts, victory saves best score and victories to `user://progress.cfg`, progress reloads from disk, lethal damage enters defeat, enemies freeze on the defeat screen, MAIN MENU returns to title.
- The test backs up and restores existing `user://settings.cfg` and `user://progress.cfg`.

Note: under `stretch/aspect="expand"` the headless 64×64 window expands to a 1280×1280 logical viewport, so the test adapts to the live viewport size instead of assuming 1280×720.

## 4. Visual QA — rendered frames

`tests/capture_ui.tscn` rendered every screen through Godot's movie writer at 1280×720. Curated stills are in `screenshots/desktop_*.png`:

| File | Content |
|---|---|
| `desktop_01_menu.png` | Title menu with START GAME / HOW TO PLAY / SETTINGS, best score and victories |
| `desktop_02_howto.png` | How To Play page with controls and three combat modes |
| `desktop_03_settings.png` | Settings page with four sliders and screen-shake toggle |
| `desktop_04_gameplay_keyboard.png` | Gameplay with HUD, mode toast, enemies and keyboard hint bar |
| `desktop_05_pause.png` | Pause overlay |
| `desktop_06_touch_overlay.png` | Gameplay with touch joystick, action buttons, subtitle and effects |
| `desktop_07_victory.png` | Victory summary screen |
| `desktop_08_defeat.png` | Defeat summary screen |

All inspected frames render with centered, readable text and correctly placed HUD/buttons.

## 5. Android emulator verification (final debug APK)

Installed with `adb install -r build/RiseOfTheIronKing-debug.apk`, launched via `monkey`, foreground activity `com.fanproject.riseoftheironking/com.godot.game.GodotAppLauncher`. Confirmed by `adb` dumps and `screencap` screenshots (`screenshots/emulator_*.png`):

| Check | Result | Evidence |
|---|---|---|
| APK manifest / signature | package `com.fanproject.riseoftheironking`, versionName 0.1.0, versionCode 1, minSdk 24, targetSdk 36, ABIs arm64-v8a + x86_64, `screenOrientation=0` (landscape), signed (v2 + v3, debug key) | `aapt2 dump badging/xmltree`, `apksigner verify` |
| Launch and layout | App boots to drawn title menu in landscape on the 2400×1080 surface; content fills the width with no letterboxing | `emulator_01_menu.png` |
| How to Play / Settings pages | Tap HOW TO PLAY opens the page; tap BACK returns; SETTINGS opens | `emulator_02_howto.png`, `emulator_03_settings_persisted.png` |
| Settings apply and persist | Dragged MUSIC to 40 %, toggled SCREEN SHAKE off; after `am force-stop` and relaunch, Settings still shows MUSIC 40 % and SCREEN SHAKE OFF | `emulator_03_settings_persisted.png` |
| START GAME | Tap starts the run with HUD, touch joystick, eight action buttons and pause circle | `emulator_04_gameplay_start.png` |
| Touch joystick movement | Holding the joystick right walked the hero across the street into the first wave (`STREET PATROL` banner, patrol trooper subtitle) | `emulator_06_wave1.png` |
| Touch MODE button | Switched to Armor mode: `ARMOR MODE` toast and HUD `MODE: ARMOR` | `emulator_05_mode_switch.png` |
| Touch HIT button | Repeated HIT taps in Armor mode produced hits: `COMBO 4`, `SCORE 72`, damaged enemy health bar and partially charged ultimate and ULT ring | `emulator_07_combat_combo.png` |
| Touch pause / resume | Tapping the pause circle opens the PAUSED overlay; tapping RESUME returns to play | `emulator_08_pause_touch.png` |
| Android Back on Settings | Returns to the title menu; the app stays alive | `emulator_09_back_from_settings_to_menu.png` |
| Android Back in play | First Back press pauses (`PAUSED` overlay); second Back press resumes gameplay | `emulator_10_paused_by_back.png` and the follow-up resumed frame |

Crash / script log check: no GDScript errors, script warnings, crashes or ANRs were observed in `logcat` during these checks. `logcat` does contain Godot engine messages on the software GPU driver at startup:

```text
ERROR: SceneShaderGLES3: Program linking failed:
Fragment shader active uniforms exceed GL_MAX_FRAGMENT_UNIFORM_VECTORS (261)
WARNING: shader failed to compile, unable to bind shader.
OpenGL API OpenGL ES 3.0 (OpenGL ES 3.0 SwiftShader 4.0.0.1) ...
```

Every captured 2D frame rendered correctly despite these messages. They appear to come from SwiftShader's 256-vector fragment uniform limit; this should be re-checked on real-device GPUs.

## Bugs found and fixed during repair

The original archive had never been run in Godot. Fixes made before the results above:

- GDScript indentation error in `game.gd` (`_on_player_area_attack`) blocked parsing; untyped `spawn_x` inference and `spawn_enemy` return type fixed.
- Malformed `Rect2` and off-center text in the original HUD; HUD rewritten to draw all menus, HUD and touch controls.
- Projectiles could not hit hovering drones (hit radius fix); area blasts now hit airborne enemies; light-hit knockback reduced (45) so combos connect.
- Pause did not freeze enemies; pause, victory and defeat now freeze them.
- `project.godot`: missing ETC2/ASTC import setting broke Android export; orientation defaulted to portrait/letterboxed (fixed to landscape); switched to `expand` aspect so 20:9 phones fill the screen; disabled mouse/touch emulation.
- Android Back exited the app from title subpages; subpages now consume Back and return to the title. Verified on the emulator.
- Added persistence (`user://settings.cfg`, `user://progress.cfg`), drawn menus/touch controls and improved audio manager.

## Not verified / limitations

- **No physical Android device** was available; all device testing was on the x86_64 emulator with software GL.
- **Audio was not heard.** The emulator ran with `-no-audio`. Tests verify bus routing, volume/mute math, persistence and WAV file validity, not audible output or voice quality.
- **No complete manual playthrough on the emulator** from wave 1 through the Ruin Colossus to the victory/defeat screens. Wave progression, boss defeat, victory and defeat are covered by the headless tests and rendered captures; emulator play covered the opening and first wave only.
- **Release build not produced.** Only the debug-signed APK exists. The `Android Release` preset is present but untested, has x86_64 disabled and no distribution keystore.
- **Performance, memory, battery and startup time** were not profiled. Startup on the software-GL emulator took roughly 15–20 seconds.
- **Known engine log noise on SwiftShader** (see above) needs confirmation on physical hardware.
- Levels 2–5 and the other roadmap items are not implemented (see `LEVEL_ROADMAP.md`).
