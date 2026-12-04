"""Set `sprite` and `stand_point` in assets/data/tiles/*.tres from the ledge kit output (S4-07).

Hand edit of the .tres text: the Godot MCP is not connected (logged in BUILD_NOTES). Safe to rerun.
"""

import json
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
TILES = os.path.join(ROOT, "assets", "data", "tiles")


def main():
    stands = json.load(open(os.path.join(ROOT, "scripts", "art", "ledge_stands.json"), encoding="utf-8"))
    count = 0
    for name in sorted(os.listdir(TILES)):
        if not name.endswith(".tres"):
            continue
        tile = name[:-5]
        sprite = "ledge_%s_64.png" % tile
        stand = stands[sprite]
        path = os.path.join(TILES, name)
        text = open(path, encoding="utf-8").read()
        text = re.sub(r'\[ext_resource type="Texture2D"[^\n]*\n', "", text)
        text = re.sub(r"^(sprite|stand_point) = [^\n]*\n", "", text, flags=re.M)
        marker = '[ext_resource type="Script" path="res://src/data/TileDef.gd" id="1"]\n'
        texture = '[ext_resource type="Texture2D" path="res://assets/sprites/ledges/%s" id="2_sprite"]\n' % sprite
        text = text.replace(marker, marker + texture)
        text = text.rstrip("\n") + '\nsprite = ExtResource("2_sprite")\nstand_point = Vector2i(%d, %d)\n' % (stand[0], stand[1])
        open(path, "w", encoding="utf-8").write(text)
        count += 1
    print("tiles updated: %d" % count)
    return 0


if __name__ == "__main__":
    sys.exit(main())
