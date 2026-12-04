"""Gate: every pixel of every derived PNG is on the 16-colour palette or alpha 0."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402


def _hex(r, g, b):
    return "#%02x%02x%02x" % (r, g, b)


def check_file(path, allowed):
    """Return failure lines. Empty means the file passes."""
    width, height, rgba = png_io.read_png(path)
    lines = []
    for y in range(height):
        row = y * width * 4
        for x in range(width):
            i = row + x * 4
            r, g, b, a = rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]
            if a == 0:
                continue
            if a != 255:
                lines.append("%s pixel (%d, %d) colour %s alpha %d" % (path, x, y, _hex(r, g, b), a))
            elif (r, g, b) not in allowed:
                lines.append("%s pixel (%d, %d) colour %s" % (path, x, y, _hex(r, g, b)))
            if len(lines) >= 8:
                return lines
    return lines


def walk(root):
    if os.path.isfile(root):
        yield root
        return
    for folder, _dirs, files in os.walk(root):
        for name in sorted(files):
            if name.lower().endswith(".png"):
                yield os.path.join(folder, name)


def main(argv):
    if len(argv) != 2:
        print("usage: palette_lock.py <folder-or-file>", file=sys.stderr)
        return 2
    colours = png_io.read_palette()
    allowed = {(r, g, b) for _name, r, g, b in colours}
    failures = []
    pack = []
    for path in walk(argv[1]):
        if png_io.is_pack(path):
            pack.append(path)
            continue
        try:
            failures.extend(check_file(path, allowed))
        except (OSError, ValueError) as error:
            failures.append("%s unreadable: %s" % (path, error))
    for path in pack:
        print("pack needs remap: %s" % path)
    for line in failures:
        print(line)
    if not pack and not failures:
        print("palette lock: every checked pixel is on the palette or alpha 0")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
