#!/usr/bin/env bash
# Exports the Web build to build/web (single-threaded, so it needs no special
# server headers). Needs the Godot 4.7.2 export templates (Editor > Manage
# Export Templates, or unzip templates/web_* from Godot_v4.7.2-stable_export_templates.tpz
# into ~/.local/share/godot/export_templates/4.7.2.stable/).
# Exit 2: no Godot binary found (TOOL MISSING line).
set -euo pipefail

cd "$(dirname "$0")/.."
export GODOT_MCP_RUNTIME=0 # keep the Godot MCP Toolkit runtime autoload off in headless runs
# Find Godot as scripts/gates.sh does: $GODOT, then godot on PATH, then /Applications/Godot*.app.
. scripts/gate_lib.sh
GODOT="$(find_godot)"
if [ -z "$GODOT" ]; then
	echo "TOOL MISSING: godot (install Godot 4.7.2 and set GODOT)" >&2
	exit 2
fi
export GODOT

rm -rf build/web
mkdir -p build/web
"$GODOT" --headless --import >/dev/null 2>&1 || true
"$GODOT" --headless --export-release "Web" build/web/index.html

echo "Built build/web. Serve it with:"
echo "  python3 -m http.server 8060 --directory build/web"
echo "then open http://127.0.0.1:8060/index.html"
