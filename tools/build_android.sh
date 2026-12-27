#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
PRESET="${GODOT_ANDROID_PRESET:-Android Debug}"
OUT="${ANDROID_APK_OUT:-$ROOT/build/RiseOfTheIronKing-debug.apk}"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
  echo "Godot executable not found. Install Godot 4.8 and set GODOT_BIN if needed." >&2
  exit 2
fi
if [[ ! -f "$ROOT/export_presets.cfg" ]]; then
  echo "No export_presets.cfg found. Create an Android export preset named '$PRESET' in Godot first." >&2
  exit 3
fi
mkdir -p "$(dirname "$OUT")"
"$GODOT_BIN" --headless --path "$ROOT" --export-debug "$PRESET" "$OUT"
echo "Export complete: $OUT"
