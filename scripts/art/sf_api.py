"""Sprite Fusion HTTP API client for the art slices (used when the MCP is not connected).

Standard library only. The key comes from the environment variable SPRITE_FUSION_API_KEY and is
never printed or written. Palette colours come from ART_BIBLE section 2.1 through png_io.

  python3 -I scripts/art/sf_api.py credits
  python3 -I scripts/art/sf_api.py generate --prompt-file P --size 64 --count 1 --raw-dir DIR
  python3 -I scripts/art/sf_api.py snap --asset-id ID --out PATH
  python3 -I scripts/art/sf_api.py snap --file PATH --out PATH

Each command prints one JSON object. `generate` downloads every output to DIR as
<request_id>_<index>.png and does not retry: a stream that ends early is reported, because an
output may already be saved and charged (API guide).
"""

import argparse
import base64
import json
import os
import sys
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402

BASE = "https://www.spritefusion.com/api/v1"
GAME_TAG = "no-oxygen-included"
AGENT = "no-oxygen-included-art/1.0"


def _key():
    key = os.environ.get("SPRITE_FUSION_API_KEY", "")
    if not key:
        print(json.dumps({"error": "SPRITE_FUSION_API_KEY is not set"}))
        sys.exit(2)
    return key


def _palette_colours():
    return ["#%02x%02x%02x" % (r, g, b) for _name, r, g, b in png_io.read_palette()]


def _request(path, body=None, method=None):
    data = None if body is None else json.dumps(body).encode("utf-8")
    request = urllib.request.Request(BASE + path, data=data, method=method or ("POST" if data else "GET"))
    request.add_header("Authorization", "Bearer " + _key())
    request.add_header("User-Agent", AGENT)
    if data is not None:
        request.add_header("Content-Type", "application/json")
    return request


def _fail(error):
    detail = ""
    if isinstance(error, urllib.error.HTTPError):
        detail = error.read().decode("utf-8", "replace")[:500]
    print(json.dumps({"error": "http", "status": getattr(error, "code", None), "detail": detail}))
    return 1


def credits():
    try:
        with urllib.request.urlopen(_request("/credits"), timeout=30) as response:
            print(response.read().decode("utf-8"))
    except urllib.error.URLError as error:
        return _fail(error)
    return 0


def _download(url, path):
    request = urllib.request.Request(url, headers={"User-Agent": AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        data = response.read()
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "wb") as handle:
        handle.write(data)


def generate(args):
    prompt = open(args.prompt_file, encoding="utf-8").read().strip()
    body = {
        "operation": "generate",
        "prompt": prompt,
        "size": args.size,
        "tags": [GAME_TAG],
        "palette": {"colors": _palette_colours()},
    }
    if args.count:
        body["count"] = args.count
    summary = {"request_id": None, "reserved": None, "remaining": None, "status": None, "outputs": []}
    try:
        with urllib.request.urlopen(_request("/generate", body), timeout=600) as response:
            for raw in response:
                line = raw.decode("utf-8", "replace").strip()
                if not line.startswith("data:"):
                    continue
                event = json.loads(line[5:].strip())
                kind = event.get("type")
                if kind == "started":
                    summary["request_id"] = event.get("request_id")
                    summary["reserved"] = event.get("credits", {}).get("reserved")
                elif kind == "output":
                    asset = event.get("asset", {})
                    index = event.get("index", len(summary["outputs"]))
                    local = os.path.join(args.raw_dir, "%s_%d.png" % (summary["request_id"], index))
                    _download(asset["assetUrl"], local)
                    summary["outputs"].append({
                        "index": index,
                        "asset_id": asset.get("id"),
                        "url": asset.get("assetUrl"),
                        "width": asset.get("width"),
                        "height": asset.get("height"),
                        "raw": local,
                    })
                elif kind == "completed":
                    summary["status"] = event.get("status")
                    summary["remaining"] = event.get("credits", {}).get("remaining")
                    if event.get("error"):
                        summary["error"] = event["error"]
    except urllib.error.URLError as error:
        summary["http_error"] = _fail(error)
    if summary["status"] is None:
        summary["status"] = "stream_interrupted"
    print(json.dumps(summary, indent=1))
    return 0 if summary["status"] == "succeeded" else 1


def snap(args):
    if args.asset_id:
        source = {"asset_id": args.asset_id}
    else:
        encoded = base64.b64encode(open(args.file, "rb").read()).decode("ascii")
        source = {"data_url": "data:image/png;base64," + encoded}
    body = {"inputs": [source], "palette": {"colors": _palette_colours()}, "mode": args.mode}
    try:
        with urllib.request.urlopen(_request("/palette-snaps", body), timeout=120) as response:
            data = response.read()
    except urllib.error.URLError as error:
        return _fail(error)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "wb") as handle:
        handle.write(data)
    print(json.dumps({"snapped": args.out, "bytes": len(data)}))
    return 0


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("credits")
    gen = sub.add_parser("generate")
    gen.add_argument("--prompt-file", required=True)
    gen.add_argument("--size", type=int, required=True)
    gen.add_argument("--count", type=int, default=0)
    gen.add_argument("--raw-dir", required=True)
    snp = sub.add_parser("snap")
    snp.add_argument("--asset-id")
    snp.add_argument("--file")
    snp.add_argument("--out", required=True)
    snp.add_argument("--mode", default="nearest")
    args = parser.parse_args(argv[1:])
    if args.command == "credits":
        return credits()
    if args.command == "generate":
        return generate(args)
    if not args.asset_id and not args.file:
        parser.error("snap needs --asset-id or --file")
    return snap(args)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
