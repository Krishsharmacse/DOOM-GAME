# Test report

Last updated: 29 Dec 2026 (Round 2 — The Iron Foundry build + app icon pass).

The original package shipped with 28 static checks and stated that Godot had never been run and no APK had been built. This report records what was actually executed on this machine for the **current build**, which contains the 27 Dec repair pass, the 28 Dec feature pass (per-move animations, flight, combos, specials/ultimates, stronger enemies), the 29 Dec guard/special pass (fire-reflecting guard ward, longer multi-stage special animations), the 29 Dec **Round 2 pass** (Stage 2 — The Iron Foundry, Forge Sentinel, The Crimson Sovereign, Supply Caches, two-round flow) and the 29 Dec **app icon passes** (the supplied king artwork, then the final **Crimson Iron King Emblem**, as project icon, Android launcher/adaptive icon and Android 12+ splash icon). Screenshots referenced below are in [`screenshots/`](screenshots/).

## Environment used

- Windows host, **Godot 4.8.stable.official.6b1d9928d** (standard console build).
- Microsoft OpenJDK 17.0.19, Android SDK `platforms;android-36`, `build-tools;36.1.0` and `36.0.0`, platform-tools.
- Godot 4.8 export templates (standard, non-C#).
- Emulator: AVD `Pixel_7` (`sdk_gphone16k_x86_64`), **Android 17 / API 37**, 1080×2400 @ 420 dpi, started with `-gpu swiftshader_indirect -no-audio -no-boot-anim -no-snapshot-save`. The activity rotates to landscape on a 2400×1080 surface (`ROTATION_90`), which gives a 1600×720 logical viewport under `expand` aspect at scale 1.5.
- APK under test (rebuilt 29 Dec 2026 12:09, final Crimson Iron King Emblem app icon): `build/RiseOfTheIronKing-debug.apk`, debug-signed with a local debug keystore, **59,874,990 bytes**, SHA-256 `E8A7795E805CA0F8D10213BF8C1E267B3457F7B3BDFF1E43ABF99D1D8B3DBF8A`. Superseded: the first app-icon build with the portrait (59,399,854 bytes, `12557E16…`), the Round 2 build before any icon (55,159,573 bytes, `A70D6E63…`), the first Round 2 build (55,159,573 bytes, `FB3C16F5…`), the guard/special APK (54,949,090 bytes, `42D85D43…`), the 28 Dec APK (54,936,802 bytes, `3AC00E81…`) and the 27 Dec APK (54,875,362 bytes, `633F8FAA…`).

## 1. Static checks + Godot import/parse

Command: `GODOT_BIN=<godot> python tools/validate_project.py`

Result: **38 checks, 0 errors**, including `Godot headless import/parse check passed`.

Breakdown: `project.godot` exists; project icon (`application/config/icon="res://icon.png"`) declared, exists and is a square PNG; Android launcher icon assets (`assets/icon/launcher_192.png`, `adaptive_foreground_432.png`, `adaptive_background_432.png`) exist at the expected sizes and are referenced in `export_presets.cfg`; main scene resource paths resolve; static scan of the 6 scripts (`audio_manager.gd`, `background.gd`, `enemy.gd`, `game.gd`, `hud.gd`, `player.gd`); valid JSON for `data/dialogue.json`, `data/level_01.json`, `data/level_02.json`; 24 WAV validity checks (14 voice lines, 10 SFX including the new `phase.wav` and `supply.wav` plus the 5 new Round 2 voice clips); headless import/parse. (The count rose from 28 to 36 with 7 new WAVs and `level_02.json`, and from 36 to 38 with the two app-icon checks added in the icon pass.)

## 2. Gameplay smoke test (headless)

Command: `godot --headless --path . --script res://tests/smoke_test.gd`

Result: **284 passed, 0 failed.** Covers everything from the earlier passes plus Round 2.

Earlier passes (still passing, 190 checks):

- **Basics:** boots into main menu; start; walking; jump and landing; dash and cooldown.
- **Flight:** first jump press stays a normal jump; pressing jump again in mid-air starts flight and spends energy; holding ascend reaches the ceiling (y ≤ 302); `flying` pose; energy drains and regenerates on the ground; heavy while flying triggers `dive_kick` and lands; the `fly` action lifts off and toggles off; flight ends when energy runs out.
- **Armor chain:** Iron Jab 18 / Gauntlet Cross 20 / Roundhouse Kick 24 kills a 55 HP trooper; full five-link chain on a 540 HP target (Iron Jab 18 / Gauntlet Cross 20 / Roundhouse Kick 24 / Axe Kick 26 / Meteor Fist 40), standalone Titan Haymaker 48, linked Rising Titan Kick 62 after two lights, Blitz Kick 30 on dash + light.
- **Mystic & Arcane:** Mystic ranged chain (Mystic Bolt 22, Twin Bolt 22, Spirit Pulse 30, 14 energy), melee chain and Dragon Kick 38, piercing Arc Beam 60; Arcane four-link chain (12/14/16/22), Rift Breaker 35, linked Cyclone Kick 46, Phase Strike 26.
- **Dive kick, melee guard, reflective guard ward:** dive landing blast 58; Armor shield 20 → 4, Mystic 20 → 10, unguarded 20; held guard with energy blocks a 20-damage enemy bolt (health stays 100, 5 energy spent, 3 ultimate gained, ward flash, bolt becomes hero-team `reflected_bolt` at 12 damage heading back), the reflected bolt hits the shooter for 12 and is consumed (score ≥ 12, +5 ultimate); scaling 20→12, 14→8, 11→7; Mystic deflects charge 2 ultimate; zero energy / lowered guard / unshielded gates.
- **Specials & ultimates:** per-mode animation states, names, multi-stage VFX kinds, timings (Mystic 0.92 s, Armor 0.94 s, Arcane 0.84 s), costs and damage (Armor 30/65, Arcane 20/50, Mystic 25/45); ultimates consume the full meter, grant ≥ 0.7 s wind-up invulnerability, deal 220 in radius; pose-signature checks (≥ 4 distinct poses per move, 3 unique mid-cast poses per special and ultimate).
- **Enemies, pause, waves & end states:** Gunner burst, Reaver spread, Sentinel armour/charge/recover; Ruin Colossus (540 HP) phase 2 at 45 %; pause freezes player and enemies; Round 1 waves trigger at x = 650 / 1350 / 2210 / 3080 / 3790 with counts 3 / 4 / 4 / 3 / 1, titles and exact rosters; beacon at x > 5010 wins, lethal damage loses.

Round 2 pass (94 new checks):

- **Round 2 config & boot:** `start_game(1)` selects Round 2; foundry objective `Push into the Iron Foundry`; Round 2 is the current final round (`has_next_level()` false); background switches to the foundry theme; four steam vents are created; `data/level_02.json` documents the five waves, hazards, bosses, phase supplements and end metadata.
- **Steam vents:** idle → warning → eruption cycle; an erupting vent damages a grounded hero within range for 12; one eruption hits only once; the vent returns to idle.
- **Foundry variants:** Slag Trooper 68 HP, Forge Gunner 100 HP, Magma Reaver 140 HP (airborne, `magma_reaver` kind), Crimson Guard 105 HP (`crimson_guard` kind); distinct shard rewards 13 / 17 / 24 / 16.
- **Forge Sentinel (640 HP):** phase changes at 66 % and 30 %; opens with a telegraphed jet charge (28 dmg), launches at speed and covers ground quickly; second attack telegraphs a missile volley that fires 5 missiles in phase 1 and 7 in phase 3; third attack telegraphs a ground laser, enters its active window and burns a grounded hero for 22. Overpressure at 66 % (faster speed 86 and cooldown 1.5) drops a supply cache holding +28 HP / +40 energy with a supply toast and `PHASE 2/3` HUD title; Meltdown at 30 % (speed 98, cooldown 1.3) drops +32 HP / +45 energy with updated toast/bar colour and final-phase HUD title. Both caches are drawn in by the magnet and collected; they restore 60 HP total and refill energy up to the cap.
- **Heal / energy API:** `heal()` reports 0 at full health, clamps at 100 and reports the amount restored; `restore_energy()` clamps at 100 and reports the amount restored.
- **Ruin Colossus (Round 1) supply:** Colossus phase 2 also drops a cache (+25 HP / +35 energy) and collecting it restores both stats.
- **The Crimson Sovereign (860 HP):** phase changes at 70 % and 36 %; crimson identity, 160-shard boss reward and phase-1 bar colour; opens with a telegraphed 5-bolt fan (5 bolts phase 1, 7 bolts phase 2); second attack telegraphs a cog beam, enters its active window and burns a grounded hero for 28; third attack telegraphs a jet rush, launches and closes distance rapidly. Sovereign's Command at 70 % (speed 110, cooldown 1.3) drops +30 HP / +45 energy, summons **two crimson guards**, shows the supply toast and updates HUD title/bar; Final Decree at 36 % (speed 128, cooldown 1.05) drops +35 HP / +55 energy, summons a **third crimson guard**, and updates toast, HUD title and bar.
- **Boss defeat cleanup:** enemy bolts are in flight before the Sovereign dies; defeating it sets the Rune Vault objective, dismisses the summoned guards while keeping non-summoned enemies, fizzles remaining enemy bolts, and leaves Stage 2 active until the Rune Vault is reached. Both Sovereign caches are collected after the fight (65 HP total, energy up to the cap).
- **Round 2 waves & victory:** wave 1 `SLAG PATROL` at x = 650 (Trooper, Slag Trooper, Forge Gunner); wave 2 `MOLTEN SKIES` at x = 1350 (Drone, Reaver, Magma Reaver, Slag Trooper); wave 3 `FOUNDRY GUARD` at x = 2210 (Bulwark, Forge Gunner, Obsidian Guard, Slag Trooper); wave 4 `THE FORGE SENTINEL` (single boss at the foundry arena 3100, objective set, defeating it advances the objective without ending the round); wave 5 `THE CRIMSON SOVEREIGN` (single boss at the Rune Vault approach 4100, final objective set); defeating both bosses sets the Rune Vault objective while play continues; reaching x > 5010 wins Round 2 and records its best score; Round 1 records stay untouched; Round 2 best score, clear flag and global best persist to `progress.cfg` and reload from disk; lethal damage in Round 2 enters the Foundry defeat state.

## 3. UI / input / persistence test (headless)

Command: `godot --headless --path . --script res://tests/ui_test.gd`

Result: **108 passed, 0 failed.** Synthetic mouse, touch and key events are pushed through the game viewport.

Earlier passes (still passing):

- Viewport keeps 1280 logical width; How to Play → BACK; Settings page; mouse clicks on buttons.
- MUSIC slider click at 25 % updates the stored percentage, bus dB and mute state; dragging to 0 % mutes; SFX slider drag updates live; values written to `user://settings.cfg`.
- Screen-shake toggle flips the setting; camera offset moves with shake enabled and stays zero when disabled.
- Pause circle, RESUME / restart / MAIN MENU pause buttons; Enter on subpages goes back instead of starting; Back request on subpages returns to main page without quitting; Back pauses while playing and resumes while paused; Esc, P, R and M bindings.
- Touch joystick axes and release; touch HIT (18 dmg), HEAVY (48 dmg), MODE cycle with cooldown, DASH with cooldown, JUMP, GUARD shield reduction and **touch guard reflection** (enemy bolt reflected while GUARD is held, `reflected_bolt` 12 dmg, health unchanged by the bolt; release drops the shield); ULT fires, consumes the meter and grants wind-up invulnerability; touch SPECIAL in all three modes (state, damage, energy); touch flight (double-tap JUMP → RISE, ascend to ceiling, hover, dive kick → DIVE → landing → JUMP).
- Victory/defeat buttons, progress save/reload, lethal damage defeat, enemies freeze on the defeat screen, MAIN MENU return; backups and restoration of `user://settings.cfg` and `user://progress.cfg`.

Round 2 pass (22 new checks):

- **Title menu:** main menu exposes a `ROUND 2 · THE IRON FOUNDRY` button (`stage2`); clicking it starts Round 2 with four vents and the foundry objective; the background switches to the foundry theme; returning to the title from Round 2 resets to Round 1 and clears entities.
- **Round 1 victory → Round 2:** victory keeps Round 2 available; the end screen offers `next`, `retry` and `menu`; **Enter** on Round 1 victory starts Round 2; Round 1 victory persists `level_1_best` / `level_1_cleared`.
- **Round 2 victory:** `complete_level()` enters its own victory state; end screen offers replay and menu but no `next`; persists both rounds' best scores and clear flags; both rounds' records reload from disk and the progress summary shows Round 2 cleared; PLAY AGAIN restarts the Iron Foundry; clicking `next` on Round 1 victory starts Round 2.
- **Round 2 defeat & pause:** defeat in Round 2 uses the Foundry defeat objective; MAIN MENU from a Round 2 defeat returns to the title and resets to Round 1; `RESTART ROUND` on a paused Round 2 run restarts the Iron Foundry (not Round 1).
- **Long voice-line subtitles:** a long Round 2 subtitle (`The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces.`) widens its plate on a 1600-wide viewport so the full line fits without shrinking; it also fits at 1280×720; a short line keeps the compact 360-px plate; on a narrow 420-wide viewport the plate clamps to the screen margin and relies on font shrinking; the long line survives `show_subtitle()` intact.

Note: under `stretch/aspect="expand"` the headless 64×64 window expands to a 1280×1280 logical viewport, so tests adapt to the live viewport size instead of assuming 1280×720.

## 4. Visual QA — rendered frames

`tests/capture_ui.tscn` (`tests/capture_ui.gd`, excluded from the APK export) rendered every screen and move through Godot's movie writer at 1280×720, 60 fps. Curated stills are in `screenshots/desktop_*.png` (36 images). All 26 earlier stills were re-captured for the Round 2 build because the in-game HUD subtitle line now shows the round tag (`R1 · THE FALL OF VALDORIA | …`), the boss bar became a multi-boss bar with phase labels, ticks and the `SURVIVE A PHASE · SUPPLY CACHE: HP + ENERGY` caption, the pause/end screens changed to round-aware buttons, and the subtitle plate now sizes to its text. Ten stills are new (27–36):

| File | Content |
|---|---|
| `desktop_01_menu.png` | Title menu with `ROUND 1 · THE FALL OF VALDORIA` and warm-styled `ROUND 2 · THE IRON FOUNDRY` buttons, dual-round progress line (`ROUND 1 … · ROUND 2 … · WINS …`), supply-cache hint, keyboard legend and offline note |
| `desktop_02_howto.png` | How To Play page including the `ROUND 2: The Iron Foundry adds steam-vent hazards, foundry troops, the Forge Sentinel and The Crimson Sovereign` and supply-cache lines — all text fits, BACK visible |
| `desktop_03_settings.png` | Settings page with four sliders and screen-shake toggle |
| `desktop_04_gameplay_keyboard.png` | Round 1 Armor gameplay: Roundhouse Kick connecting for combo 6, move callout, round-tagged HUD subtitle |
| `desktop_05_pause.png` | Pause overlay: `ROUND 1 · THE FALL OF VALDORIA`, RESUME / RESTART ROUND / MAIN MENU |
| `desktop_06_touch_overlay.png` | Touch overlay: CELESTIAL CATACLYSM cast, combo 10, compact subtitle plate (`By arcane fire!`), RISE/DIVE-capable touch buttons |
| `desktop_07_victory.png` | Round 1 victory: `VALDORIA ENDURES`, summary stats, `NEXT · ROUND 2 — THE IRON FOUNDRY` primary button, `REPLAY ROUND 1`, `MAIN MENU`, Enter helper |
| `desktop_08_defeat.png` | Round 1 defeat: `THE CITY HAS FALLEN`, `RETRY ROUND`, `MAIN MENU` |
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
| `desktop_22_roster.png` | Round 1 hero plus the eight Round 1 enemy kinds and the Ruin Colossus, with the new HUD boss bar (`RUIN COLOSSUS · PHASE 1/2 · STONE TYRANT`, phase tick and supply caption) |
| `desktop_23_telegraphs.png` | Enemy telegraphs: Gunner burst cone and Reaver spread cones |
| `desktop_24_boss_phase2.png` | Ruin Colossus phase 2: `PHASE 2/2 · UNBOUND FURY`, red bar, `PHASE 2: UNBOUND FURY — SUPPLY DROP` toast and the Supply Cache already resting beside the hero |
| `desktop_25_shield_reflect.png` | Armor guard ward: `WARD REFLECT -12` toast, gold deflect rings, returned gold bolt, red incoming bolt, `WARD` badge and gold energy bar |
| `desktop_26_shield_reflect_touch.png` | Same reflection moment with the touch overlay: GUARD pressed and highlighted |
| `desktop_27_foundry_gameplay.png` | **New.** Round 2 gameplay: foundry backdrop, erupting steam vent, Slag Trooper / Forge Gunner / Crimson Guard / airborne Magma Reaver, a Supply Cache on the floor, the `SUPPLY CACHE DROP · MOVE CLOSE TO COLLECT HP + ENERGY · 18s` hint bar and `R2 · THE IRON FOUNDRY` HUD |
| `desktop_28_foundry_roster.png` | **New.** Foundry line-up: hero, Slag Trooper, Forge Gunner, Crimson Guard, Magma Reaver, Forge Sentinel and The Crimson Sovereign (crimson skull mask, iron crown, gold epaulettes, black coat, cog-sun emblem and scepter), with the Forge Sentinel HUD bar (`PHASE 1/3 · COLD FURNACE`) |
| `desktop_29_forge_sentinel.png` | **New.** Forge Sentinel phase 2: `PHASE 2/3 · OVERPRESSURE` bar and toast, telegraphed horizontal ground laser, Supply Cache beside the hero, warning vent |
| `desktop_30_supply_cache.png` | **New.** Supply Cache resting on the foundry floor (green cross + blue bolt icon, pulsing ring): hero at 64 HP / 42 energy, hint bar at the top, enemies waiting |
| `desktop_31_supply_collected.png` | **New.** The same scene after the cache is pulled in: toast `SUPPLY CACHE · +30 HP +45 ENERGY`, health bar and energy bar visibly raised |
| `desktop_32_crimson_phase1.png` | **New.** The Crimson Sovereign, phase 1: `PHASE 1/3 · CRIMSON COURT`, 860 HP bar, five fan-bolt telegraph lines radiating from the cog-sun scepter |
| `desktop_33_crimson_phase2.png` | **New.** Phase 2: `PHASE 2/3 · SOVEREIGN'S COMMAND` bar and toast, 7-bolt fan telegraph, two summoned Crimson Guards flanking the boss, Supply Cache on the floor |
| `desktop_34_crimson_phase3.png` | **New.** Phase 3: `PHASE 3/3 · FINAL DECREE` (gold bar), rush telegraph marks, three Crimson Guards, Supply Cache on the floor |
| `desktop_35_victory_round2.png` | **New.** Round 2 victory: `THE FOUNDRY FALLS`, `The Crimson Sovereign is cast down. The white-hot Rune-Key is claimed.`, `PHASE SUPPLIES 4/4 collected · +125 HP · +185 ENERGY`, `The Forbidden Archive awaits — Round 3 is not yet forged.`, `PLAY AGAIN` / `MAIN MENU` |
| `desktop_36_foundry_opening.png` | **New.** Round 2 opening voice line shown in full across the widened subtitle plate: `The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces.` |

Capture notes: these frames are a scripted visual QA scene, not live play. Stationary targets are spawned with `attack_timer = 999` / `speed = 0` and static line-ups with `set_process(false)` so poses can be inspected; bosses are frozen in their telegraph wind-up with an explicit phase/health value (`forge_sentinel` phase 2 at 404 HP, `crimson_sovereign` phases 1/2/3 at 860/520/250 HP) and toasts are triggered through `hud.show_toast()`. Damage numbers, costs, timers and state transitions are asserted by the headless tests above, not read from the pictures.

Round 2 capture notes: `foundry_gameplay` (frame 18) freezes vent 0 in its eruption state; `supply_cache` (60 frames) shows the cache resting at frame 12 and collected by frame 32 (hero starts at 64 HP / 42 energy, cache holds +30 HP / +45 energy, hint bar and collection toast are live HUD output, not scripted text); `forge_sentinel` (frame 10) and `crimson_phase1/2/3` (frame 10) freeze the bosses mid-telegraph. `victory_round2` fills the summary with sample values (score 21,450; 4/4 supplies; +125 HP; +185 energy) and calls `complete_level()`. All captured frames were inspected; no capture run logged draw/script errors (only the usual Godot exit-time ObjectDB/resource notices).

## 5. Android emulator verification (final debug APK, 29 Dec 2026)

Installed with `adb install -r build/RiseOfTheIronKing-debug.apk` (incremental/streamed install succeeded), launched via `monkey`; foreground activity `com.fanproject.riseoftheironking/com.godot.game.GodotAppLauncher` on the rotated landscape surface (2400×1080, logical 1600×720). Confirmed by `adb` dumps and `screencap` pulls (`screenshots/emulator_*.png`, 27 images: `emulator_26` and `27` are new on the 29 Dec app-icon builds and were refreshed for the final Crimson Iron King Emblem build; `emulator_01`, `02` and `22`–`25` are new on the Round 2 build; `emulator_03`–`21` are retained from the 28 Dec and guard/special 29 Dec builds for checks that did not change in these passes):

| Check | Result | Evidence |
|---|---|---|
| **App icon (system App info, final-emblem APK)** | Reinstalled the rebuilt final-emblem APK (`lastUpdateTime=2026-12-29 12:10:41`) and opened the system App info page for `com.fanproject.riseoftheironking`: the supplied **Crimson Iron King Emblem** (crowned king, sword and “RI” monogram in a red-rimmed circle) is shown in the circular launcher mask with the label `Rise of the Iron King`; app label is unchanged | `emulator_26_app_icon.png` (refreshed) |
| **Launch splash + title still working (final-emblem APK)** | `am start -n com.fanproject.riseoftheironking/com.godot.game.GodotAppLauncher` showed the Crimson Iron King Emblem as the circular Android 12+ splash icon on the 1080×2400 pre-rotation surface; the game then opened to the normal two-round title menu in 2400×1080 landscape (`ROUND 1 · THE FALL OF VALDORIA`, `ROUND 2 · THE IRON FOUNDRY`, both best scores 0, WINS 0). Gameplay code, tests and assets other than icons are unchanged from the Round 2 build | `emulator_27_splash.png` (refreshed), `_tooling` emulator title capture, `emulator_01_menu.png` |
| APK manifest / signature | package `com.fanproject.riseoftheironking`, versionName 0.1.0, versionCode 1, minSdk 24, targetSdk 36, ABIs arm64-v8a + x86_64, `screenOrientation=0` (landscape), signed with the Android Debug certificate (v2 and v3 schemes valid) — checked on the final-emblem APK (`E8A7795E…`); `application-icon-160/240/320/480/640/65534` and `application: icon=…` all point to `res/mipmap-anydpi-v26/icon.xml` (adaptive-icon with background + foreground drawables; 24 legacy `res/mipmap-*/icon.webp` files and `res/drawable/splash_icon.webp` are packed; APK `assets/icon.png` is byte-identical to project `icon.png`) | `aapt2 dump badging/xmltree`, `apksigner verify`, zip check |
| Round 2 title menu | Fresh install, zero progress: landscape title fills the 2400×1080 surface with `ROUND 1 · THE FALL OF VALDORIA`, `ROUND 2 · THE IRON FOUNDRY`, HOW TO PLAY, SETTINGS, `ROUND 1 BEST 0 · ROUND 2 BEST 0 · WINS 0`, `Survive a boss phase and a SUPPLY CACHE drops: move close to restore HP and ENERGY.` | `emulator_01_menu.png` |
| How to Play page | Tap opens the refreshed page including the guard rules and the two Round 2 lines (`ROUND 2: The Iron Foundry adds steam-vent hazards, foundry troops, the Forge Sentinel and The Crimson Sovereign.` / `Survive a boss phase for a SUPPLY CACHE: collect it to restore HP and ENERGY. Both rounds are on the title menu.`) — all text fits at 20:9, BACK visible and returns to the title | `emulator_02_howto.png` (new) |
| **ROUND 2 starts directly from the menu** | Tapping `ROUND 2 · THE IRON FOUNDRY` (physical 1200, 509) started Round 2 with no intermediate screens: foundry backdrop (gears, chains, crucibles, glowing openings), HUD subtitle `R2 · THE IRON FOUNDRY \| MODE: MYSTIC \| SHARDS: 0`, objective `Push into the Iron Foundry`, hero (`IRON REGENT` 100 / 100) at the left, touch joystick + eight action buttons, and the full opening voice subtitle `The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces.` in the widened subtitle plate | `emulator_22_round2_start.png` (new) |
| **Round 2 wave 1 — SLAG PATROL with live vent hazard** | Holding the joystick right ran the hero into the first Round 2 trigger: the wave banner `SLAG PATROL` appeared, the objective changed to `Clear the enemy patrol`, an Iron Trooper, a Slag Trooper and a Forge Gunner engaged, the Forge Gunner telegraphed and fired, the subtitle `Slag-troopers. The Foundry turns its workers into weapons.` showed in full, and a steam vent erupted in a bright orange column beside the Gunner while the hero attacked | `emulator_23_round2_slag_patrol.png` (new) |
| **Round 2 combat under fire** | Continuing right past the patrol: health dropped slightly from enemy fire, the ULTIMATE bar gained a sliver, enemy bolts were in flight, the Gunner aimed with its orange telegraph circle, and the subtitle was fading out | `emulator_24_round2_combat.png` (new) |
| **Round 2 pause overlay** | Tapping the pause circle (physical 2337, 192) opened `PAUSED · ROUND 2 · THE IRON FOUNDRY` with `RESUME`, `RESTART ROUND`, `MAIN MENU` and the helper `ESC / Back resumes · R restarts · M returns to title` | `emulator_25_round2_pause.png` (new) |
| Settings apply and persist (28 Dec build) | Dragged MASTER VOLUME to 40 %, tapped SCREEN SHAKE to OFF; `run-as … cat files/settings.cfg` showed `Master=0.4`, `Music=0.4`, `screen_shake_enabled=false`; survived `am force-stop` and relaunch. Not repeated on the Round 2 build; settings code and UI did not change and the headless UI test still passes | `emulator_03_settings_persisted.png` |
| START GAME / touch MODE / joystick / combos (28 Dec build) | START GAME, MODE switch, joystick run into wave 1 (`STREET PATROL`), spaced HIT taps chaining to `ROUNDHOUSE KICK` (COMBO 5, SCORE 318) | `emulator_04_gameplay_start.png` – `emulator_07_combat_combo.png` |
| Pause / Back behaviour (28 Dec build) | Pause circle, Back pauses in play and resumes, Back on title subpages returns to the title | `emulator_08_pause_touch.png` – `emulator_11_resumed_after_back.png` |
| Touch flight and dive kick (28 Dec build) | Double-tap JUMP starts flight (`FLYING`, `RISE`, energy drain, sigil ring), release hovers; HEAVY in flight shows `DIVE` / `DIVE KICK` and lands with a blast | `emulator_12_flight_touch.png` – `emulator_15_dive_land.png` |
| Touch GUARD ward and fire reflection (guard/special build) | Held GUARD showed the `WARD` badge and ward ring; Gunner/Drone bolts produced `WARD REFLECT -7`, gold rings, two returned bolts, score +7, no health loss while guarding | `emulator_16_guard_ward.png`, `emulator_17_shield_reflect.png` |
| Touch specials (guard/special build) | Mystic `ARCANE NOVA`, Armor `SEISMIC HAMMERFIST`, Arcane `RIFT KICK` multi-stage casts from a fresh START GAME | `emulator_18_special_mystic.png` – `emulator_20_special_arcane.png` |
| Live-combat special + defeat screen (guard/special build) | Armor SPEC cleared two troopers (score 235, shards 20, felled 2); later defeat showed `THE CITY HAS FALLEN` and MAIN MENU returned to the title | `emulator_21_defeat.png` |

Notes on emulator timing: the software-GL emulator renders the game at only a few simulated frames per second, so game time advances much slower than wall time. On the Round 2 build, the app took ~25–30 s after `monkey` to reach the rendered title on the cold-booted emulator; the opening subtitle (6.3 s of game time) was still on screen 12 s wall-clock after the ROUND 2 tap; the run into wave 1 used `adb shell input motionevent DOWN 183 908` + `MOVE 330 908` held for ~30 s (`UP 330 908`) with screenshots pulled every ~7 s. The AVD does not persist installs across shutdown when started with `-no-snapshot-save`, so the final APK was reinstalled before the 01/02 captures and the install timestamp was confirmed with `dumpsys package` (`lastUpdateTime=2026-12-29 10:41:42`); on the final-emblem rebuild the install timestamp was `2026-12-29 12:10:41`, App info was opened with `am start -a android.settings.APPLICATION_DETAILS_SETTINGS -d package:com.fanproject.riseoftheironking`, and because the software-GL cold launch was too slow for a `monkey` screencap to land on the splash, the app was restarted with `am start -n …/GodotAppLauncher` and the splash frame pulled 2 s later (the 1080×2400 pre-rotation surface) and the title 22 s after that. These are emulator-performance quirks, not game behaviour.

Crash / script log check: `logcat` on the Round 2 build and the app-icon build showed no GDScript errors, script warnings, crashes or ANRs for the app process (the process stayed alive through the menu, How to Play, Round 2 start, wave 1 fight and pause checks, and through the App info, splash and title checks on the icon build). As with previous builds, `logcat` contains Godot engine noise from the software GL driver at startup:

```text
WARNING: Failed to load cached shader, recompiling.
ERROR: SceneShaderGLES3: Program linking failed:
   at: _display_error_with_code (drivers/gles3/shader_gles3.cpp:275)
ERROR: Method/function failed.
WARNING: shader failed to compile, unable to bind shader.
```

Every captured 2D frame rendered correctly despite these messages. They appear to come from SwiftShader's fragment uniform limit and were already present on earlier builds; they should be re-checked on real-device GPUs.

## Defects found and fixed during the passes

First pass (27 Dec 2026):

- GDScript indentation error in `game.gd` (`_on_player_area_attack`) blocked parsing; untyped `spawn_x` inference and `spawn_enemy` return type fixed.
- Malformed `Rect2` and off-center text in the original HUD; HUD rewritten to draw all menus, HUD and touch controls.
- Projectiles could not hit hovering drones (hit radius fix); area blasts now hit airborne enemies; light-hit knockback reduced so combos connect.
- Pause did not freeze enemies; pause, victory and defeat now freeze them.
- `project.godot`: missing ETC2/ASTC import setting broke Android export; orientation defaulted to portrait/letterboxed (fixed to landscape); switched to `expand` aspect so 20:9 phones fill the screen; disabled mouse/touch emulation.
- Android Back exited the app from title subpages; subpages now consume Back and return to the title.
- Added persistence (`user://settings.cfg`, `user://progress.cfg`), drawn menus/touch controls and the audio manager rebuild.

Feature pass (28 Dec 2026):

- `_heavy_attack()` reset the light-chain counter in a way that prevented linked heavy enders and shared one branch; the reset was moved into the standalone-heavy branches.
- The How To Play page overflowed/clipped; rewritten with short lines and a `_draw_centered_fit()` helper.
- Gunner/Reaver telegraph cones were drawn far too large; burst/spread cones are now clamped to 64–130 px.
- Touch HEAVY while flying and the JUMP button's RISE/DIVE labels are unified through `hud.action_button_label()`; the flight hold is cleared on release and when flight ends.
- Combat routing was extended for flying targets and projectiles carry an aim offset so Gunner/Reaver shots converge on the hero.
- `data/level_01.json` wave list was synchronised with `game.gd`'s wave table.

Guard / special pass (29 Dec 2026):

- A duplicate local `flash` variable in `player.gd` `_draw()` (with the new ward flash) was a GDScript parse error; renamed to `ward_flash`.
- HUD hint/how-to lines were reworded for the reflection rule without overflowing the panel.
- The ward's deflection rings and flash are clamped to `shield_flash / SHIELD_FLASH_TIME`; the ward dims to 30 % opacity at zero energy.
- Special animation timings were lengthened (`0.92 / 0.94 / 0.84 s`, lock timers `0.28 / 0.30 / 0.26 s`); the smoke test's animation-duration and pose-signature checks were updated to match.
- A stale reference to an unused `SHIELD_WARD_RADIUS` constant was dropped.

Round 2 pass (29 Dec 2026), found while implementing and testing:

- **Subtitle clipping on the emulator:** the first on-device Round 2 run showed the opening voice line cut off at `… Now I sil`, because subtitles were drawn in a fixed 560-px plate at a fixed size with no fit. `hud.gd` now has `subtitle_width(screen_w, text)` (natural text width + 64 px, clamped to 360 px minimum and `min(screen_w − 48, 920)` maximum) and draws the line through `_draw_centered_fit()`, which shrinks the font only when the plate still cannot hold it. Verified by 5 new UI-test checks, the 1280×720 still `desktop_36_foundry_opening.png` and the 1600×720 emulator capture `emulator_22_round2_start.png`.
- **HUD boss bar was hard-wired to the Ruin Colossus:** it now reads the active boss's display name/colour/thresholds via `boss_display_name()`, `boss_bar_color()`, `phase_thresholds()`, `hud_title()`, draws threshold ticks and the `SURVIVE A PHASE · SUPPLY CACHE` caption, and shows a round tag in the objective subtitle (`R%d · title | MODE | SHARDS`).
- **Foundry wave-4 spawn position:** the Forge Sentinel wave spawns at its configured `spawn_x` 3100, but the boss's first approach step moves it left before a test can sample it; the smoke test asserts `spawn_x == 3100` and samples `3050 < boss_x <= 3100`. (Crimson Sovereign spawns at 4100 and is checked exactly.)
- **Typed progress arrays:** `best_scores` / `cleared` typed arrays cannot be reassigned from plain array literals in GDScript; the loader mutates them by index.
- **Round-aware UI copy:** the end screens, pause overlay, main menu, How To Play, objective subtitle and progress summary were rebuilt for two rounds (`NEXT · ROUND 2 — THE IRON FOUNDRY`, `REPLAY ROUND 1` / `PLAY AGAIN`, `RETRY ROUND`, `RESTART ROUND`), and `_handle_menu_press()` gained the `stage2` command; the UI test covers each path.
- **Docs-screenshot `.import` files:** running the validator's headless import writes `docs/screenshots/*.import`; those are deleted before staging so only real assets carry `.import` files.

App icon pass (29 Dec 2026):

- **Default Godot icon:** `project.godot` had no `config/icon` and both Android presets left every `launcher_icons/*` field empty, so the APK carried Godot's default icon and every export logged `No project icon specified`. The supplied artwork was converted to `icon.png` and `assets/icon/*` (192 px legacy + 432 px adaptive foreground/background), wired into `project.godot` and both presets, checked by two new validator checks, and re-exported (clean export log, no warnings). The first portrait artwork was then replaced with the final **Crimson Iron King Emblem** (1254×1254 RGBA PNG with transparent corners): `icon.png` (1024×1024, alpha preserved), `launcher_192.png`, `adaptive_foreground_432.png` (emblem at 300×300 centred on transparent 432×432) and a dark crimson radial-glow `adaptive_background_432.png`; validator **38/38**, smoke **284/284**, UI **108/108**, and the APK was re-exported (59,874,990 bytes, `E8A7795E…`) and verified on the emulator. No gameplay defects were found in these passes.

## Not verified / limitations

- **No physical Android device** was available; all device testing was on the x86_64 emulator with software GL. The `arm64-v8a` device path has not been run.
- **Audio was not heard.** The emulator ran with `-no-audio`. Tests verify bus routing, volume/mute math, persistence and WAV validity, not audible output or voice quality. The five new Round 2 voice lines and two new SFX have not been listened to by a human in the session; their WAV format (22050 Hz mono 16-bit PCM) and durations are validated by the static script.
- **No complete manual playthrough on the emulator.** Round 2 on-device checks cover the title menu, How to Play, starting Round 2 from the menu, the opening subtitle, running into and fighting wave 1 (`SLAG PATROL`) with a live steam-vent eruption, and the Round 2 pause overlay. Waves 2–5, the Forge Sentinel and Crimson Sovereign fights, phase transitions, Supply Cache drops/collection, Round 1's `NEXT` flow, end screens, victory states and Round 2 persistence were **not** reached by hand on the emulator; they are covered by the 284 headless gameplay checks, 108 UI checks and 36 rendered stills. The Round 1 emulator evidence (settings persistence, combos, flight, dive, guard reflection, specials, defeat screen) is retained from the 28 Dec and guard/special 29 Dec builds.
- **Boss balance and feel are untested by human play.** Forge Sentinel (640 HP) and The Crimson Sovereign (860 HP) thresholds, damage, speeds and Supply Cache amounts are chosen from the Round 1 Colossus values and asserted by tests; clear time, difficulty and game feel on real hardware were not judged. On the software-GL emulator the frame rate is only a few simulated frames per second, so real-time feel, combo timing and input latency could not be judged there either.
- **Emulator startup and shader noise.** Startup on the software-GL emulator takes roughly 20–30 s to the rendered title and `logcat` shows the SwiftShader `SceneShaderGLES3` program-link messages listed above; both need re-checking on physical hardware.
- **Release build not produced.** Only the debug-signed APK exists. The `Android Release` preset is present but untested and has no distribution keystore.
- **Performance, memory, battery and startup time** were not profiled.
- **No internet blueprint was retrieved** in any pass; all code, in-game art and sounds are original procedural work in this repository (the only bitmap asset is the project-owner-supplied app icon; see `ASSET_CREDITS.md`).
- Rounds 3–5 and the other roadmap items are not implemented (see `LEVEL_ROADMAP.md`).
