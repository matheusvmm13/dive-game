"""Map colours with an explicit map file. Unlisted opaque colours stay as they are."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402


def load_map(path, named):
    mapping = {}
    for raw in open(path, encoding="utf-8"):
        line = raw.strip()
        if not line or line.startswith(";"):
            continue
        parts = line.split()
        if len(parts) != 2:
            raise ValueError("map line needs two colours: %s" % raw.rstrip())
        mapping[_colour(parts[0], named)] = _colour(parts[1], named)
    return mapping


def _colour(text, named):
    key = text.lower().lstrip("#")
    if key in named:
        return named[key]
    if len(key) != 6 or any(ch not in "0123456789abcdef" for ch in key):
        raise ValueError("unknown colour %s" % text)
    return (int(key[0:2], 16), int(key[2:4], 16), int(key[4:6], 16))


def main(argv):
    if len(argv) != 4:
        print("usage: recolour.py <in> <out> <map>", file=sys.stderr)
        return 2
    named = {name: (r, g, b) for name, r, g, b in png_io.read_palette()}
    mapping = load_map(argv[3], named)
    width, height, rgba = png_io.read_png(argv[1])
    out = bytearray(rgba)
    for i in range(0, len(out), 4):
        if out[i + 3] == 0:
            continue
        src = (out[i], out[i + 1], out[i + 2])
        if src in mapping:
            out[i], out[i + 1], out[i + 2] = mapping[src]
        out[i + 3] = 255
    png_io.write_png(argv[2], width, height, bytes(out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
