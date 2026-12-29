# Rise of the Iron King

An original, offline 2D side-scrolling action-platformer prototype built with Godot 4.8 and GDScript.

The playable slice now has **two rounds**:

- **Round 1 — The Fall of Valdoria:** the original city level, ending with the Ruin Colossus.
- **Round 2 — The Iron Foundry:** a new molten forge stage with foundry enemy variants, timed steam-vent hazards, the mid-boss **Forge Sentinel** and the final boss **The Crimson Sovereign** — an original crimson-skulled, black-uniformed mastermind crowned in iron and bearing a cog-sun emblem and scepter.

It uses an original armored-sorcerer protagonist, the Iron Regent, plus original enemy, boss, environment and UI designs drawn in code. It is not a Marvel/Doctor Doom/Captain America product and contains no Marvel names, artwork, logos, Hydra insignia, dialogue, or recordings; the final boss is an original character design, not Red Skull.

> **Status (29 Dec 2026, Round 2 + icon pass):** The original delivered package had never been opened in Godot. It was first repaired, tested, exported and emulator-tested (see commit history and [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md)). The 28 Dec pass added per-mode attack animations and VFX for every special and ultimate, flight, punch/kick combo chains with extra combo enders, and a tougher enemy roster. The 29 Dec guard/special pass added a defensive ward that blocks enemy fire bolts and reflects them back at reduced (60 %) damage, and rebuilt the three special attacks as longer multi-stage animations. The latest 29 Dec Stage 2 pass adds **Round 2 — The Iron Foundry**, its enemies, hazards, two bosses, phase-survival **Supply Caches** that restore HP and energy, Round 2 menu/next/replay flow and per-round progress. A final 29 Dec icon pass made the supplied artwork the app icon: the project owner first supplied a king portrait, then replaced it with the final **`Crimson Iron King Emblem.png`** (user path `C:\Users\godof\Downloads`) as the project/window icon, Android launcher + adaptive icon and Android 12+ splash icon, without changing gameplay. This README and the test report describe the current build; every result quoted was executed on this machine.

## What is in this build

- **Round 1 — The Fall of Valdoria** with **five encounter waves** and an evacuation-beacon victory condition:
  1. **Street Patrol** — two Iron Troopers and a Gunner (three-round burst).
  2. **Air Support** — Hover Drone, Reaver (airborne, three-way spread shot) and two Troopers.
  3. **Heavy Resistance** — Bulwark (takes 75 % from the front until staggered), Gunner and two Obsidian Guards (fast elites; 35 % from the front unless winding up or hit from behind).
  4. **Iron Sentinel** — an armoured Sentinel (armoured from the front, vulnerable from behind and while recovering after a charge) with a Reaver and a Drone.
  5. **The Ruin Colossus** — the boss; below 45 % health it enters phase 2 (faster movement, faster attacks, extra projectiles and fire, higher damage, slightly reduced damage taken).
- **Round 2 — The Iron Foundry** (selectable from the title menu as `ROUND 2 · THE IRON FOUNDRY`, or via `NEXT`/Enter after beating Round 1): a second 5200-px-wide level in a drawn foundry setting (blast furnaces, chimneys, crucibles, chains, gears, molten haze).
  - **Foundry hazards:** four timed steam vents at x = 860, 1540, 2180 and 4380. Each cycles idle (3.3 s) → warning glow/sparks (0.95 s) → eruption (0.55 s); a grounded hero caught within 52 px during the eruption takes 12 damage (once per eruption).
  - **New enemy variants:** **Slag Trooper** (68 HP melee, 12 dmg), **Forge Gunner** (100 HP, telegraphed three-round burst, 12 dmg), **Magma Reaver** (140 HP airborne, three-way spread, 14 dmg) and **Crimson Guard** (105 HP elite, 13 dmg; 35 % damage from the front unless winding up/hit from behind).
  - **Five waves:**
    1. **Slag Patrol** — Trooper, Slag Trooper, Forge Gunner.
    2. **Molten Skies** — Hover Drone, Reaver, Magma Reaver, Slag Trooper.
    3. **Foundry Guard** — Bulwark, Forge Gunner, Obsidian Guard, Slag Trooper.
    4. **The Forge Sentinel** — mid-boss (640 HP). Three phases: **Cold Furnace** → **Overpressure** (66 %) → **Meltdown** (30 %); speed 74 → 86 → 98, with three cycling attacks: telegraphed **jet charge** (28 dmg), **missile volley** (5 bolts, 7 in Meltdown, 16 dmg each) and **ground laser sweep** (22 dmg, 450/505/560 px reach).
    5. **The Crimson Sovereign** — final boss (860 HP). Three phases: **Crimson Court** → **Sovereign's Command** (70 %) → **Final Decree** (36 %); speed 92 → 110 → 128, cycling a **fan volley** (5 bolts in phase 1, 7 from phase 2, 16 dmg each), a **cog beam** (28 dmg, 500/545/590 px reach) and a **jet rush** (30 dmg). Entering phase 2 summons two **Crimson Guards**; entering phase 3 summons one more. Summoned guards are dismissed when the Sovereign falls.
  - Defeating both bosses opens the Rune Vault; reaching x > 5010 completes Round 2 with the **white-hot Rune-Key** and an ending screen pointing to the planned Forbidden Archive (Round 3 is not in this build).
