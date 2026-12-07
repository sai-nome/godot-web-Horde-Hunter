#!/usr/bin/env bash
set -euo pipefail

# Workers Builds runs this script from the repository root.
npm ci --no-audit --no-fund
download_dir="$(mktemp -d)"
base="https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable"
curl --fail --location --retry 3 "$base/Godot_v4.7.2-stable_linux.x86_64.zip" -o "$download_dir/godot.zip"
curl --fail --location --retry 3 "$base/Godot_v4.7.2-stable_export_templates.tpz" -o "$download_dir/templates.tpz"
(cd "$download_dir" && echo 'cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4  godot.zip' | sha256sum -c -)
(cd "$download_dir" && echo 'f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011  templates.tpz' | sha256sum -c -)
unzip -q "$download_dir/godot.zip" -d "$download_dir/godot-bin"
godot_bin="$download_dir/godot-bin/Godot_v4.7.2-stable_linux.x86_64"
chmod +x "$godot_bin"
template_dir="$HOME/.local/share/godot/export_templates/4.7.2.stable"
mkdir -p "$template_dir" build/web
unzip -o -j -q "$download_dir/templates.tpz" templates/web_nothreads_release.zip -d "$template_dir"
"$godot_bin" --headless --path . --editor --import --quit
"$godot_bin" --headless --path . --export-release Web build/web/index.html
npm run prepare:web
npm run test:serving
