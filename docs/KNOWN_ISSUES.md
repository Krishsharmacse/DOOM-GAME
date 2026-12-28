# Known limitations / follow-up work

Last reviewed: 28 Dec 2026 (after the feature pass: per-move animation/VFX, flight, punch/kick combos, stronger enemies).

## Scope

- This deliverable is **Level 1 only** (five waves + Ruin Colossus). Levels 2–5, their bosses, checkpoints, upgrade forge, collectible caches, grading/ranking, cinematics, multi-slot saves, remappable controls and cloud features are not implemented (see `LEVEL_ROADMAP.md`).
- Persistence is intentionally small: `user://settings.cfg` stores the four volume levels and the screen-shake toggle; `user://progress.cfg` stores best score and victory count. There is no mid-level save/resume and no upgrade or collectible persistence.
- Character art and animation are procedurally drawn by GDScript — a transform/pose-driven rig (`player.gd` pose solver, `enemy.gd` drawing), not hand-painted sprite-frame animation. Each light-chain link, heavy, dash strike, dive kick, special and ultimate has its own staged poses and VFX, but there are no raster sprite sheets. Voice clips are generic synthesized speech, not a professional actor.
- Enemy AI and level layout are simple for the one-level slice.
- **Touch flight has no descend or toggle-off button.** On touch the hero ascends while JUMP (RISE) is held, hovers/drifts gently downward on release, and can end flight with a dive kick (HEAVY → DIVE), by landing, by running out of energy, or by taking an unguarded hit. Keyboard has S / Ctrl to descend and F to toggle flight off. A dedicated touch descend button is follow-up work.

## Verification gaps

- **No physical Android device** was available. The debug APK was verified only on the `Pixel_7` emulator (Android 17 / API 37, x86_64, software GL via SwiftShader); the `arm64-v8a` device path has not been run.
- **Audio was not audibly verified.** Tests check bus routing, volume/mute math, settings persistence and WAV validity; the emulator ran with `-no-audio`.
- **No complete manual emulator playthrough.** Emulator interaction on the 28 Dec build covered the title, How to Play, Settings (incl. persistence across force-stop), START GAME, touch MODE switch, joystick running into wave 1, touch punch/kick combo (to ROUNDHOUSE KICK, combo 5), touch pause/resume, pause-menu navigation, Android Back (subpage → title; playing → pause; paused → resume), touch flight (take-off, RISE hold, hover) and touch dive kick + landing blast. Waves 2–5, Arcane/Mystic attacks, Sentinel/Reaver/Bulwark behaviours, Colossus phase 2, specials/ultimates on the device, and the victory/defeat screens were **not** reached by hand on the emulator; they are covered by the headless tests and rendered captures.
- **Emulator engine warnings.** `logcat` shows `SceneShaderGLES3: Program linking failed: Fragment shader active uniforms exceed GL_MAX_FRAGMENT_UNIFORM_VECTORS (261)` and a GL error at startup on SwiftShader. All captured 2D frames rendered correctly, but this should be re-checked on real-device GPUs.
- **Emulator frame rate** is only a few simulated frames per second with SwiftShader, so real-time feel, combo timing and input latency could not be judged there. Startup time on the emulator is slow (roughly 20 s from launch to rendered title) and was not profiled on real hardware.
- **Only a debug-signed APK was built.** No release-signed APK, store packaging, app icon set or performance/memory profiling was done. The APK is large (~52.4 MiB) because it bundles both `arm64-v8a` and `x86_64` templates.
- **Touch overlay** is enabled automatically on mobile; on desktop it only shows with `--touch-ui`. Layouts were checked at 1280×720 (16:9) and 2400×1080 (20:9); other aspect ratios and tablets were not tested.
- **No internet blueprint/template was retrieved.** Web search was unavailable during the feature pass (HTTP 402 Payment Required), so the new animations, combos and enemies were designed from the existing project architecture and verified locally; no third-party blueprint, template, sprite or code was imported.
- **Headless UI test quirk.** Under `stretch/aspect="expand"`, headless Godot reports a 1280×1280 logical viewport; the test adapts to the live viewport size instead of hard-coding 720 height.
