"""Map a pack layer by brightness rank onto a stratum ramp (ART_BIBLE section 2.5)."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402


def luminance(r, g, b):
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def main(argv):
    if len(argv) not in (4, 5) or (len(argv) == 5 and argv[4] != "dark"):
        print("usage: ramp_swap.py <in> <out> <stratum> [dark]", file=sys.stderr)
        return 2
    ramps = png_io.read_ramps()
    stratum = argv[3].strip().lower()
    if stratum not in ramps:
        print("unknown stratum %s" % argv[3], file=sys.stderr)
        return 2
    named = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}
    ramp = [named[name] for name in ramps[stratum]]
    if len(argv) == 5:
        ramp = ramp[:3]
    width, height, rgba = png_io.read_png(argv[1])
    seen = {}
    for i in range(0, len(rgba), 4):
        if rgba[i + 3] == 0:
            continue
        colour = (rgba[i], rgba[i + 1], rgba[i + 2])
        seen.setdefault(colour, luminance(*colour))
    ordered = sorted(seen, key=lambda colour: seen[colour])
    slots = {}
    if ordered:
        last = len(ordered) - 1
        for index, colour in enumerate(ordered):
            rank = 0 if last == 0 else int(round(index * (len(ramp) - 1) / last))
            slots[colour] = ramp[rank]
    out = bytearray(len(rgba))
    for i in range(0, len(rgba), 4):
        if rgba[i + 3] == 0:
            continue
        colour = slots[(rgba[i], rgba[i + 1], rgba[i + 2])]
        out[i], out[i + 1], out[i + 2] = colour
        out[i + 3] = 255
    png_io.write_png(argv[2], width, height, bytes(out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
