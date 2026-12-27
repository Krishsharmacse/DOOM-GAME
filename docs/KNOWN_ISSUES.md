# Known limitations / follow-up work

## Scope

- This deliverable is **Level 1 only**. Levels 2–5, their bosses, checkpoints, upgrade forge, collectible caches, grading/ranking, cinematics, multi-slot saves, remappable controls and cloud features are not implemented (see `LEVEL_ROADMAP.md`).
- Persistence is intentionally small: `user://settings.cfg` stores the four volume levels and the screen-shake toggle; `user://progress.cfg` stores best score and victory count. There is no mid-level save/resume and no upgrade or collectible persistence.
- Character art is procedurally drawn and animated by transforms/shape motion — a prototype rig, not hand-painted frame animation. Voice clips are generic synthesized speech, not a professional actor.
- Enemy AI and level layout are simple for the one-level slice.

## Verification gaps

- **No physical Android device** was available. The debug APK was verified only on the `Pixel_7` emulator (Android 17 / API 37, x86_64, software GL via SwiftShader); the `arm64-v8a` device path has not been run.
- **Audio was not audibly verified.** Tests check bus routing, volume/mute math, settings persistence and WAV validity; the emulator ran with `-no-audio`.
- **No complete manual emulator playthrough.** Emulator interaction covered title, How to Play, Settings, persisted settings, START GAME, joystick walking into wave 1, mode switch, HIT attacks, touch pause/resume and Android Back. Later waves, the Ruin Colossus and victory/defeat screens are covered by the headless tests and rendered captures only.
- **Emulator engine warnings.** `logcat` shows `SceneShaderGLES3: Program linking failed: Fragment shader active uniforms exceed GL_MAX_FRAGMENT_UNIFORM_VECTORS (261)` and a GL error at startup on SwiftShader. All captured 2D frames rendered correctly, but this should be re-checked on real-device GPUs.
- **Startup time** on the software-GL emulator is slow (roughly 15–20 s from launch to rendered title). Not profiled on real hardware.
- **Only a debug-signed APK was built.** No release-signed APK, store packaging, app icon set or performance/memory profiling was done. The APK is large (~52.3 MiB) because it bundles both `arm64-v8a` and `x86_64` templates.
- **Touch overlay** is enabled automatically on mobile; on desktop it only shows with `--touch-ui`. Layouts were checked at 1280×720 (16:9) and 2400×1080 (20:9); other aspect ratios and tablets were not tested.
- **Headless UI test quirk.** Under `stretch/aspect="expand"`, headless Godot reports a 1280×1280 logical viewport; the test adapts to the live viewport size instead of hard-coding 720 height.
