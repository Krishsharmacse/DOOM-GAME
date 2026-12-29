# Android export guide

## Verified build environment (repair machine)

- Godot **4.8.stable** standard console build (`Godot_v4.8-stable_win64_console.exe`)
- Godot 4.8 export templates in `%APPDATA%\Godot\export_templates\4.8.stable\` (`android_debug.apk`, `android_release.apk`, …)
- Microsoft OpenJDK 17.0.19
- Android SDK at `%LOCALAPPDATA%\Android\Sdk` with `platforms;android-36`, `build-tools;36.1.0`, `build-tools;36.0.0`, `platform-tools`, `cmdline-tools;latest`
- A local debug keystore, configured in Godot editor settings (`%APPDATA%\Godot\editor_settings-4.8.tres`) together with the JDK and Android SDK paths. Keystores are git-ignored and must never be committed
- Emulator AVD `Pixel_7` (Android 17 / API 37, x86_64, 1080×2400) for on-device checks

## Project export presets

`export_presets.cfg` is included in this folder:

| Preset | Package | Version | ABIs | Output | Status |
|---|---|---|---|---|---|
| `Android Debug` | `com.fanproject.riseoftheironking` | 0.1.0 (code 1) | `arm64-v8a`, `x86_64` | `build/RiseOfTheIronKing-debug.apk` | Exported, installed and exercised on emulator |
| `Android Release` | `com.fanproject.riseoftheironking` | 0.1.0 (code 1) | `arm64-v8a` | `build/RiseOfTheIronKing-release-unsigned.apk` | Present but **not exported or tested** |

Both presets:

- export all resources except `tests/*`, `docs/*`, `tools/*`, `*.md`, `build/*`
- use the prebuilt Android export templates (Godot Android runtime plugin, no Gradle build)
- request no extra Android permissions (internet, storage, location, etc. are all off)
- enable immersive mode; landscape is forced by `window/handheld/orientation=0` in `project.godot`
- use the final **Crimson Iron King Emblem** artwork as the app icon: `launcher_icons/main_192x192="res://assets/icon/launcher_192.png"`, `launcher_icons/adaptive_foreground_432x432="res://assets/icon/adaptive_foreground_432.png"` and `launcher_icons/adaptive_background_432x432="res://assets/icon/adaptive_background_432.png"`; `project.godot` also sets `application/config/icon="res://icon.png"`. The adaptive monochrome layer is left empty. Source artwork: `Crimson Iron King Emblem.png` (1254×1254 RGBA PNG, supplied by the project owner) converted to `icon.png` (1024×1024, alpha preserved) and the three launcher PNGs, see `docs/ASSET_CREDITS.md`.

`project.godot` also enables `textures/vram_compression/import_etc2_astc=true`, which the Android exporter requires.

## Export from the command line (Windows PowerShell)

```powershell
$env:JAVA_HOME = 'C:\Program Files\Microsoft\jdk-17.0.19.10-hotspot'
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$proj = 'C:\path\to\rise-of-the-iron-king'
$godot = 'C:\path\to\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --path $proj --export-debug "Android Debug" "$proj\build\RiseOfTheIronKing-debug.apk"
```

From the editor: Project → Export → **Android Debug** → Export Project. On Linux/macOS, `tools/build_android.sh` wraps the same command; it defaults to preset `Android Debug` and output `build/RiseOfTheIronKing-debug.apk`, overridable with `GODOT_BIN`, `GODOT_ANDROID_PRESET` and `ANDROID_APK_OUT`.

## Built artifact (rebuilt 29 Dec 2026 12:09, final Crimson Iron King Emblem app icon)

- File: `build/RiseOfTheIronKing-debug.apk`
- Size: 59,874,990 bytes (~57.1 MiB; grows by ~4.7 MB versus the no-icon build because the raw `icon.png` (2,326,624 bytes), its imported texture and the launcher/splash icon resources are now packed)
- SHA-256: `E8A7795E805CA0F8D10213BF8C1E267B3457F7B3BDFF1E43ABF99D1D8B3DBF8A`
- `aapt2 dump badging`: package `com.fanproject.riseoftheironking`, versionCode `1`, versionName `0.1.0`, minSdk 24, targetSdk 36 (compiled against API 36), label `Rise of the Iron King`, native code `arm64-v8a` `x86_64`; `application: … icon='res/mipmap-anydpi-v26/icon.xml'` and `application-icon-160/240/320/480/640/65534` all point to the same adaptive icon
- `aapt2 dump xmltree res/mipmap-anydpi-v26/icon.xml`: `adaptive-icon` with `background` and `foreground` drawable references (24 legacy `res/mipmap-*/icon.webp` fallback files are packed for API 24–25; Godot also generated `res/drawable/splash_icon.webp` from the icon for the Android 12+ splash). The APK's `assets/icon.png` is byte-identical to the project `icon.png` (2,326,624 bytes)
- `aapt2 dump xmltree … AndroidManifest.xml`: `android:screenOrientation=0` (landscape)
- `apksigner verify --verbose`: `Verifies`; v2 and v3 signature schemes valid, v1/v3.1/v4 false, signed with the local debug key (`CN=Android Debug, O=Android, C=US`)
- Export log: **no warnings** (the earlier `No project icon specified` warning is resolved by the app icon); stderr empty; `export | Verifying APK... DONE`
- APK contents include the app icon assets (`icon.png`, `res/mipmap-*`, `res/drawable/splash_icon.webp`), `assets/data/level_02.json`, the `phase`/`supply` SFX and the five Round 2 voice WAVs

This is a **debug-signed** APK intended for sideloading and testing, not for store distribution. Earlier builds are superseded: the previous app-icon build using the first supplied king portrait (59,399,854 bytes, SHA-256 `12557E16C36C1F824EA060A4E16097D83BB3997D0C6DC54742D2B139ECD68B1B`), the Round 2 build before any icon (55,159,573 bytes, SHA-256 `A70D6E63A68D16C247769396C3E33B5EE4A009A104E70DA5A87527CA78EBDAD4`, same gameplay code, Godot's default icon), the first Round 2 build (55,159,573 bytes, SHA-256 `FB3C16F5E5C4EE99B202EEA2B1F65D8A4F5E7743968FE3396957FD866FE13EE9`, same size, before the subtitle-plate fix), the guard/special APK (54,949,090 bytes, `42D85D438F09915564F0F5FC9A6A22F67FEFA15F1CCF727BF61638721F026391`), the 28 Dec APK (54,936,802 bytes, `3AC00E8190F8C9C70569D27A50F1B25E63FFEEB1188BA1469FF08A7FC8C79316`) and the 27 Dec APK (54,875,362 bytes, `633F8FAA8B71633F350D3180A510EF076CB59BE0610B0C6F64DEF93449C5191E`).

## Install and launch

```bash
adb install -r build/RiseOfTheIronKing-debug.apk
adb shell monkey -p com.fanproject.riseoftheironking -c android.intent.category.LAUNCHER 1
```

The activity is `com.fanproject.riseoftheironking/com.godot.game.GodotAppLauncher`. On the software-GL emulator the first launch takes roughly 15–20 seconds and rotates to a 2400×1080 landscape surface.

## Emulator verification summary

Performed with `adb install`, `monkey`, `input tap / motionevent / keyevent`, `screencap`, `dumpsys` and `logcat`. Full results and screenshot references are in [`TEST_REPORT.md`](TEST_REPORT.md) section 5 and `screenshots/emulator_*.png` (27 images: `emulator_26`, `27` refreshed for the 29 Dec final-emblem app-icon build with the first portrait build superseded; `emulator_01`, `02` and `22`–`25` new on the Round 2 build; `emulator_03`–`21` retained from the 28 Dec and guard/special 29 Dec builds):

- **App icon and launch splash (29 Dec final-emblem app-icon build):** after `adb install -r` of the rebuilt APK (`lastUpdateTime=2026-12-29 12:10:41`), the system App info page (`am start -a android.settings.APPLICATION_DETAILS_SETTINGS …`) showed the Crimson Iron King Emblem (crowned king, sword and “RI” monogram in a red-rimmed circle) in the circular launcher mask with the label `Rise of the Iron King`; launching the game showed the same emblem as the circular Android 12+ splash icon on the 1080×2400 pre-rotation surface, and the normal two-round title menu (2400×1080 landscape) after startup. `aapt2` confirms all `application-icon-*` densities resolve to `res/mipmap-anydpi-v26/icon.xml` (adaptive foreground + background)
- **Round 2 title menu (29 Dec Round 2 build):** fresh install at zero progress shows `ROUND 1 · THE FALL OF VALDORIA` and `ROUND 2 · THE IRON FOUNDRY` buttons, `ROUND 1 BEST 0 · ROUND 2 BEST 0 · WINS 0`, the supply-cache hint and the offline note on the 20:9 landscape display
- **How to Play (Round 2 build):** the refreshed page fits at 20:9 with the new guard rules and the two Round 2/supply lines; BACK returns to the title
- **ROUND 2 starts from the menu (Round 2 build):** tapping the ROUND 2 button launched The Iron Foundry directly — foundry backdrop, `R2 · THE IRON FOUNDRY | MODE: MYSTIC | SHARDS: 0`, objective `Push into the Iron Foundry`, touch controls, and the full opening subtitle `The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces.` in the widened plate (this check caught the fixed-560px subtitle clipping, which was fixed and re-verified)
- **Round 2 wave 1 and vent hazard (Round 2 build):** holding the joystick right triggered `SLAG PATROL` (objective `Clear the enemy patrol`; Iron Trooper, Slag Trooper, Forge Gunner), the subtitle `Slag-troopers. The Foundry turns its workers into weapons.`, a live steam-vent eruption beside the Gunner, enemy fire and combat; further right the hero took minor damage, the ULTIMATE bar rose and the Forge Gunner telegraphed a burst
- **Round 2 pause (Round 2 build):** the pause circle opened `PAUSED · ROUND 2 · THE IRON FOUNDRY` with RESUME / RESTART ROUND / MAIN MENU
- landscape title screen fills the 20:9 display and shows the flight hint (`SPACE JUMP / AIR FLY · F FLY`) on the earlier builds
- rewritten How to Play page fits without clipping, including the guard/reflect rules (`GUARD ... reflects fire at 60%`, `hold GUARD to reflect fire`); Settings and BACK navigation work by touch (guard/special build; settings persistence checked on the 28 Dec build)
- MASTER 40 %, MUSIC 40 % and SCREEN SHAKE OFF persisted across `am force-stop` and relaunch on the 28 Dec build (verified both on screen and in `files/settings.cfg` via `run-as`; settings code unchanged since)
- START GAME, touch MODE switch, touch joystick running into wave 1 (`STREET PATROL`, troopers + Gunner), HIT taps in Armor mode chaining to `ROUNDHOUSE KICK` (combo 5, score 318; 28 Dec build)
- touch pause circle / RESUME, pause-menu MAIN MENU, new run, pause-menu → MAIN MENU
- Android Back: How to Play → title; Settings → title (app stays alive); playing → paused; paused → resumed (28 Dec build)
- **touch guard reflection (guard/special build):** holding GUARD shows the HUD `WARD` badge, gold energy bar and ward ring; a Gunner/Drone fire bolt produces the `WARD REFLECT -7` toast, gold deflect rings and two gold bolts flying back — health stays steady while guarding, score rises by 7 from the returned hit, and the ULTIMATE bar charges
- **touch specials (guard/special build):** from a fresh START GAME, SPEC in each mode plays the multi-stage animation — Mystic `ARCANE NOVA` (rings, spirit columns, levitating burst), Armor `SEISMIC HAMMERFIST` (golden starburst, ground-plane shock rings, raised leap/slam pose) and Arcane `RIFT KICK` (blue rings, rift streak/slash, blink-kick pose), each spending its mode's energy cost
- **live-combat special + defeat screen (guard/special build):** Armor SPEC cleared two troopers that had cornered the hero (score 235, shards 20, enemies felled 2); the hero later fell to the remaining Gunner and `THE CITY HAS FALLEN` appeared with the run summary, from which MAIN MENU returned to the title
- **touch flight (28 Dec build):** double-tap JUMP (second tap in mid-air) → `FLYING` tag, RISE button with pulsing ring, energy drained, green sigil/thruster VFX; holding RISE climbs; releasing leaves the hero hovering with `FLYING`/`RISE` still shown
- **touch dive kick (28 Dec build):** HEAVY while flying → `DIVE` tag, `DIVE KICK` callout, button relabelled DIVE, dive pose; landing shows the blast rings and the button returns to JUMP
- no crashes, ANRs or GDScript errors in `logcat` for the app process; the software GL driver logged `SceneShaderGLES3` program-link warnings (see `TEST_REPORT.md`), while all captured 2D frames rendered correctly

Emulator regression detail and limits (no physical device, audio unheard, no full playthrough) are listed in `TEST_REPORT.md` §5 and `KNOWN_ISSUES.md`.

## Release signing (not done)

1. Create your own keystore and keep it out of source control.
2. Enter its path and credentials in Godot Editor Settings → Export → Android (or the preset's keystore fields).
3. Export the `Android Release` preset, optionally add `x86_64` back if you need emulator coverage.
4. Install and test the signed release build on target devices before distribution.

No release APK was built or tested in any pass.

## History

The original guide stated that no APK had been produced because Godot, the Android SDK, export templates and devices were unavailable in the authoring environment. In addition, the original project was missing the required ETC2/ASTC texture import setting and effective landscape orientation, so export would have failed or produced a portrait-letterboxed app. Both were fixed and the debug export was completed and emulator-tested as described above.
