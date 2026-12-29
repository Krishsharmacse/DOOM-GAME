# Controls

## Keyboard

- Move: `A` / `D` or Left / Right arrows
- Run: hold `Shift` while moving
- Jump: `Space`
- **Start / stop flight:** press `Space` **again while in mid-air** to lift off, or press `F` on the ground or in the air to toggle flight on/off
- **While flying:** hold `Space` or `W` to rise, hold `S` or `Ctrl` to sink, release to hover; `F` lands; pressing `Space` again while flying does not cancel flight (it only ascends)
- **Dive kick:** `K` (Heavy) while flying — drops diagonally forward and ends in a landing blast
- Light attack: `J` (tap repeatedly to continue the mode's light combo chain)
- Heavy attack: `K` (after two or more light hits it links into the mode's combo ender; otherwise it is the standalone heavy)
- Dash: `L` (press `J` during the opening dash window for the mode's dash strike)
- Guard / shield: hold `I` — absorbs melee/contact hits and **reflects enemy fire bolts back at 60 % damage** (see [Guard ward and reflection](#guard-ward-and-reflection))
- Special: `U` (needs energy)
- Switch combat mode: `Q` or `Tab`
- Ultimate: `O` (needs a full 100-point meter and 20 energy)
- Pause / resume: `Esc` or `P`
- Restart the current round while paused: `R`
- Return to title while paused: `M`
- Title screens: `Enter` starts **Round 1** on the main page; on **How to Play** or **Settings** it returns to the title. On the Round 1 victory screen `Enter` starts **Round 2** (`NEXT`); on the Round 2 victory screen or any defeat screen `Enter` plays the current round again. Both rounds can also be started directly from the title menu buttons.

## Mouse

- Click the buttons on the title (`ROUND 1 · THE FALL OF VALDORIA`, `ROUND 2 · THE IRON FOUNDRY`, `HOW TO PLAY`, `SETTINGS`), pause, victory (`NEXT · ROUND 2`, `REPLAY ROUND 1`/`PLAY AGAIN`, `MAIN MENU`) and defeat screens.
- In **Settings**, click or drag the MASTER VOLUME, MUSIC, SOUND EFFECTS and VOICE & DIALOGUE sliders; click the SCREEN SHAKE toggle.
- Click the round pause icon at the top-right during play.

## Touch

- Left thumb: virtual joystick in the bottom-left corner. Push it to the edge to run. Movement is horizontal.
- Right-side buttons: **HIT** (light attack), **HEAVY**, **JUMP**, **DASH**, **GUARD** (hold — blocks melee and reflects fire bolts), **SPEC**, **MODE**, **ULT** (active, with a charge ring, when the ultimate meter is full).
- **Flight:** tap **JUMP**, then tap it again before landing. The button relabels to **RISE** and gains a pulsing ring; keep holding **RISE** to climb, release to hover. Tap or hold **RISE** again while flying only ascends — it does not cancel flight. Tap **HEAVY** to dive kick; the button reads **DIVE** during the dive. Touch has no dedicated descend button (use `S`/`Ctrl` only on keyboard).
- **Dash strike:** tap **DASH** then **HIT** immediately.
- Top-right pause circle pauses and resumes.
- Menus: tap buttons; drag sliders in Settings; tap the SCREEN SHAKE toggle and BACK.
- Touches are tracked by finger ID, so the joystick, a held GUARD and another action button can be used simultaneously.

## Android Back

- On **How to Play** or **Settings**: returns to the title screen.
- During play: pauses the game.
- While paused: resumes the game.
- On the main title page: exits the app.

## Flight rules

- Starting flight costs **6 energy**; flying drains **11 energy per second**. Energy regenerates only while not flying.
- Flight speed is 225 (faster than walking, slower than running). The hero cannot fly above the upper screen limit (y = 300; ground is y = 560).
- Flight ends when: the hero lands, energy reaches zero (the hero falls), the hero is hit by an unguarded attack, `F` is pressed on the keyboard, or a dive kick is started.
- Keyboard `F` toggles flight on/off from the ground or air; on touch there is no toggle-off button — flight ends by landing, diving, energy drain or taking an unguarded hit.
- While flying, the HUD status plate shows **FLYING** in the current mode's colour (or **DIVE** during a dive kick).
- All three modes can fly. Mystic's ranged bolts can be fired while flying; melee attacks only connect with enemies within about 175 px vertically, so strikes from high altitude will miss grounded enemies.

## Guard ward and reflection

- **Raising the ward:** hold `I` on keyboard or hold **GUARD** on touch while the hero has energy. The HUD shows a **WARD** badge beside the health bar (hidden while flying or diving, when the FLYING/DIVE tag occupies that spot) and tints the energy bar with the current mode colour while the ward is up and has energy.
- **Energy cost / failure:** every blocked hit (melee or fire bolt) costs **5 energy**. At **0 energy** the ward dims, cannot block and does not flash; incoming fire bolts pass through and deal full damage. The ward also drops when guard is released.
- **Melee / contact hits:** Armor absorbs **80 %** (takes 20 %, e.g. 20 → 4); Mystic and Arcane absorb **50 %** (e.g. 20 → 10). Each blocked hit spawns the ward flash and charges ultimate in Armor (+3) — this part is unchanged from the earlier pass.
- **Enemy fire bolts:** while the ward is raised and has energy, any enemy projectile that reaches the hero's chest radius is blocked and thrown back:
  - The deflect costs **5 energy**, flashes the ward with gold rings and adds ultimate (+3 in Armor, +2 in Mystic/Arcane). A `WARD REFLECT -N` toast shows the reflected damage.
  - The returned bolt becomes a **golden ringed hero bolt** (`reflected_bolt`): it flies straight back along the incoming bolt's aim at `max(360, incoming speed × 1.18)` px/s for up to 2.4 s, does not pierce, and strikes the first enemy in its path.
  - Reflected damage is **60 % of the original bolt**, rounded to the nearest integer with a minimum of 1 — always less than the incoming hit: Gunner burst (11) → 7, Drone shot (12) → 7, Reaver spread (13) → 8, Ruin Colossus phase-2 fan (14) → 8; a hypothetical 20-damage bolt → 12, 14 → 8.
  - A reflected bolt that hits deals its reduced damage, adds score equal to that damage, grants **+5 ultimate** and an impact burst, then is consumed. Reflected bolts are hero-team and cannot be reflected again.
  - Guard reach toward bolts is **46 px** while guarding (instead of the normal 38 px chest radius), so raising the ward catches bolts slightly earlier.
- **Guard is independent of attacks:** starting a special or ultimate does not lower the ward; if you keep holding `I` / **GUARD** (or hold GUARD with one finger and tap SPEC/ULT with another), the ward stays up and keeps reflecting incoming fire bolts as long as energy remains.

## Attack lists by mode

Light chains advance when `J` / HIT is pressed again within 0.9 s of the previous hit. After the last link the chain wraps back to the first hit, so a linked heavy only comes out after 2 or more consecutive light hits before the wrap. Mage-style moves and numbers below are the values used by the game code and asserted in the headless tests.

### Mystic — ranged caster / spirit monk

- **Light at range:** Mystic Bolt (22 dmg, 4 energy) → Twin Bolt (22, 4 energy) → Spirit Pulse (30, 6 energy, larger shot). 14 energy for the full three-shot chain.
- **Light in melee range (enemy within 120):** Spirit Jab (14) → Spirit Kick (16) → Soul Palm (24).
- **Heavy in melee range:** Dragon Kick (38). **Heavy at range:** Arc Beam (60, pierces every enemy in a line, 15 energy).
- **Dash + Light:** Blink Kick (24). **Dive kick landing blast:** 42.
- **Special:** Arcane Nova — 25 energy, 45 damage in a 110 radius around the hero; 0.92 s staged cast (gather orbs → levitate burst in spirit columns, sigils and rings → two follow-up pulses → settle).
- **Ultimate:** Celestial Cataclysm — 220 damage in a 360 radius, 1.15 s cast.
- **Guard:** arcane ward absorbs 50 % of melee hits and reflects fire bolts at 60 % damage while energy remains (5 energy per block, +2 ultimate per deflect).

### Armor — frontline bruiser

- **Light chain (5 hits):** Iron Jab (18) → Gauntlet Cross (20) → Roundhouse Kick (24) → Axe Kick (26) → Meteor Fist (40).
- **Heavy after 2+ light hits:** Rising Titan Kick (62). **Standalone heavy:** Titan Haymaker (48).
- **Dash + Light:** Blitz Kick (30). **Dive kick landing blast:** 58.
- **Special:** Seismic Hammerfist — 30 energy, 65 damage in a 130 radius; 0.94 s staged cast (overhead charge → two-arm raise → leap → slam with starburst, ground-plane shock waves, shards and crack → aftershock → settle).
- **Ultimate:** Titan Breaker — 220 damage in a 360 radius, 1.15 s cast.
- **Guard:** energy shield absorbs 80 % of melee hits and reflects fire bolts at 60 % damage while energy remains (each blocked hit or deflect costs 5 energy and adds 3 ultimate).

### Arcane — rift skirmisher

- **Light chain (4 hits):** Rift Jab (12) → Slip Kick (14) → Phase Kick (16) → Arcane Breaker (22).
- **Heavy after 2+ light hits:** Cyclone Kick (46). **Standalone heavy:** Rift Breaker (35).
- **Dash + Light:** Phase Strike (26). **Dive kick landing blast:** 48.
- **Special:** Rift Kick — 20 energy, 50 damage in a 100 radius; 0.84 s staged cast (coil → second coil → blink launch → kick through a vertical rift tear with streaks and rings → follow-through → settle).
- **Ultimate:** Rift Tempest — 220 damage in a 360 radius, 1.05 s cast.
- **Guard:** arcane ward absorbs 50 % of melee hits and reflects fire bolts at 60 % damage while energy remains (5 energy per block, +2 ultimate per deflect).

### Shared combat rules

- Hitting enemies and taking hits charges the **ULTIMATE** meter (0–100). An ultimate also spends 20 energy, grants 0.8 s of invulnerability during the wind-up and cannot be interrupted by normal hits.
- Guarding spends 5 energy per blocked hit; at zero energy the guard fails (no reduction, no reflection). Fire bolts returned by the ward deal 60 % of the original damage (minimum 1) and charge +5 ultimate on impact. See [Guard ward and reflection](#guard-ward-and-reflection).
- A special sets a 0.45 s attack cooldown and a 0.25 s attack timer, raised by the cast to 0.28 s (Arcane Nova), 0.30 s (Seismic Hammerfist) or 0.26 s (Rift Kick); a further special request with enough energy can restart/override a special animation while it is playing. Every special and ultimate has a move callout banner (for example `METEOR FIST`, `RIFT KICK`, `SEISMIC HAMMERFIST`, `TITAN BREAKER`) and a matching animation and VFX pass.

## Enemy quick reference — Round 1: The Fall of Valdoria

| Enemy | Notes |
|---|---|
| Iron Trooper | 55 HP basic melee walker. |
| Hover Drone | 42 HP airborne shooter; hit it with ranged attacks, jump attacks or flight. |
| Gunner | 95 HP rifleman; fires a telegraphed three-round burst. |
| Reaver | 125 HP airborne flyer; hovers toward the hero's height and fires a telegraphed three-way spread. |
| Bulwark | 160 HP heavy shield unit; frontal hits are reduced to 75 % unless it is staggered/recovering. |
| Obsidian Guard | 112 HP fast elite melee trooper; only 35 % of damage gets through from the front unless it is winding up for an attack; full damage from behind or during its wind-up. |
| Iron Sentinel | 300 HP charger; 35 % damage from the front, 125 % from behind, full damage and no armour while recovering after a charge or when staggered. Telegraphed lance charge or close-range slam. |
| Ruin Colossus | 540 HP boss; below 45 % health it enters phase 2 (speed 65 → 84, shorter attack cooldown, extra shockwave bolts and fire, +6 / +12 damage, takes 90 % damage). Surviving phase 2 drops a Supply Cache (+25 HP, +35 energy). |

## Round 2: The Iron Foundry — hazards, enemies, bosses and supplies

### Steam-vent hazards
Four floor vents sit at world x = 860, 1540, 2180 and 4380. Each cycles **idle 3.3 s → warning 0.95 s → eruption 0.55 s**. A hero standing on the floor within 52 px of a vent when it erupts takes **12 damage** (at most once per eruption); being airborne (y ≤ 470) avoids the blast. Vents telegraph with a glowing grate, arc and rising sparks before the flame column appears.

### Foundry enemies and bosses

| Enemy | Notes |
|---|---|
| Slag Trooper | 68 HP melee walker (12 dmg, 102 speed); molten-cracked trooper variant with 13 shard reward. |
| Forge Gunner | 100 HP rifleman (12 dmg, 78 speed); telegraphed three-round burst like the Gunner, 17 shard reward. |
| Magma Reaver | 140 HP airborne flyer (14 dmg, 158 speed); aims at the hero's height and fires a telegraphed three-way spread, 24 shard reward. |
| Crimson Guard | 105 HP fast elite (13 dmg, 114 speed); 35 % damage from the front unless winding up, full from behind/during wind-up. Summoned by The Crimson Sovereign; dismissed when the Sovereign falls. 16 shard reward. |
| Forge Sentinel (mid-boss) | **640 HP.** Phases: **Cold Furnace** (100–66 %), **Overpressure** (≤ 66 %), **Meltdown** (≤ 30 %); speed 74 / 86 / 98 and cooldown 1.7 / 1.5 / 1.3 s. Cycles three attacks: **jet charge** (telegraphed lane; 28 dmg on contact), **missile volley** (5 homing-angle bolts, 7 in Meltdown, 16 dmg each, reflectable) and **ground laser sweep** (telegraphed beam, 22 dmg, reach 450 / 505 / 560 px). Phase changes: +28 HP / +40 energy cache at Overpressure, +32 HP / +45 energy cache at Meltdown; 110 shard reward. |
| The Crimson Sovereign (final boss) | **860 HP.** Phases: **Crimson Court** (100–70 %), **Sovereign's Command** (≤ 70 %), **Final Decree** (≤ 36 %); speed 92 / 110 / 128 and cooldown 1.55 / 1.3 / 1.05 s. Cycles **fan volley** (5 bolts, 7 from phase 2; 16 dmg each, reflectable), **cog beam** (28 dmg, reach 500 / 545 / 590 px) and **jet rush** (30 dmg on contact, 760 / 815 / 870 speed). Entering phase 2 summons **two Crimson Guards**, entering phase 3 summons **one more** (three total). Phase changes: +30 HP / +45 energy cache at Sovereign's Command, +35 HP / +55 energy cache at Final Decree; 160 shard reward. Defeating the Sovereign dismisses all summoned guards and fizzles remaining enemy bolts. |

### Supply Caches (phase-survival HP + energy supplements)

- **When:** every time the hero survives a boss into its next phase — Colossus phase 2, Forge Sentinel phases 2 and 3, Crimson Sovereign phases 2 and 3. The cache spawns 125 px in front of (facing side of) the hero, clamped to the arena.
- **How to collect:** after a 0.35 s grace period the crate is pulled toward the hero's chest when within 210 px (470 px/s) and collected at 46 px. It expires after 18 s. Collection is automatic on contact — no button needed.
- **Effect:** restores the cache's HP (clamped to 100) and energy (clamped to 100) through `heal()` / `restore_energy()`. The toast reads `SUPPLY CACHE · +N HP +N ENERGY` and lists only the stats actually restored; if both are already full it reads `SUPPLY CACHE · HP & ENERGY FULL`. A green/blue burst plays, a chime sounds, and the victory/defeat summary shows `PHASE SUPPLIES x/y collected · +HP · +ENERGY`.
- **HUD cues:** the dedicated boss bar shows phase-threshold ticks and `SURVIVE A PHASE · SUPPLY CACHE: HP + ENERGY` until the final phase; while a cache is on the floor and no toast is showing, a hint bar reads `SUPPLY CACHE DROP · MOVE CLOSE TO COLLECT HP + ENERGY · Ns`.
