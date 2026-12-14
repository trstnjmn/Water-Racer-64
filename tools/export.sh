#!/usr/bin/env sh
# Reproduzierbarer Release-Export (WL-004).
# Voraussetzung: Godot 4.8 Export-Templates installiert.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OUT="$ROOT/build"

mkdir -p "$OUT/linux" "$OUT/windows"

echo "==> Export Linux/X11"
godot --headless --path "$ROOT" --export-release "Linux/X11" "$OUT/linux/WaveLeague.x86_64"

echo "==> Export Windows Desktop"
godot --headless --path "$ROOT" --export-release "Windows Desktop" "$OUT/windows/WaveLeague.exe"

echo "Fertig: $OUT"