- **Phase-survival Supply Caches (HP + energy supplements):** whenever any boss is survived into a new phase, a supply cache drops near the hero (125 px ahead). It rests for a 0.35 s grace period, then is pulled in by a 210 px magnet at 470 px/s, is collected at 46 px from the hero's chest (18 s lifetime) and restores HP and energy, clamped to 100 each. Boss payouts:

  | Boss | Phase survived | Cache restores |
  |---|---|---|
  | Ruin Colossus (Round 1) | phase 2 (≤ 45 % HP) | +25 HP, +35 energy |
  | Forge Sentinel (Round 2) | phase 2 — Overpressure (≤ 66 %) | +28 HP, +40 energy |
  | Forge Sentinel (Round 2) | phase 3 — Meltdown (≤ 30 %) | +32 HP, +45 energy |
  | The Crimson Sovereign (Round 2) | phase 2 — Sovereign's Command (≤ 70 %) | +30 HP, +45 energy |
  | The Crimson Sovereign (Round 2) | phase 3 — Final Decree (≤ 36 %) | +35 HP, +55 energy |

  Collecting a cache shows `SUPPLY CACHE · +N HP +N ENERGY` (or `HP & ENERGY FULL`), plays a chime and spawns heal rings; while one is on the floor the HUD shows a `SUPPLY CACHE DROP` hint with its remaining seconds, and the boss bar marks the phase thresholds and `SURVIVE A PHASE · SUPPLY CACHE: HP + ENERGY`.
- Three combat modes — Mystic, Armor and Arcane — each with its **own light combo chain, linked heavy ender, dash strike, dive kick, special and ultimate**. Every move has a named callout, a multi-pose procedural body animation and matching particle/ring/trail/sigil effects. The three specials play as staged 0.84–0.94 s sequences: **Arcane Nova** gathers orbs, levitates and bursts in spirit columns and pulses; **Seismic Hammerfist** charges overhead, leaps and slams down with a starburst, ground-plane shock arcs and flying rock shards; **Rift Kick** coils, blinks forward and cuts a vertical rift tear with streaks and rings.
- **Reflective guard ward:** hold Guard (`I` / touch `GUARD`) to raise a mode-coloured ward (HUD `WARD` badge, energy bar tinted in the mode colour).
  - **Melee hits** are absorbed as before: Armor takes 20 % (e.g. 20 → 4), Mystic and Arcane take 50 % (20 → 10); each blocked hit costs **5 energy**.
  - **Enemy fire bolts** — Gunner/Forge Gunner bursts, Drone shots, Reaver/Magma Reaver spreads, Forge Sentinel missile volleys, Crimson Sovereign fan volleys and the Ruin Colossus phase-2 fan — are blocked and **reflected back at 60 % damage** (rounded, minimum 1) while energy remains: 11 → 7, 12 → 7, 13 → 8, 14 → 8, 16 → 10, 20 → 12. Each deflect costs 5 energy and charges ultimate (+3 in Armor, +2 otherwise). The returned bolt is a golden hero-team bolt that flies straight back along the incoming aim at ≥ 360 px/s, strikes the first enemy in its path for the reduced damage, adds score, +5 ultimate and an impact burst, then is consumed.
  - The ward reaches 46 px toward incoming bolts while raised (38 px otherwise), flashes gold with expanding shock rings, and shows a `WARD REFLECT -N` toast. At **zero energy** the ward fails: bolts are neither blocked nor reflected and deal full damage.
