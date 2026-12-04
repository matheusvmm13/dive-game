"""Set `palette` (the ramp), `backdrop`, `silhouette` and `props` in assets/data/strata/*.tres (S4-09).

Hand edit of the .tres text: the Godot MCP is not connected (logged in BUILD_NOTES). Safe to rerun.
"""

import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
STRATA = os.path.join(ROOT, "assets", "data", "strata")
SPRITES = os.path.join(ROOT, "assets", "sprites")

PROPS = {
    "shallows": ("satellite_dish", "water_tank", "bus_stop_sign"),
    "streets": ("phone_booth", "traffic_light", "shopping_trolley"),
    "tunnels": ("station_sign", "ticket_gate", "escalator"),
    "foundations": ("pump_valve", "generator", "server_rack"),
    "vault": ("tape_shelf", "door_wheel", "climate_display"),
}


def one(pattern):
    found = sorted(glob.glob(os.path.join(SPRITES, pattern)))
    if len(found) != 1:
        raise SystemExit("expected one file for %s, found %d" % (pattern, len(found)))
    return "res://" + os.path.relpath(found[0], ROOT).replace(os.sep, "/")


def main():
    ramps = png_io.read_ramps()
    named = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}
    for name in sorted(os.listdir(STRATA)):
        if not name.endswith(".tres"):
            continue
        path = os.path.join(STRATA, name)
        text = open(path, encoding="utf-8").read()
        stratum = re.search(r'^id = &"([a-z]+)"', text, flags=re.M).group(1)
        text = re.sub(r'\[ext_resource type="Texture2D"[^\n]*\n', "", text)
        text = re.sub(r"^(palette|backdrop|silhouette|props) = [^\n]*\n", "", text, flags=re.M)
        paths = [("backdrop", one("backdrops/backdrop_%s_far_*.png" % stratum)), ("silhouette", one("backdrops/backdrop_%s_silhouette_*.png" % stratum))]
        prop_paths = [one("props/prop_%s_%s_*.png" % (stratum, prop)) for prop in PROPS[stratum]]
        ids = {}
        lines = ""
        for index, (key, res) in enumerate(paths + [("prop%d" % i, p) for i, p in enumerate(prop_paths)]):
            ids[key] = "%d_tex" % (index + 2)
            lines += '[ext_resource type="Texture2D" path="%s" id="%s"]\n' % (res, ids[key])
        marker = re.search(r'\[ext_resource type="Script"[^\n]*\n', text).group(0)
        text = text.replace(marker, marker + lines, 1)
        colours = []
        for colour in ramps[stratum]:
            r, g, b = named[colour]
            colours += ["%.6f" % (r / 255), "%.6f" % (g / 255), "%.6f" % (b / 255), "1"]
        extra = "palette = PackedColorArray(%s)\n" % ", ".join(colours)
        extra += 'backdrop = ExtResource("%s")\nsilhouette = ExtResource("%s")\n' % (ids["backdrop"], ids["silhouette"])
        extra += "props = Array[Texture2D]([%s])\n" % ", ".join('ExtResource("%s")' % ids["prop%d" % i] for i in range(3))
        text = text.rstrip("\n") + "\n" + extra
        open(path, "w", encoding="utf-8").write(text)
        print(name, "ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
