"""Value rule: a backdrop uses only the 3 darkest colours of its stratum ramp."""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
BACKDROPS = os.path.join(ROOT, "assets", "sprites", "backdrops")
LEDGES = os.path.join(ROOT, "assets", "sprites", "ledges")
MIN_RATIO = 3.0


def luminance(colour):
    channels = []
    for value in colour:
        c = value / 255.0
        channels.append(c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def check_ledges(failures):
    """The character is outlined in ink. The ledge top face next to the stand point must read against it at 3:1."""
    stands_path = os.path.join(ROOT, "scripts", "art", "ledge_stands.json")
    if not os.path.isdir(LEDGES) or not os.path.exists(stands_path):
        return 0
    stands = json.load(open(stands_path, encoding="utf-8"))
    ink = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}["ink"]
    checked = 0
    for name in sorted(stands):
        path = os.path.join(LEDGES, name)
        if not os.path.exists(path):
            failures.append("%s is in ledge_stands.json but missing" % name)
            continue
        width, _height, rgba = png_io.read_png(path)
        sx, sy = stands[name]
        checked += 1
        for x in range(sx - 3, sx + 4):
            i = (sy * width + x) * 4
            if rgba[i + 3] == 0:
                failures.append("%s has no top face at its stand point (%d, %d)" % (name, x, sy))
                break
            colour = (rgba[i], rgba[i + 1], rgba[i + 2])
            if colour != ink and contrast(colour, ink) < MIN_RATIO:
                failures.append("%s top face colour %s is below %.0f:1 against the character outline" % (name, colour, MIN_RATIO))
                break
    return checked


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
    ledges = check_ledges(failures)
    for line in failures:
        print(line)
    if not failures:
        print("value check: %d backdrop(s) use the dark end of their ramp" % checked)
        print("value check: %d ledge sprite(s) keep a 3:1 top surface against the character outline" % ledges)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
