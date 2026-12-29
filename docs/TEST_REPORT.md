# Test report

Last updated: 29 Dec 2026.

The original package shipped with 28 static checks and stated that Godot had never been run and no APK had been built. This report records what was actually executed on this machine for the **current build** (the 27 Dec repair pass, the 28 Dec feature pass: per-move animations, flight, combos, specials/ultimates, stronger enemies, and the 29 Dec guard/special pass: a fire-reflecting guard ward and longer multi-stage special animations) and what remains unverified. Screenshots referenced below are in [`screenshots/`](screenshots/).

## Environment used

- Windows host, **Godot 4.8.stable.official.6b1d9928d** (standard console build).
- Microsoft OpenJDK 17.0.19, Android SDK `platforms;android-36`, `build-tools;36.1.0` and `36.0.0`, platform-tools.
- Godot 4.8 export templates (standard, non-C#).
- Emulator: AVD `Pixel_7` (`sdk_gphone16k_x86_64`), **Android 17 / API 37**, 1080×2400 @ 420 dpi, started with `-gpu swiftshader_indirect -no-audio -no-boot-anim`. The activity rotates to landscape on a 2400×1080 surface (`ROTATION_90`), which gives a 1600×720 logical viewport under `expand` aspect.
- APK under test (rebuilt 29 Dec 2026 09:20): `build/RiseOfTheIronKing-debug.apk`, debug-signed with a local debug keystore, **54,949,090 bytes**, SHA-256 `42D85D438F09915564F0F5FC9A6A22F67FEFA15F1CCF727BF61638721F026391`. (The 28 Dec APK — 54,936,802 bytes, SHA-256 `3AC00E8190F8C9C70569D27A50F1B25E63FFEEB1188BA1469FF08A7FC8C79316` — and the 27 Dec APK — 54,875,362 bytes, SHA-256 `633F8FAA8B71633F350D3180A510EF076CB59BE0610B0C6F64DEF93449C5191E` — are superseded.)

## 1. Static checks + Godot import/parse

Command: `GODOT_BIN=<godot> python tools/validate_project.py`

Result: **28 checks, 0 errors**, including `Godot headless import/parse check passed`.

## 2. Gameplay smoke test (headless)

Command: `godot --headless --path . --script res://tests/smoke_test.gd`

Result: **190 passed, 0 failed.** Covers:

- **Basics:** boots into main menu; start; walking; jump and landing; dash and cooldown.
- **Flight:** first jump press leaves the ground without flying; pressing jump again in mid-air starts flight and spends energy; holding ascend reaches the flight ceiling (y ≤ 302); pose state becomes `flying`; energy drains while airborne; the hero stays airborne; heavy while flying triggers the `dive_kick` animation state; the dive lands back on the floor. The direct `fly` action lifts off from the ground, switches to the flying animation and toggles flight off. Flight ends when energy runs out (hero falls) and energy regenerates while grounded.
- **Armor chain (punch/kick):** Iron Jab 18 (trooper 55 → 37), Gauntlet Cross 20 (→ 17), Roundhouse Kick 24 kills it; combo counter reaches 3 and shards/score are awarded. Full five-link chain on a 540 HP target: Iron Jab 18 / Gauntlet Cross 20 / Roundhouse Kick 24 / Axe Kick 26 / Meteor Fist 40, each with its own animation state, finisher named `METEOR FIST`. Standalone heavy: Titan Haymaker 48 (`armor_heavy`). Heavy after two quick light hits links into Rising Titan Kick for 62 (`armor_rising_kick`). Dash + light: Blitz Kick 30 (`armor_dash_kick`).
- **Mystic:** ranged chain — Mystic Bolt 22 (`mystic_bolt_1`), Twin Bolt 22 (`mystic_bolt_2`), Spirit Pulse 30 (`mystic_pulse`) — 14 energy total; bolt hits a hovering drone for 22. Melee chain within range: Spirit Jab 14 / Spirit Kick 16 / Soul Palm 24, then heavy in range = Dragon Kick 38 (`mystic_heavy_kick`). Heavy at range = Arc Beam 60 piercing, which destroys two enemies in a line.
- **Arcane:** Rift Jab 12 (`arcane_palm`); full four-link chain Rift Jab 12 / Slip Kick 14 / Phase Kick 16 / Arcane Breaker 22. Standalone heavy: Rift Breaker 35 (`arcane_heavy`). Heavy after two light hits links into Cyclone Kick 46 (`arcane_cyclone_kick`). Dash + light: Phase Strike 26 (`arcane_dash_kick`).
- **Dive kick:** Armor dive landing blast deals 58 to a nearby target; landing animation plays (`dive_land`); the hero is grounded afterwards.
- **Defence (melee):** Armor shield cuts a 20 damage hit to 4; Mystic ward cuts it to 10; unshielded takes 20.
- **Reflective guard ward (fire bolts):** With Armor guard held and energy available, a 20-damage enemy bolt reaching the ward is blocked — health stays 100, 5 energy is spent (60 → 54..57 with regen), 3 ultimate is gained, the ward flash triggers (`shield_flash > 0`), the bolt stays in flight as a hero-team `reflected_bolt` with `reflected = true` and **12 damage** (60 % of 20) and its direction/velocity now point back toward the shooter (+x). Stepping the simulation on, the reflected bolt hits the 540 HP Colossus for 12 (→ 528), is consumed on impact, adds ≥ 12 score and +5 ultimate (total ≥ 8). Damage scaling: 20 → 12, 14 → 8, 11 → 7 — every reflected hit is smaller than the original; three guarded bolts spend 15 energy and charge 9 ultimate in Armor; Mystic deflects charge 2 ultimate each. Gates: with 0 energy a guarded hit cannot be reflected (`guard_projectile` returns 0); with guard lowered it returns 0; a synthetically fired 20-damage bolt with no guard raised deals full damage (health 80), records no reflection and is consumed on hit. Touch guard reflection is also checked in the UI test (below).
- **Per-mode specials:** each mode's special has its own animation state, move name, spawned VFX kinds, energy cost and damage (Armor 30 energy / 65 damage; Arcane 20 / 50; Mystic 25 / 45). Every special runs 0.8 s or longer (Mystic 0.92 s, Armor 0.94 s, Arcane 0.84 s) and its animation spawns the expected multi-stage effects within the cast: Mystic `column`, `sigil`, `orb`, `ring`, `spark`; Armor `groundwave`, `star`, `shard`, `crack`, `ring`, `spark`; Arcane `rift`, `slash`, `streak`, `ring`, `spark`. With insufficient energy the special does nothing.
- **Per-mode ultimates:** each mode's ultimate has its own animation state, name and multi-stage VFX; it consumes the full meter, grants ≥ 0.7 s of wind-up invulnerability and deals 220 damage in its radius (on the 540 HP Colossus; also checked to destroy a Bulwark).
- **Animation data:** for every listed move the procedural pose solver produces at least **4 distinct full-body poses**; the three specials (sampled at 50 % of their new 0.92 / 0.94 / 0.84 s durations) have three unique mid-cast poses; the three ultimates have three unique mid-cast poses.
- **New enemies:** Gunner (95 HP) enters a ranged wind-up and fires a three-round burst. Reaver (125 HP) telegraphs `spread` while airborne, fires three aimed shots in a three-way spread and stays airborne. Sentinel (300 HP) telegraphs a `charge`, enters `charging`, charges toward the player, then is `recover`-vulnerable; it takes only 35 % damage from the front (14 of 40) and 125 % from behind (50 of 40). The Ruin Colossus (540 HP) enters phase 2 below 45 % health, moves faster and opens phase 2 with a shockwave fan of at least three projectiles.
- **Pause:** disables player control and freezes enemies; resume restores both.
- **Waves & end states:** all five waves trigger at x = 650 / 1350 / 2210 / 3080 / 3790 with counts 3 / 4 / 4 / 3 / 1, titles `STREET PATROL`, `AIR SUPPORT`, `HEAVY RESISTANCE`, `IRON SENTINEL`, `THE RUIN COLOSSUS` and the exact rosters listed in the README. Defeating the boss sets `boss_defeated` and removes it; reaching the beacon at x = 5050 after the boss enters victory; lethal damage enters defeat.

## 3. UI / input / persistence test (headless)

Command: `godot --headless --path . --script res://tests/ui_test.gd`

Result: **86 passed, 0 failed.** Synthetic mouse, touch and key events are pushed through the game viewport. Covers:

- Viewport keeps 1280 logical width; main menu → How to Play → BACK; SETTINGS page; mouse clicks on buttons.
- MUSIC slider click at 25 % updates the stored percentage, bus dB and mute state; dragging to 0 % mutes the bus; SFX slider drag updates live; values are written to `user://settings.cfg`.
- Screen-shake toggle flips the setting; camera offset moves with shake enabled and stays zero when disabled.
- START GAME resets the menu page; tapping the pause circle pauses; RESUME, RESTART LEVEL and MAIN MENU pause buttons work; returning to title clears enemies.
- Enter on subpages goes back instead of starting; Enter on the main page starts; a Back request on a title subpage returns to the main page without quitting; Back pauses while playing and resumes while paused; Esc, P, R and M bindings.
- Touch joystick sets axis, walks the hero right, reverses when dragged left, stops on release.
- **Touch action buttons:** HIT (armor light, 18 damage), HEAVY (48 damage punch), MODE cycles and starts cooldown, DASH dashes with cooldown, JUMP lifts the hero, GUARD raises the shield and cuts a 20 damage hit to 4; while touch GUARD is still held an enemy fire bolt is reflected — the reflection counter increments, health is unchanged by the bolt, and the returned `reflected_bolt` carries 12 damage — then releasing GUARD drops the shield. ULT fires (Titan Breaker animation), consumes the meter and grants wind-up invulnerability.
- **Touch specials:** SPEC in Mystic (`special_mystic`, ARCANE NOVA, 45 dmg, 25 energy), Armor (`special_armor`, SEISMIC HAMMERFIST, 65 dmg, 30 energy) and Arcane (`special_arcane`, RIFT KICK, 50 dmg, 20 energy).
- **Touch flight and dive:** a single short JUMP tap stays a normal jump and the button reads `JUMP`; tapping JUMP again in mid-air starts flight and engages the ascent hold (`fly_thrust`); the button relabels to `RISE`; holding ascends to the ceiling (y ≤ 302); the flying animation plays; energy drains; releasing leaves the hero hovering with `RISE` still shown; pressing JUMP while flying keeps flight active; HEAVY while flying starts a dive kick (`dive_kick`), the label becomes `DIVE`; the dive lands, the hero is grounded and the button returns to `JUMP`.
- Victory/defeat buttons: PLAY AGAIN restarts; victory saves best score and victories to `user://progress.cfg`; progress reloads from disk; lethal damage enters defeat; enemies freeze on the defeat screen; MAIN MENU returns to title.
- The test backs up and restores existing `user://settings.cfg` and `user://progress.cfg`.

Note: under `stretch/aspect="expand"` the headless 64×64 window expands to a 1280×1280 logical viewport, so tests adapt to the live viewport size instead of assuming 1280×720.

## 4. Visual QA — rendered frames

`tests/capture_ui.tscn` (`tests/capture_ui.gd`, excluded from the APK export) rendered every screen and move through Godot's movie writer at 1280×720, 60 fps. Curated stills are in `screenshots/desktop_*.png` (26 images; on 29 Dec `desktop_02`, `04`, `13`–`15` were re-captured for the new guard text, top hint bar and special animations, and `desktop_25`–`26` were added for the shield reflection; the rest are unchanged from the 28 Dec pass):

| File | Content |
|---|---|
| `desktop_01_menu.png` | Title menu; updated keyboard hint (`SPACE JUMP / AIR FLY · F FLY …`), best score and victories |
| `desktop_02_howto.png` | Rewritten How To Play page: controls, flight, attack summary, three mode cards, ultimate line and the new guard rules (`GUARD ... reflects fire at 60%`, `hold GUARD to reflect fire`, `GUARD blocks melee and reflects fire bolts at 60% damage (5 energy per block)`) — all text fits, BACK button visible |
| `desktop_03_settings.png` | Settings page with four sliders and screen-shake toggle |
| `desktop_04_gameplay_keyboard.png` | Armor mode gameplay: Roundhouse Kick connecting for combo 6, move callout, updated keyboard hint bar (`I SHIELD (REFLECTS FIRE)`) |
| `desktop_05_pause.png` | Pause overlay |
| `desktop_06_touch_overlay.png` | Touch overlay: CELESTIAL CATACLYSM cast, combo 10, RISE/DIVE-capable touch buttons, subtitles |
| `desktop_07_victory.png` | Victory summary screen |
| `desktop_08_defeat.png` | Defeat summary screen |
| `desktop_09_armor_combo.png` | Armor chain finisher: Meteor Fist with golden sigil rings |
| `desktop_10_arcane_combo.png` | Arcane linked heavy: Cyclone Kick with blue crescent trail |
| `desktop_11_mystic_combo.png` | Mystic linked heavy: Dragon Kick with green crescent trail |
| `desktop_12_mystic_ranged.png` | Arc Beam piercing a Sentinel and the Ruin Colossus |
| `desktop_13_special_armor.png` | Seismic Hammerfist impact: hero slamming down inside a golden starburst with ground-plane shock arcs, rock shards and a crack decal |
| `desktop_14_special_arcane.png` | Rift Kick: coiled hero blinking forward with blue rings, slash streaks and a vertical rift tear beside the Bulwark |
| `desktop_15_special_mystic.png` | Arcane Nova: levitating hero inside green spirit columns, layered sigil rings and orbiting orbs |
| `desktop_16_ultimate_armor.png` | Titan Breaker: airborne swing, golden rings, callout |
| `desktop_17_ultimate_arcane.png` | Rift Tempest: blue concentric rings and swirl arcs |
| `desktop_18_ultimate_mystic.png` | Celestial Cataclysm: green sigils, orbs and pillar |
| `desktop_19_flight.png` | Keyboard flight: hero hovering, `FLYING` HUD tag, drained energy |
| `desktop_20_flight_touch.png` | Touch flight: `RISE` button pulsing and held, `FLYING` tag, thruster flames |
| `desktop_21_flight_dive.png` | Arcane dive kick: `DIVE` tag, `DIVE KICK` callout, Reaver and troopers on screen |
| `desktop_22_roster.png` | Hero plus all eight enemy kinds (Trooper, Gunner, Bulwark, Obsidian Guard, Iron Sentinel, Ruin Colossus boss, Drone, Reaver) and the boss bar |
| `desktop_23_telegraphs.png` | Enemy telegraphs: Gunner burst cone and Reaver spread cones after the cone-radius fix |
| `desktop_24_boss_phase2.png` | Ruin Colossus phase 2 (shockwave fan wind-up, health 230 / 540) |
| `desktop_25_shield_reflect.png` | Armor guard ward: `WARD REFLECT -12` toast, gold deflect rings, returned gold bolt leaving the ward, red incoming burst shot, HUD `WARD` badge and gold energy bar, with Gunner, Drone, Reaver and Bulwark on screen |
| `desktop_26_shield_reflect_touch.png` | Same reflection moment with the touch overlay: GUARD button pressed and highlighted, `WARD` badge, `WARD REFLECT -12` toast and flash rings |

Capture notes: these frames are a scripted visual QA scene, not live play. Stationary targets are spawned with `attack_timer = 999` / `speed = 0` and static line-ups with `set_process(false)` so poses can be inspected; specials and ultimates are captured against the Ruin Colossus (which does not have Bulwark/Sentinel damage reduction). Damage numbers, costs and state transitions are asserted by the headless tests above, not read from the pictures.

29 Dec capture notes: the specials are triggered at frame 6 and the stills pick overlapping mid-cast moments — Mystic frame 30 (≈ 0.40 s, levitating burst with columns and orbs), Armor frame 38 (≈ 0.53 s, slam impact with starburst, ground waves and shards) and Arcane frame 36 (≈ 0.50 s, blink kick with rings, streak and the rift tear). The `shield_reflect` scene raises the hero's Armor guard in front of frozen Gunner (640), Drone (760/420), Reaver (900/330) and Bulwark (900/560) props, then fires two incoming bolts at frames 6 and 8 (20 and 14 damage). Frame 56 (shown) captures the first deflect — `WARD REFLECT -12`, flash rings and the gold bolt leaving the ward; frame 80 catches the second deflect (`WARD REFLECT -8`) and the first reflected bolt reaching the Gunner (whose hit flash is visible in later frames). The `--touch-ui` variant of the same shot is `desktop_26_shield_reflect_touch.png`. All captured frames were inspected and none of the capture runs logged draw/script errors (only the usual Godot exit-time ObjectDB/resource notices).

## 5. Android emulator verification (final debug APK, 29 Dec 2026)

Installed with `adb install -r build/RiseOfTheIronKing-debug.apk` (incremental install succeeded), launched via `monkey`; foreground activity `com.fanproject.riseoftheironking/com.godot.game.GodotAppLauncher` on the rotated landscape surface. Confirmed by `adb` dumps and `screencap` pulls (`screenshots/emulator_*.png`, 21 images: `emulator_01` and `02` refreshed and `emulator_16`–`21` new on the 29 Dec build; `emulator_03`–`15` are retained from the 28 Dec build for screens and checks that did not change in this pass):

| Check | Result | Evidence |
|---|---|---|
| APK manifest / signature | package `com.fanproject.riseoftheironking`, versionName 0.1.0, versionCode 1, minSdk 24, targetSdk 36, ABIs arm64-v8a + x86_64, `screenOrientation=0` (landscape), signed with the Android Debug certificate (v2 and v3 schemes valid) — checked again on the 29 Dec APK | `aapt2 dump badging/xmltree`, `apksigner verify` |
| Launch and layout | Boots to the drawn title menu in landscape on the 2400×1080 surface (1600×720 logical); no letterboxing; title hint reads `SPACE JUMP / AIR FLY · F FLY` | `emulator_01_menu.png` (29 Dec) |
| How to Play page | Tap opens the refreshed page: controls, flight, attack summary, three mode cards, ultimate line and the new guard rules (`GUARD ... reflects fire at 60%`, `hold GUARD to reflect fire`) are all on-screen without clipping at 20:9; BACK returns to the title and START GAME then works | `emulator_02_howto.png` (29 Dec) |
| Settings apply and persist (28 Dec build) | Dragged MASTER VOLUME to 40 % (MUSIC was already 40 % from the prior session on that install), tapped SCREEN SHAKE to OFF; `run-as … cat files/settings.cfg` showed `Master=0.4`, `Music=0.4`, `screen_shake_enabled=false`; after `am force-stop` and relaunch the Settings page still showed MASTER 40 %, MUSIC 40 %, SCREEN SHAKE OFF. Not repeated on the 29 Dec build; settings code and UI did not change and the headless UI test still passes | `emulator_03_settings_persisted.png` |
| START GAME | Tap starts the run with HUD, touch joystick, eight action buttons and pause circle; re-verified on the 29 Dec build | `emulator_04_gameplay_start.png` |
| Touch MODE button | Switches modes: `ARMOR MODE` / `ARCANE MODE` toast, HUD `MODE:` line updates, character colour changes; exercised in both the 28 Dec and 29 Dec runs | `emulator_05_mode_switch.png` |
| Touch joystick run into wave 1 | Holding the joystick fully right ran the hero into the first trigger: objective changed to `Clear the enemy patrol`, two troopers and a Gunner spawned and approached, subtitle `The gates are broken. Let them come.` shown; re-verified on the 29 Dec build | `emulator_06_wave1.png` |
| Touch punch/kick combo (28 Dec build) | Spaced HIT taps in Armor mode chained light attacks: `ROUNDHOUSE KICK` callout, `COMBO 5`, `SCORE 318`, `SHARDS 20`, about half the ULTIMATE bar charged (plus the charge ring on the ULT button), one trooper already defeated, hero damaged by enemy fire. Not repeated on the 29 Dec build; covered by the UI test | `emulator_07_combat_combo.png` |
| Touch pause / resume (28 Dec build) | Tapping the pause circle opens the PAUSED overlay; tapping RESUME returns to play; the pause circle was also used in the 29 Dec run to pause the live fight | `emulator_08_pause_touch.png`, `emulator_11_resumed_after_back.png` |
| Android Back in play (28 Dec build) | First Back press pauses (`PAUSED` overlay); tapping RESUME resumes gameplay; Back on title subpages returns to the title | `emulator_10_paused_by_back.png`, `emulator_11_resumed_after_back.png` |
| Touch flight (28 Dec build) | Double-tap JUMP: second press in mid-air started flight — HUD tag `FLYING`, energy bar drained to ~88 %, JUMP button relabelled `RISE` with pulsing ring and pressed highlight, hero airborne with green sigil ring and thruster flames. Releasing the button left the hero hovering higher on screen with `FLYING` and `RISE` still shown | `emulator_12_flight_touch.png`, `emulator_13_flight_hover.png` |
| Touch dive kick (28 Dec build) | Pressing HEAVY while flying: HUD tag `DIVE`, callout `DIVE KICK`, button relabelled `DIVE`, dive pose with green arcs; the next frame showed the landing blast rings and the button back to `JUMP` | `emulator_14_dive_kick.png`, `emulator_15_dive_land.png` |
| **Touch GUARD ward and fire reflection (29 Dec build)** | After running into wave 1 in Armor mode, holding GUARD highlighted the button, showed the `WARD` badge in the health plate, tinted the energy bar gold and drew the golden guard ring. When Gunner/Drone fire bolts arrived, they were deflected: the toast read `WARD REFLECT -7`, gold shock rings flared around the ward and two gold reflected bolts flew back toward the drone and the Gunner; health did not fall while guarding (the red bar stayed at the pre-guard level), the next frame showed `SCORE 7` from the first reflected hit and the ULTIMATE bar had risen between frames | `emulator_16_guard_ward.png`, `emulator_17_shield_reflect.png` |
| **Touch specials (29 Dec build)** | From a fresh START GAME (title → START GAME): SPEC in Mystic → `ARCANE NOVA` callout, concentric green burst rings, spirit columns/pillar and lifted burst pose, energy 100 → ~75; MODE to Armor then SPEC → `SEISMIC HAMMERFIST` with golden starburst, ground-plane shock ellipses and raised-arm leap/slam pose, energy spent 30; MODE to Arcane then SPEC → `RIFT KICK` with blue rings, rift streak/slash and blink-kick pose, energy spent 20 | `emulator_18_special_mystic.png`, `emulator_19_special_armor.png`, `emulator_20_special_arcane.png` |
| **Touch special in live combat + defeat screen (29 Dec build)** | Earlier in the same session, SPEC (Armor) in wave 1 cleared the two troopers that had cornered the hero (`SEISMIC HAMMERFIST`, score 235, shards 20, enemies felled 2); the hero later fell to the remaining Gunner and the defeat screen showed `THE CITY HAS FALLEN` with score 235, shards 20, best combo 0, time 00:29, enemies felled 2. Tapping MAIN MENU returned to the title, from where How to Play → BACK → START GAME worked | `emulator_21_defeat.png` |

Notes on emulator timing: the software-GL emulator renders the game at only a few simulated frames per second, so game time advances much slower than wall time. Double-tap flight therefore required the two JUMP presses to be issued in the same `adb shell` command (gap ≈ 0.4 s wall time), and Armor combo links were spaced ≈ 2.7 s wall time so each tap arrived after the previous attack's cooldown had finished in game time. On 29 Dec, GUARD was held with `adb shell input motionevent DOWN 1957 892` and released with `motionevent UP`, with `screencap` pulls every ≈ 0.8 s during the hold; specials were captured by tapping SPEC (`input tap 1950 735`) and pulling consecutive screenshots, which caught different mid-cast stages because each `screencap` round trip takes roughly 0.3–1 s. The first app launch after this emulator cold boot landed on the launcher behind a "System UI isn't responding" dialog (AVD boot slowness, unrelated to the game); after tapping Wait and re-launching with `monkey` the activity came to the foreground and behaved normally. These are emulator-performance quirks, not game behaviour; the same windows are 0.9 s chain window / ~0.3 s cooldown on real hardware.

Crash / script log check: `logcat` on the 29 Dec build showed no GDScript errors, script warnings, crashes or ANRs for the app process (pid 4293 stayed alive through all checks). As with the previous build, `logcat` contains Godot engine messages from the software GL driver at startup:

```text
WARNING: Failed to load cached shader, recompiling.
ERROR: SceneShaderGLES3: Program linking failed:
   at: _display_error_with_code (drivers/gles3/shader_gles3.cpp:275)
ERROR: Method/function failed.
WARNING: shader failed to compile, unable to bind shader.
```

Every captured 2D frame rendered correctly despite these messages. They appear to come from SwiftShader's fragment uniform limit and were already present on the earlier build; they should be re-checked on real-device GPUs.

## Defects found and fixed during the passes

First pass (27 Dec 2026):

- GDScript indentation error in `game.gd` (`_on_player_area_attack`) blocked parsing; untyped `spawn_x` inference and `spawn_enemy` return type fixed.
- Malformed `Rect2` and off-center text in the original HUD; HUD rewritten to draw all menus, HUD and touch controls.
- Projectiles could not hit hovering drones (hit radius fix); area blasts now hit airborne enemies; light-hit knockback reduced so combos connect.
- Pause did not freeze enemies; pause, victory and defeat now freeze them.
- `project.godot`: missing ETC2/ASTC import setting broke Android export; orientation defaulted to portrait/letterboxed (fixed to landscape); switched to `expand` aspect so 20:9 phones fill the screen; disabled mouse/touch emulation.
- Android Back exited the app from title subpages; subpages now consume Back and return to the title.
- Added persistence (`user://settings.cfg`, `user://progress.cfg`), drawn menus/touch controls and the audio manager rebuild.

Feature pass (28 Dec 2026), found while implementing and testing:

- `_heavy_attack()` reset the light-chain counter in a way that prevented linked heavy enders and shared one branch; the reset was moved into the standalone-heavy branches, so heavy after 2+ light hits now produces Rising Titan Kick / Cyclone Kick / Dragon Kick (when in range), while a standalone heavy still gives Titan Haymaker / Rift Breaker / Arc Beam.
- The How To Play page overflowed/clipped with the new move lists and flight lines; it was rewritten with short lines and a `_draw_centered_fit()` helper, and verified on desktop (1280×720) and on the emulator (1600×720 logical).
- Gunner/Reaver telegraph cones were drawn far too large (`radius * 0.54`, up to ~302 px); burst/spread cones are now clamped to 64–130 px. Verified in `desktop_23_telegraphs.png`.
- Touch HEAVY while flying and the JUMP button's RISE/DIVE labels are unified through `hud.action_button_label()`; the flight hold (`fly_thrust`) is cleared on release and when flight ends so a stale hold cannot leak into the next flight.
- Combat routing was extended for the new enemies: vertical tolerance for flying targets (Reaver hovers around y ≈ 330, the Colossus hit centre is higher), area attacks cover an air column when flying, and enemy projectiles carry an aim offset so Gunner/Reaver shots converge on the hero.
- `data/level_01.json` wave list was synchronised with `game.gd`'s wave table.

Guard / special pass (29 Dec 2026), found while implementing and testing:

- The new ward flash drawing in `player.gd` declared a second local variable named `flash` inside `_draw()` (a `flash` local already existed for hurt flashes); GDScript rejected the script with `There is already a variable named "flash" declared in this scope`. Renamed the new variable to `ward_flash`; the smoke test then ran clean.
- `HUD` hint/how-to lines needed rewording for the new reflection rule without overflowing the panel; verified by re-capturing `howto` at 1280×720 and on the emulator (1600×720 logical).
- The ward's extra deflection rings and flash are clamped to `shield_flash / SHIELD_FLASH_TIME` and the ward dims to 30 % opacity at zero energy so an empty ward no longer looks active.
- Special animation timings were lengthened (`0.92 / 0.94 / 0.84 s`, lock timers `0.28 / 0.30 / 0.26 s`); the smoke test's animation-duration table and pose-signature test were updated to match, and the special FX test steps 58 physics frames to observe all staged effects (`column`/`star`/`groundwave`/`shard`/`rift` etc.).
- A stale reference to an unused `SHIELD_WARD_RADIUS` constant was dropped; the 46 px guard reach is applied in `game.gd`'s projectile collision check and asserted indirectly through the reflection tests.

## Not verified / limitations

- **No physical Android device** was available; all device testing was on the x86_64 emulator with software GL. The `arm64-v8a` device path has not been run.
- **Audio was not heard.** The emulator ran with `-no-audio`. Tests verify bus routing, volume/mute math, persistence and WAV file validity, not audible output or voice quality.
- **No complete manual playthrough on the emulator.** Emulator play on the 29 Dec build covered the title, How to Play, defeating and restarting from the defeat screen, a wave-1 fight (two troopers + Gunner), held touch GUARD reflecting incoming fire bolts, an Armor special in live combat, mode switches, and all three specials from a fresh start; the 28 Dec run covered Settings persistence across relaunch, touch punch/kick combos, pause/resume, Android Back, touch flight and the dive kick. Waves 2–5, Arcane and Mystic basic combos, the Sentinel/Reaver/Bulwark behaviours, Colossus phase 2, the victory screen, touch ultimate and the touch GUARD release transition were **not** reached by hand on the emulator; they are covered by the headless tests and rendered captures.
- **Touch ultimate on device** was not exercised (it needs a full meter); it is covered by `tests/ui_test.gd` and by `desktop_06_touch_overlay.png`.
- **Guard reflection details not observable by eye on the emulator:** the 60 % scaling for every bolt damage value (11/12/13/14/20), the 5-energy cost, the +2/+3 deflect ultimate and the zero-energy/lowered-guard gates are asserted by the headless tests; on the emulator only the Gunner/Drone reflection (toast `WARD REFLECT -7`, returned gold bolts, score +7, no health loss) was observed. Reaver spread and the Colossus phase-2 fan use the same code path (`kind = "enemy_bolt"`, `team = "enemy"`) but were not fired at a guarded hero on the device.
- **Emulator frame rate** with SwiftShader is extremely low (a few simulated frames per second), so real-time feel, combo timing and responsiveness were not judged there.
- **Release build not produced.** Only the debug-signed APK exists. The `Android Release` preset is present but untested and has no distribution keystore.
- **Performance, memory, battery and startup time** were not profiled. Startup on the software-GL emulator took roughly 20 seconds.
- **Known engine log noise on SwiftShader** (see above) needs confirmation on physical hardware.
- **No internet blueprint was retrieved.** The web-search tool returned HTTP 402 Payment Required during this session, so no external blueprint, template or animation reference was fetched or copied; all new moves and effects are original procedural code in this repository.
- Levels 2–5 and the other roadmap items are not implemented (see `LEVEL_ROADMAP.md`).
