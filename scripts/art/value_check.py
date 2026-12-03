"""Value rule: a backdrop uses only the 3 darkest colours of its stratum ramp."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
BACKDROPS = os.path.join(ROOT, "assets", "sprites", "backdrops")


def main(_argv):
    if not os.path.isdir(BACKDROPS):
        print("value check: no backdrop folder yet")
        return 0
    named = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}
    ramps = png_io.read_ramps()
    failures = []
    checked = 0
    for name in sorted(os.listdir(BACKDROPS)):
        if not name.startswith("backdrop_") or not name.endswith(".png"):
            continue
        stratum = name.split("_")[1]
        ramp = ramps.get(stratum)
        if ramp is None:
            failures.append("%s names no stratum ramp" % name)
            continue
        allowed = {named[colour] for colour in ramp[:3]}
        _w, _h, rgba = png_io.read_png(os.path.join(BACKDROPS, name))
        checked += 1
        for i in range(0, len(rgba), 4):
            if rgba[i + 3] == 0:
                continue
            colour = (rgba[i], rgba[i + 1], rgba[i + 2])
            if colour not in allowed:
                failures.append("%s uses a colour outside the 3 darkest ramp colours" % name)
                break
    for line in failures:
        print(line)
    if not failures:
        print("value check: %d backdrop(s) use the dark end of their ramp" % checked)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
