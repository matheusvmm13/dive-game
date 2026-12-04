"""Set `icon` (cards, tools) and `sprite` (relics) in assets/data from the accepted sprites (S4-08).

Hand edit of the .tres text: the Godot MCP is not connected (logged in BUILD_NOTES). Safe to rerun.
A relic without a sprite of its own keeps no sprite (the fallback is the hidden relic sprite).
"""

import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))

GROUPS = (
    ("cards", "icon", "sprites/cards/card_%s_48.png"),
    ("tools", "icon", "sprites/tools/tool_%s_48.png"),
    ("relics", "sprite", "sprites/relics/relic_%s_64.png"),
)


def resource_id(text):
    return re.search(r'^id = &"([a-z_0-9]+)"', text, flags=re.M).group(1)


def main():
    count = 0
    for folder, prop, pattern in GROUPS:
        base = os.path.join(ROOT, "assets", "data", folder)
        for name in sorted(os.listdir(base)):
            if not name.endswith(".tres"):
                continue
            path = os.path.join(base, name)
            text = open(path, encoding="utf-8").read()
            rel = "assets/" + pattern % resource_id(text)
            if not os.path.exists(os.path.join(ROOT, rel)):
                continue
            text = re.sub(r'\[ext_resource type="Texture2D"[^\n]*\n', "", text)
            text = re.sub(r"^%s = [^\n]*\n" % prop, "", text, flags=re.M)
            script = re.search(r'\[ext_resource type="Script"[^\n]*\n', text).group(0)
            texture = '[ext_resource type="Texture2D" path="res://%s" id="2_sprite"]\n' % rel
            text = text.replace(script, script + texture, 1)
            text = text.rstrip("\n") + '\n%s = ExtResource("2_sprite")\n' % prop
            open(path, "w", encoding="utf-8").write(text)
            count += 1
    print("resources updated: %d" % count)
    return 0


if __name__ == "__main__":
    sys.exit(main())