- **Flight:** press Jump/Space again in mid-air (or F, or JUMP twice on touch) to lift off. Hold Space/W/JUMP to ascend, S/Ctrl or hold nothing to hover/descend, Heavy while flying performs a dive kick that ends in a landing blast. Flight costs 6 energy to start and drains 11 energy per second, and ends on landing, energy depletion, taking a hit, or F. The HUD shows a FLYING/DIVE tag and the touch JUMP button relabels to RISE, then DIVE.
- Procedurally drawn hero, enemies, three bosses (Ruin Colossus, Forge Sentinel, The Crimson Sovereign), both stage backdrops (Valdoria's streets and the Iron Foundry), hazards, supply caches, parallax layers and procedural combat VFX.
- Local synthesized music, sound effects (including new phase-transition and supply-chime clips) and voice lines with on-screen subtitles; Round 2 adds five new original voice cues.
- Drawn UI (no image assets needed): title menu with both rounds, rewritten How to Play page (fits within the panel; long lines shrink to fit instead of clipping), Settings page, in-game HUD with move callouts and combo/score, a multi-boss health bar with phase-threshold ticks, pause, victory and defeat screens (with Supply Cache totals and a `NEXT · ROUND 2` flow), toasts and subtitles.
- Settings persisted to `user://settings.cfg`: master / music / SFX / voice volume sliders and a screen-shake toggle. Changes apply immediately.
- Lightweight progress persisted to `user://progress.cfg`: global best score and victory count plus per-round `level_1_best` / `level_2_best` / `level_1_cleared` / `level_2_cleared`, summarised on the title screen (`ROUND 1 ... · ROUND 2 ... · WINS N`). This is not a mid-level save, save-slot or upgrade system.
- Keyboard + mouse controls on desktop; multitouch joystick and eight action buttons on Android, plus a touch pause button.
- Android Back: returns from How to Play / Settings to the title, pauses/resumes during play, exits from the root title page.
- Landscape canvas: 1280×720 logical base with `canvas_items` stretch and `expand` aspect, so 20:9 phones fill the screen without letterboxing. `project.godot` forces landscape (`window/handheld/orientation=0`).
- **App icon:** the project owner's final **Crimson Iron King Emblem** artwork (1254×1254 RGBA PNG with transparent corners) is the project icon (`icon.png`, 1024×1024, alpha preserved; used for the desktop window/editor icon) and the Android launcher icon: a 192 px legacy launcher icon plus a 432×432 adaptive layer pair (transparent emblem foreground at 300 px centred, dark crimson radial-glow background), from which Godot also builds the Android 12+ splash icon. It is the only bitmap asset; all in-game art is still drawn procedurally.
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
| Menus | Mouse click, or Enter (start Round 1; on subpages it goes back; on Round 1 victory it starts Round 2; on victory/defeat it replays the current round) | Tap buttons (title: `ROUND 1`, `ROUND 2`, How to Play, Settings) |
| Restart current round (paused) | R | RESTART ROUND |
| Return to title (paused) | M | MAIN MENU |

Full details, including every combo and special, are in [`docs/CONTROLS.md`](docs/CONTROLS.md).

## Run on desktop

1. Install Godot **4.8 stable** (standard build, not .NET).
2. Import this folder's `project.godot`, or run `run_project.bat` / `run_project.sh` with `godot` on PATH (or `GODOT_EXE` / `GODOT_BIN` set).
3. Press F5. The title screen appears; click `ROUND 1 · THE FALL OF VALDORIA` or `ROUND 2 · THE IRON FOUNDRY`, or press Enter for Round 1.
4. To preview the touch overlay on desktop, pass the user argument `--touch-ui` after `--`, for example:
   `godot --path . -- --touch-ui` (the executable name depends on your Godot install).

## Tests

Run from this folder with Godot 4.8:

```bash
godot --headless --path . --script res://tests/smoke_test.gd   # 284 gameplay checks
godot --headless --path . --script res://tests/ui_test.gd      # 108 UI / input / persistence checks
GODOT_BIN=/path/to/godot python tools/validate_project.py      # 38 static checks + headless import/parse
```

Latest results on the build machine (29 Dec 2026, Round 2 + app icon build): **smoke 284/284, UI 108/108, static 38/38 (0 errors)**. The headless tests cover everything from the earlier passes (flight, dive kick, every mode's light chain, linked heavy, dash strike, special and ultimate, pose-signature distinctness, guard ward reflection, enemy AI patterns, Colossus phase 2, all five Round 1 waves, touch controls) plus **Round 2**: foundry variant stats, steam-vent cycle and damage, Forge Sentinel and Crimson Sovereign phase thresholds/names/bar colours, their attack cycles and damage, summoned Crimson Guards, supply-cache drops, magnet/collection, `heal`/`restore_energy` clamping, boss defeat add dismissal, all five Round 2 waves, Rune Vault victory, `start_game(1)`, `NEXT`/`stage2`/retry routing, per-round progress persistence and dynamic subtitle-plate sizing for the long Round 2 voice lines. The UI test backs up and restores `user://settings.cfg` and `user://progress.cfg`. The validator also checks the `config/icon` project icon (exists, square PNG) and the Android launcher icon assets, sizes and export-preset references. Details, rendered-frame QA and emulator checks are in [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md).

## Android debug build

The debug APK is at [`build/RiseOfTheIronKing-debug.apk`](build/RiseOfTheIronKing-debug.apk): debug-signed, 59,874,990 bytes, SHA-256 `E8A7795E805CA0F8D10213BF8C1E267B3457F7B3BDFF1E43ABF99D1D8B3DBF8A`, version 0.1.0 (versionCode 1), minSdk 24, targetSdk 36, ABIs arm64-v8a + x86_64. The final **Crimson Iron King Emblem** artwork is the launcher icon (`res/mipmap-anydpi-v26/icon.xml`, adaptive foreground + background, with legacy mipmap fallbacks) and the Android 12+ launch splash icon.

```bash
adb install -r build/RiseOfTheIronKing-debug.apk
```

It was verified on a `Pixel_7` emulator (Android 17 / API 37, x86_64, 1080×2400): install, landscape launch, title / how-to / settings pages, persisted settings (Master 40 %, Music 40 %, Screen Shake off survive a force-stop and relaunch, checked on the 28 Dec build), START GAME, touch joystick walking into wave 1 (STREET PATROL), MODE switch, touch punch/kick combo (COMBO 5 with ROUNDHOUSE KICK on screen), **touch flight** (double-tap JUMP, hold to rise, FLYING tag + RISE button + energy drain, hover after release), **dive kick** (HEAVY in flight: DIVE tag, DIVE KICK callout, landing blast rings), **touch GUARD reflection** on the 29 Dec build (held GUARD shows the WARD badge and guard ring; a Gunner/Drone fire bolt produced the `WARD REFLECT -7` toast, gold shock rings, two gold bolts flying back, score +7 and no health loss while guarding), **all three touch specials** (ARCANE NOVA levitation burst, SEISMIC HAMMERFIST starburst/ground waves, RIFT KICK rift tear and streaks) and the defeat screen with MAIN MENU return (29 Dec guard/special build). On the 29 Dec Round 2 build: the new title menu (`ROUND 1 · THE FALL OF VALDORIA`, `ROUND 2 · THE IRON FOUNDRY`, dual-round progress line, supply hint) rendered on the 20:9 display; tapping ROUND 2 launched Round 2 directly (foundry backdrop, `R2 · THE IRON FOUNDRY | MODE: MYSTIC | SHARDS: 0`, objective `Push into the Iron Foundry`, full opening subtitle in the widened plate); holding the joystick ran into the `SLAG PATROL` wave (Slag Trooper, Iron Trooper and Forge Gunner; the `Slag-troopers…` subtitle, an erupting steam vent, enemy fire, health/ultimate changes) and the pause circle showed `PAUSED · ROUND 2 · THE IRON FOUNDRY` with RESUME / RESTART ROUND / MAIN MENU. On the 29 Dec final app-icon rebuild of the same code, the system App info page showed the supplied Crimson Iron King Emblem in the circular launcher mask, the Android 12+ launch splash showed the same circular emblem, and the title menu still loaded normally. It has **not** been run on a physical phone, audio has **not** been listened to (the emulator ran with `-no-audio`), and no release APK has been produced. The software-GL emulator runs the game at only a few simulated frames per second, so timing-dependent sequences on the emulator need generous sleeps. Build and signing instructions are in [`docs/ANDROID_EXPORT.md`](docs/ANDROID_EXPORT.md).

## Project structure

```text
project.godot           Godot 4.8 project settings (landscape, expand aspect, ETC2/ASTC, app icon)
icon.png                final app icon — 1024×1024 PNG (alpha preserved) converted from Crimson Iron King Emblem.png (window/editor icon)
export_presets.cfg      Android Debug + Android Release presets (including the launcher icon paths)
scenes/main.tscn        main scene (wires game, HUD, audio, background, player)
scripts/
  game.gd               two-round LEVELS table, waves, hazards, supply pickups, summon/defeat routing, progress
  player.gd             player controller, combos, flight, guard ward, heal/restore_energy, pose solver, VFX
  enemy.gd              enemy AI for 11 regular kinds + 3 bosses, phase thresholds, supplies signal, procedural drawing
  background.gd         procedural Valdoria streets (theme 0) and Iron Foundry (theme 1) parallax backdrops
  hud.gd                drawn menus/HUD/touch controls/How To Play/end screens/boss bar and input routing
  audio_manager.gd      music, SFX, voice playback, subtitles, volume/shake settings
assets/audio/           original synthesized music, SFX (incl. phase/supply) and voice WAVs
assets/icon/            Android launcher icons: launcher_192.png (legacy) + adaptive foreground/background 432×432 PNGs
data/                   level and dialogue configuration (level_01.json / level_02.json mirror both wave tables)
tests/                  headless smoke test (284), UI test (108), visual-capture helpers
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

## Stage 2 update — Round 2: The Iron Foundry (29 Dec 2026)

Requested: add the supplied red-skull image as a Round 2 final boss, develop Stage 2, and add HP/energy supplements after surviving a boss phase.

- **Original final boss, not Red Skull:** the reference was used only as high-level inspiration for a "crimson-skulled, black-uniformed mastermind" archetype. Because Red Skull and the Hydra emblem are Marvel IP, the game does not reproduce that character, likeness or symbol. Instead, **The Crimson Sovereign** is an original procedural character: a tall black-uniformed warlord with gold-fringed epaulettes, a crimson-lined greatcoat, a jagged iron crown fused to a stylized crimson skull mask with glowing eyes, a gold **cog-sun** emblem on the chest and a matching cog-sun scepter. No Marvel names, images, emblems, dialogue or assets were added, and no external artwork was imported — the reference image itself is not shipped.
- **Round 2 level:** a second level in `LEVELS` with foundry background theme, four steam-vent hazards, three new foundry enemy variants plus the Crimson Guard, and five waves culminating in the Forge Sentinel and The Crimson Sovereign (see "What is in this build" for the exact numbers).
- **Boss phase design:** Forge Sentinel cycles jet charge / missile volley / ground laser; The Crimson Sovereign cycles fan volley / cog beam / jet rush with phase-dependent patterns, summoning Crimson Guards on phases 2 and 3 (dismissed when the Sovereign dies). Phase thresholds are marked on both the world health bar and the dedicated HUD boss bar, whose title shows `PHASE n/3 · NAME`.
- **Phase-survival supplements:** surviving a boss phase drops a Supply Cache pickup near the hero that restores HP and energy when collected. The drop table, magnet/collection rules and HUD toast/hint are listed above and asserted in the smoke test.
- **Round flow & progress:** both rounds are playable from the title menu; clearing Round 1 opens `NEXT · ROUND 2` (or Enter) on its victory screen; Round 2 victory points to the future Forbidden Archive; retry/restart stays on the current round. Progress adds per-round best/clear keys while keeping the global best score and win count working. Existing guard-ward, reflection, special, flight, combo, enemy and Round 1 balance values are unchanged.
- **New audio:** five original voice lines (Windows SAPI `Microsoft David Desktop` synthesis, no named-actor imitation) and two synthesized SFX (`phase` stinger, `supply` chime), all 22050 Hz mono 16-bit PCM.
- **Tests & docs:** smoke test 190 → **284**, UI test 86 → **108** (including 5 checks for the long Round 2 subtitle plate), validator 28 → **36/36** checks (7 new WAVs + `level_02.json`); 36 desktop stills cover the title menu, foundry opening, foundry play, foundry roster, Forge Sentinel, Supply Cache drop/collection, The Crimson Sovereign phases 1–3 and Round 2 victory; 25 emulator screenshots included 5 from this pass (menu, Round 2 start with the full opening subtitle, Slag Patrol fight with an erupting vent, combat under fire, Round 2 pause). The debug APK was rebuilt and emulator-checked (details in [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md)).
- **Emulator-found fix:** the first on-device Round 2 run showed the long opening voice line clipped to `… Now I sil` because the subtitle plate was a fixed 560 px wide with no fit. `hud.gd` now computes the plate width from the text (`subtitle_width()`, 360–920 px within the screen margin) and shrinks the font with `_draw_centered_fit()` only if it still would not fit; verified on desktop 1280×720 (`desktop_36_foundry_opening.png`) and on the 1600×720 emulator (`emulator_23_round2_start.png`).

## App icon pass (29 Dec 2026)

Requested: use the supplied king-portrait image (`pasted-image-1.png`) as the app icon, then replace it with the final **`Crimson Iron King Emblem.png`**.

- **First pass (portrait, superseded):** the first attached image (1024×1024 JPEG data) was converted to `icon.png` and resized into `assets/icon/` (192 px legacy launcher + 432 px adaptive pair), wired into `project.godot` and both Android presets; the validator gained two icon checks and the APK was rebuilt (59,399,854 bytes, `12557E16…`). This portrait no longer ships.
- **Final artwork (current):** the project owner supplied `Crimson Iron King Emblem.png` (1254×1254 RGBA PNG with transparent corners; `C:\Users\godof\Downloads\Crimson Iron King Emblem.png`) and asked for it to replace the portrait as the final app icon. The same pipeline was re-run from the new source:
  - `icon.png` — 1024×1024 PNG with transparency preserved (the emblem is already circular, so the desktop/window/editor icon has transparent corners).
  - `assets/icon/launcher_192.png` — 192×192 legacy launcher icon, alpha preserved.
  - `assets/icon/adaptive_background_432.png` — 432×432 dark crimson radial glow (linear dark base `#1a0508` → `#070204` with a soft `#600e14` centre glow) shown behind the transparent emblem corners on adaptive-icon launchers.
  - `assets/icon/adaptive_foreground_432.png` — 432×432 transparent layer with the emblem drawn at 300×300 centred (66 px inset), so the emblem and its red halo fill the 288 px visible adaptive-icon circle while the outer 18 dp margins stay clear for parallax.
  - Wiring is unchanged: `application/config/icon="res://icon.png"` in `project.godot`; both presets reference `main_192x192`, `adaptive_foreground_432x432` and `adaptive_background_432x432` (monochrome layer empty). Godot regenerates the legacy `icon.webp` mipmaps, the `res/mipmap-anydpi-v26/icon.xml` adaptive icon and `res/drawable/splash_icon.webp` from these files.
- **Build:** debug APK rebuilt 29 Dec 2026 12:09 — **59,874,990 bytes**, SHA-256 `E8A7795E805CA0F8D10213BF8C1E267B3457F7B3BDFF1E43ABF99D1D8B3DBF8A`. Export log clean (no warnings); `asset icon.png` inside the APK is byte-identical to the project `icon.png`.
- **Verification:** validator **38/38** (project icon declared + square; launcher icons present at expected sizes and referenced), smoke **284/284**, UI **108/108** (no gameplay code changed). On the Pixel 7 emulator, a fresh install of the rebuilt APK (`lastUpdateTime=2026-12-29 12:10:41`) showed the crimson emblem in the circular launcher mask on the system **App info** page, the emblem on the **launch splash**, and the normal title flow; `docs/screenshots/emulator_26_app_icon.png` and `docs/screenshots/emulator_27_splash.png` were refreshed from this build.
- **Provenance:** both icon source images were supplied by the project owner for this purpose; the final emblem is the only bitmap asset shipped. In-game visuals remain procedural. See [`docs/ASSET_CREDITS.md`](docs/ASSET_CREDITS.md).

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

This is a **two-round vertical slice** (Round 1: The Fall of Valdoria, Round 2: The Iron Foundry), not the full five-level game specification. Rounds 3–5 (Forbidden Archive, Celestial Fortress, Final Throne) and their bosses, checkpoints, upgrade forge, persistent collectibles, grading/ranking, cinematics, multi-slot saves and control remapping are not implemented. Round 2's ending names the Forbidden Archive as the next destination, but Round 3 is not yet built. In-game art is procedural placeholder art (the only bitmap asset is the project-owner-supplied app icon), and voice lines are generic synthesized speech (see [`docs/ASSET_CREDITS.md`](docs/ASSET_CREDITS.md)).
