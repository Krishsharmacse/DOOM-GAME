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
- Guard / shield: hold `I`
- Special: `U` (needs energy)
- Switch combat mode: `Q` or `Tab`
- Ultimate: `O` (needs a full 100-point meter and 20 energy)
- Pause / resume: `Esc` or `P`
- Restart level while paused: `R`
- Return to title while paused: `M`
- Title screens: `Enter` starts the game on the main page; on **How to Play** or **Settings** it returns to the title. `Enter` on the victory or defeat screen plays again.

## Mouse

- Click the buttons on the title, pause, victory and defeat screens.
- In **Settings**, click or drag the MASTER VOLUME, MUSIC, SOUND EFFECTS and VOICE & DIALOGUE sliders; click the SCREEN SHAKE toggle.
- Click the round pause icon at the top-right during play.

## Touch

- Left thumb: virtual joystick in the bottom-left corner. Push it to the edge to run. Movement is horizontal.
- Right-side buttons: **HIT** (light attack), **HEAVY**, **JUMP**, **DASH**, **GUARD** (hold), **SPEC**, **MODE**, **ULT** (active, with a charge ring, when the ultimate meter is full).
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

## Attack lists by mode

Light chains advance when `J` / HIT is pressed again within 0.9 s of the previous hit. After the last link the chain wraps back to the first hit, so a linked heavy only comes out after 2 or more consecutive light hits before the wrap. Mage-style moves and numbers below are the values used by the game code and asserted in the headless tests.

### Mystic — ranged caster / spirit monk

- **Light at range:** Mystic Bolt (22 dmg, 4 energy) → Twin Bolt (22, 4 energy) → Spirit Pulse (30, 6 energy, larger shot). 14 energy for the full three-shot chain.
- **Light in melee range (enemy within 120):** Spirit Jab (14) → Spirit Kick (16) → Soul Palm (24).
- **Heavy in melee range:** Dragon Kick (38). **Heavy at range:** Arc Beam (60, pierces every enemy in a line, 15 energy).
- **Dash + Light:** Blink Kick (24). **Dive kick landing blast:** 42.
- **Special:** Arcane Nova — 25 energy, 45 damage in a 110 radius around the hero.
- **Ultimate:** Celestial Cataclysm — 220 damage in a 360 radius, 1.15 s cast.
- **Guard:** arcane ward absorbs 50 % of incoming damage while energy remains.

### Armor — frontline bruiser

- **Light chain (5 hits):** Iron Jab (18) → Gauntlet Cross (20) → Roundhouse Kick (24) → Axe Kick (26) → Meteor Fist (40).
- **Heavy after 2+ light hits:** Rising Titan Kick (62). **Standalone heavy:** Titan Haymaker (48).
- **Dash + Light:** Blitz Kick (30). **Dive kick landing blast:** 58.
- **Special:** Seismic Hammerfist — 30 energy, 65 damage in a 130 radius.
- **Ultimate:** Titan Breaker — 220 damage in a 360 radius, 1.15 s cast.
- **Guard:** energy shield absorbs 80 % of hits (and each blocked hit adds ultimate charge).

### Arcane — rift skirmisher

- **Light chain (4 hits):** Rift Jab (12) → Slip Kick (14) → Phase Kick (16) → Arcane Breaker (22).
- **Heavy after 2+ light hits:** Cyclone Kick (46). **Standalone heavy:** Rift Breaker (35).
- **Dash + Light:** Phase Strike (26). **Dive kick landing blast:** 48.
- **Special:** Rift Kick — 20 energy, 50 damage in a 100 radius.
- **Ultimate:** Rift Tempest — 220 damage in a 360 radius, 1.05 s cast.
- **Guard:** arcane ward absorbs 50 % of incoming damage while energy remains.

### Shared combat rules

- Hitting enemies and taking hits charges the **ULTIMATE** meter (0–100). An ultimate also spends 20 energy, grants 0.8 s of invulnerability during the wind-up and cannot be interrupted by normal hits.
- Guarding spends 5 energy per blocked hit; at zero energy the guard fails.
- Jumping off the ground, walking, running, dashing and flight use the keyboard/touch controls listed above. Every special and ultimate has a move callout banner (for example `METEOR FIST`, `RIFT KICK`, `SEISMIC HAMMERFIST`, `TITAN BREAKER`) and a matching animation and VFX pass.

## Enemy quick reference (Level 1)

| Enemy | Notes |
|---|---|
| Iron Trooper | 55 HP basic melee walker. |
| Hover Drone | 42 HP airborne shooter; hit it with ranged attacks, jump attacks or flight. |
| Gunner | 95 HP rifleman; fires a telegraphed three-round burst. |
| Reaver | 125 HP airborne flyer; hovers toward the hero's height and fires a telegraphed three-way spread. |
| Bulwark | 160 HP heavy shield unit; frontal hits are reduced to 75 % unless it is staggered/recovering. |
| Obsidian Guard | 112 HP fast elite melee trooper; only 35 % of damage gets through from the front unless it is winding up for an attack; full damage from behind or during its wind-up. |
| Iron Sentinel | 300 HP charger; 35 % damage from the front, 125 % from behind, full damage and no armour while recovering after a charge or when staggered. Telegraphed lance charge or close-range slam. |
| Ruin Colossus | 540 HP boss; below 45 % health it enters phase 2 (speed 65 → 84, shorter attack cooldown, extra shockwave bolts and fire, +6 / +12 damage, takes 90 % damage). |
