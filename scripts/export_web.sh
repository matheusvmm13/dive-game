#!/usr/bin/env bash
# Exports the Web build to build/web (single-threaded, so it needs no special
# server headers). Needs the Godot 4.7.2 export templates (Editor > Manage
# Export Templates, or unzip templates/web_* from Godot_v4.7.2-stable_export_templates.tpz
# into ~/.local/share/godot/export_templates/4.7.2.stable/).
set -euo pipefail

cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

rm -rf build/web
mkdir -p build/web
"$GODOT" --headless --import >/dev/null 2>&1 || true
"$GODOT" --headless --export-release "Web" build/web/index.html

echo "Built build/web. Serve it with:"
echo "  python3 -m http.server 8060 --directory build/web"
echo "then open http://127.0.0.1:8060/index.html"
