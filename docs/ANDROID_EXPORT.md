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

## Built artifact (27 Dec 2026)

- File: `build/RiseOfTheIronKing-debug.apk`
- Size: 54,875,362 bytes
- SHA-256: `633F8FAA8B71633F350D3180A510EF076CB59BE0610B0C6F64DEF93449C5191E`
- `aapt2 dump badging`: package `com.fanproject.riseoftheironking`, versionCode `1`, versionName `0.1.0`, minSdk 24, targetSdk 36 (compiled against API 36), label `Rise of the Iron King`, native code `arm64-v8a` `x86_64`
- `aapt2 dump xmltree … AndroidManifest.xml`: `android:screenOrientation=0` (landscape)
- `apksigner verify`: v2 and v3 signature schemes valid, signed with the local debug key

This is a **debug-signed** APK intended for sideloading and testing, not for store distribution.

## Install and launch

```bash
adb install -r build/RiseOfTheIronKing-debug.apk
adb shell monkey -p com.fanproject.riseoftheironking -c android.intent.category.LAUNCHER 1
```

The activity is `com.fanproject.riseoftheironking/com.godot.game.GodotAppLauncher`. On the software-GL emulator the first launch takes roughly 15–20 seconds and rotates to a 2400×1080 landscape surface.

## Emulator verification summary

Performed with `adb install`, `monkey`, `input tap / motionevent / keyevent`, `screencap`, `dumpsys` and `logcat`. Full results and screenshot references are in [`TEST_REPORT.md`](TEST_REPORT.md) section 5 and `screenshots/emulator_*.png`:

- landscape title screen fills the 20:9 display
- How to Play, Settings and BACK navigation work by touch
- MUSIC 40 % and SCREEN SHAKE OFF persisted across `am force-stop` and relaunch
- START GAME, touch joystick walking into wave 1 (`STREET PATROL`), MODE switch (`ARMOR MODE`), HIT taps (combo 4, score 72)
- touch pause / RESUME
- Android Back: Settings → title (app stays alive); playing → paused; paused → resumed
- no crashes or GDScript errors in `logcat`; the software GL driver logged `SceneShaderGLES3` program-link warnings (see `TEST_REPORT.md`), while all captured 2D frames rendered correctly

## Release signing (not done)

1. Create your own keystore and keep it out of source control.
2. Enter its path and credentials in Godot Editor Settings → Export → Android (or the preset's keystore fields).
3. Export the `Android Release` preset, optionally add `x86_64` back if you need emulator coverage.
4. Install and test the signed release build on target devices before distribution.

No release APK was built or tested in this repair pass.

## History

The original guide stated that no APK had been produced because Godot, the Android SDK, export templates and devices were unavailable in the authoring environment. In addition, the original project was missing the required ETC2/ASTC texture import setting and effective landscape orientation, so export would have failed or produced a portrait-letterboxed app. Both were fixed and the debug export was completed and emulator-tested as described above.
