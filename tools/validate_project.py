#!/usr/bin/env python3
"""Static sanity checks for the Rise of the Iron King Godot project.

If Godot 4 is installed, also performs a headless editor import/parse check.
"""
from __future__ import annotations
import json
import os
import re
import shutil
import subprocess
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
errors: list[str] = []
checks: list[str] = []


def ok(message: str) -> None:
    checks.append(message)


def fail(message: str) -> None:
    errors.append(message)

# Project and scene references.
project = ROOT / "project.godot"
scene = ROOT / "scenes" / "main.tscn"
if not project.is_file():
    fail("Missing project.godot")
else:
    ok("project.godot exists")
if not scene.is_file():
    fail("Missing scenes/main.tscn")
else:
    scene_text = scene.read_text(encoding="utf-8")
    for path in re.findall(r'path="res://([^"]+)"', scene_text):
        if not (ROOT / path).is_file():
            fail(f"Scene resource does not exist: {path}")
    ok("main scene resource paths resolve")

# App icon: project icon (window/editor) and Android launcher icon assets.
def png_size(path: Path) -> tuple[int, int] | None:
    data = path.read_bytes()[:24]
    if len(data) < 24 or data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
        return None
    return int.from_bytes(data[16:20], "big"), int.from_bytes(data[20:24], "big")

project_text = project.read_text(encoding="utf-8") if project.is_file() else ""
icon_match = re.search(r'^config/icon="res://([^"]+)"', project_text, re.M)
if not icon_match:
    fail("project.godot does not declare application/config/icon")
else:
    icon_path = ROOT / icon_match.group(1)
    icon_size = png_size(icon_path) if icon_path.is_file() else None
    if icon_size is None or icon_size[0] != icon_size[1]:
        fail(f"Project icon is missing or not a square PNG: {icon_match.group(1)}")
    else:
        ok(f"project icon configured and square: {icon_match.group(1)} ({icon_size[0]}x{icon_size[1]})")

launcher_icons = {
    "assets/icon/launcher_192.png": (192, 192),
    "assets/icon/adaptive_foreground_432.png": (432, 432),
    "assets/icon/adaptive_background_432.png": (432, 432),
}
presets_text = (ROOT / "export_presets.cfg").read_text(encoding="utf-8") if (ROOT / "export_presets.cfg").is_file() else ""
launcher_ok = True
for rel, expected in launcher_icons.items():
    p = ROOT / rel
    size = png_size(p) if p.is_file() else None
    if size != expected:
        fail(f"Launcher icon missing or wrong size: {rel} (expected {expected[0]}x{expected[1]}, got {size})")
        launcher_ok = False
    if f'"res://{rel}"' not in presets_text:
        fail(f"export_presets.cfg does not reference res://{rel}")
        launcher_ok = False
if launcher_ok:
    ok("Android launcher icon assets present, correctly sized and referenced in export presets")

# All project-local res:// paths in GDScript should resolve (preloads/load literals).
for script in (ROOT / "scripts").glob("*.gd"):
    source = script.read_text(encoding="utf-8")
    for path in re.findall(r'res://([^"\']+)', source):
        if "{" in path or "}" in path:
            continue
        if not (ROOT / path).exists():
            fail(f"Unresolved resource in {script.relative_to(ROOT)}: res://{path}")
    # Lightweight lexical delimiter check, ignoring strings and comments.
    stack: list[tuple[str, int]] = []
    pairs = {")": "(", "]": "[", "}": "{"}
    in_string = False
    quote = ""
    escaped = False
    for line_no, line in enumerate(source.splitlines(), 1):
        i = 0
        while i < len(line):
            ch = line[i]
            if in_string:
                if escaped:
                    escaped = False
                elif ch == "\\":
                    escaped = True
                elif ch == quote:
                    in_string = False
                i += 1
                continue
            if ch == "#":
                break
            if ch in ("'", '"'):
                in_string = True
                quote = ch
            elif ch in "([{":
                stack.append((ch, line_no))
            elif ch in ")]}" :
                if not stack or stack[-1][0] != pairs[ch]:
                    fail(f"Delimiter mismatch in {script.relative_to(ROOT)}:{line_no}")
                    break
                stack.pop()
            i += 1
    if in_string:
        fail(f"Unclosed string in {script.relative_to(ROOT)}")
    if stack:
        fail(f"Unclosed delimiter in {script.relative_to(ROOT)} at line {stack[-1][1]}")
    if "\t " in source or " \t" in source:
        # Mixed indentation is a likely source of GDScript parse failures.
        for line_no, line in enumerate(source.splitlines(), 1):
            indent = line[:len(line) - len(line.lstrip(" \t"))]
            if "\t" in indent and " " in indent:
                fail(f"Mixed tab/space indentation in {script.relative_to(ROOT)}:{line_no}")
    ok(f"static scan passed: {script.relative_to(ROOT)}")

# JSON data.
for json_path in (ROOT / "data").glob("*.json"):
    try:
        json.loads(json_path.read_text(encoding="utf-8"))
        ok(f"valid JSON: {json_path.relative_to(ROOT)}")
    except Exception as exc:
        fail(f"Invalid JSON {json_path.relative_to(ROOT)}: {exc}")

# Audio assets: valid WAV headers and non-empty streams.
for wav_path in (ROOT / "assets" / "audio").rglob("*.wav"):
    try:
        with wave.open(str(wav_path), "rb") as audio:
            if audio.getnframes() <= 0 or audio.getframerate() <= 0:
                fail(f"Empty/invalid WAV: {wav_path.relative_to(ROOT)}")
            else:
                ok(f"valid WAV: {wav_path.relative_to(ROOT)}")
    except Exception as exc:
        fail(f"Invalid WAV {wav_path.relative_to(ROOT)}: {exc}")

# Godot's own parser/importer, when available.
godot = os.environ.get("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
if godot:
    result = subprocess.run(
        [godot, "--headless", "--editor", "--path", str(ROOT), "--quit"],
        text=True, capture_output=True, timeout=90,
    )
    combined = result.stdout + "\n" + result.stderr
    if result.returncode != 0 or "SCRIPT ERROR" in combined or "Parse Error" in combined:
        fail("Godot headless import/parse check failed:\n" + combined[-6000:])
    else:
        ok("Godot headless import/parse check passed")
else:
    checks.append("Godot executable unavailable; engine parse/import test NOT run")

for item in checks:
    print("OK: " + item)
for item in errors:
    print("ERROR: " + item, file=sys.stderr)
print(f"\nResult: {len(checks)} checks, {len(errors)} errors")
sys.exit(1 if errors else 0)
