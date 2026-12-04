"""Small PNG reader and writer. Standard library only. No other palette list."""

import os
import re
import struct
import zlib

_SIG = b"\x89PNG\r\n\x1a\n"
_BIBLE = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "..", "docs", "ART_BIBLE.md"))

PACK_MARKERS = (
    "underwater-diving-files",
    "Super Grotto Escape Files",
    "underwater-fantasy-files",
    "/diving/",
    "/fantasy/",
)


def read_palette(path=None):
    """The 16 colours of ART_BIBLE section 2.1, as (name, r, g, b) in table order."""
    text = open(path or _BIBLE, encoding="utf-8").read()
    start = text.find("### 2.1 ")
    if start < 0:
        raise ValueError("ART_BIBLE section 2.1 not found")
    end = text.find("\n### ", start + 4)
    block = text[start:end if end > 0 else None]
    colours = []
    for line in block.splitlines():
        match = re.search(r"\|\s*([a-z0-9-]+)\s*\|\s*`#([0-9A-Fa-f]{6})`", line)
        if not match:
            continue
        hex_text = match.group(2)
        colours.append((match.group(1), int(hex_text[0:2], 16), int(hex_text[2:4], 16), int(hex_text[4:6], 16)))
    if len(colours) != 16:
        raise ValueError("palette table has %d colours, expected 16" % len(colours))
    return colours


def read_ramps(path=None):
    """Stratum ramps of ART_BIBLE section 2.5. Name -> list of palette colour names, dark to light."""
    text = open(path or _BIBLE, encoding="utf-8").read()
    start = text.find("### 2.5 ")
    if start < 0:
        raise ValueError("ART_BIBLE section 2.5 not found")
    end = text.find("\n## ", start + 4)
    block = text[start:end if end > 0 else None]
    ramps = {}
    for line in block.splitlines():
        if not line.startswith("|") or "Stratum" in line or ":---" in line:
            continue
        cells = [cell.strip().strip("`") for cell in line.strip().strip("|").split("|")]
        if len(cells) < 2:
            continue
        names = re.findall(r"[a-z][a-z0-9-]*", cells[1])
        if names:
            ramps[cells[0].strip().lower()] = names
    return ramps


def is_pack(path):
    text = path.replace("\\", "/")
    if not text.startswith("/"):
        text = "/" + text
    for marker in PACK_MARKERS:
        if marker in text:
            return True
    return False


def read_png(path):
    """Return (width, height, rgba_bytes). rgba is 4 bytes per pixel, row-major."""
    data = open(path, "rb").read()
    if not data.startswith(_SIG):
        raise ValueError("not a png: %s" % path)
    pos = len(_SIG)
    ihdr = None
    idat = b""
    palette = None
    trns = None
    while pos + 8 <= len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        tag = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            ihdr = chunk
        elif tag == b"PLTE":
            palette = chunk
        elif tag == b"tRNS":
            trns = chunk
        elif tag == b"IDAT":
            idat += chunk
        elif tag == b"IEND":
            break
    if ihdr is None or not idat:
        raise ValueError("png missing image data: %s" % path)
    width, height, depth, colour, _comp, _filter, interlace = struct.unpack(">IIBBBBB", ihdr)
    if interlace != 0:
        raise ValueError("interlaced png is not supported: %s" % path)
    if depth != 8:
        raise ValueError("bit depth %d is not supported: %s" % (depth, path))
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}.get(colour)
    if channels is None:
        raise ValueError("colour type %d is not supported: %s" % (colour, path))
    raw = zlib.decompress(idat)
    stride = width * channels
    rows = []
    cursor = 0
    previous = bytearray(stride)
    for _y in range(height):
        filter_type = raw[cursor]
        cursor += 1
        scan = bytearray(raw[cursor:cursor + stride])
        cursor += stride
        _unfilter(filter_type, scan, previous, channels)
        previous = scan
        rows.append(scan)
    return width, height, _to_rgba(rows, width, colour, palette, trns)


def write_png(path, width, height, rgba):
    """Write an 8-bit RGBA png. rgba is width*height*4 bytes."""
    if len(rgba) != width * height * 4:
        raise ValueError("rgba length does not match the size")
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        start = y * width * 4
        raw.extend(rgba[start:start + width * 4])

    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = _SIG + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    folder = os.path.dirname(path)
    if folder:
        os.makedirs(folder, exist_ok=True)
    with open(path, "wb") as handle:
        handle.write(png)


def _unfilter(filter_type, scan, previous, channels):
    if filter_type == 0:
        return
    for i in range(len(scan)):
        left = scan[i - channels] if i >= channels else 0
        up = previous[i]
        if filter_type == 1:
            scan[i] = (scan[i] + left) & 255
        elif filter_type == 2:
            scan[i] = (scan[i] + up) & 255
        elif filter_type == 3:
            scan[i] = (scan[i] + ((left + up) // 2)) & 255
        elif filter_type == 4:
            up_left = previous[i - channels] if i >= channels else 0
            scan[i] = (scan[i] + _paeth(left, up, up_left)) & 255
        else:
            raise ValueError("png filter %d is not supported" % filter_type)


def _paeth(left, up, up_left):
    estimate = left + up - up_left
    da = abs(estimate - left)
    db = abs(estimate - up)
    dc = abs(estimate - up_left)
    if da <= db and da <= dc:
        return left
    if db <= dc:
        return up
    return up_left


def _to_rgba(rows, width, colour, palette, trns):
    out = bytearray()
    alphas = None
    if colour == 3 and trns:
        alphas = list(trns)
    for row in rows:
        for x in range(width):
            if colour == 6:
                i = x * 4
                out.extend(row[i:i + 4])
            elif colour == 2:
                i = x * 3
                out.extend(row[i:i + 3])
                out.append(255)
            elif colour == 0:
                value = row[x]
                out.extend((value, value, value, 255))
            elif colour == 4:
                i = x * 2
                value = row[i]
                out.extend((value, value, value, row[i + 1]))
            else:
                index = row[x]
                base = index * 3
                if palette is None or base + 3 > len(palette):
                    raise ValueError("indexed png has no palette entry")
                alpha = 255
                if alphas is not None and index < len(alphas):
                    alpha = alphas[index]
                out.extend((palette[base], palette[base + 1], palette[base + 2], alpha))
    return bytes(out)
