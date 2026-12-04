"""Run a list of Sprite Fusion `generate` jobs one by one under the credit cap.

Standard library only. The key comes from SPRITE_FUSION_API_KEY and is never printed or written.

  python3 -I scripts/art/sf_batch.py JOBS.json [--slice-max N] [--only NAME[,NAME]]

JOBS.json is a list of {"name", "out", "size", "subject", "note"}. For each job the script:
  1. adds up the Credits used column of the ledger and refuses a job whose worst-case price would
     take the spend over the cap (ASSETS 5.5) or over --slice-max;
  2. sends one `generate` request with count 1 and the palette of ART_BIBLE section 2.1;
  3. adds the ledger row before it does anything else;
  4. snaps the result to the palette when the raw file is off the palette (free), checks the lock,
     and adds a second ledger row for the snap.
It stops at the first failed request (stop rule 4 counts failures; do not loop).
"""

import argparse
import json
import os
import re
import shutil
import sys
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import png_io  # noqa: E402
import palette_lock  # noqa: E402
import sf_api  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
LEDGER = os.path.join(ROOT, "docs", "SPRITE_FUSION_LEDGER.md")
RAW = os.path.join(ROOT, ".build", "sf-raw")
CAP = 250
SPENT_BEFORE_CAP = 12
DATE = "2026-12-04"

BLOCK = (
    "Pixel art, native size {w}x{h}, transparent background, no anti-aliasing, "
    "1 px outline in #111215, light from the top left, 3 shades and 1 highlight per material. "
    "Use only these colours: #111215 #151015 #173542 #2b454f #184b4b #314e3f #4f5d42 #3a708e "
    "#699fad #9a9f87 #ede6cb #f5d893 #e8b26f #b6834c #704d2b #40231e. "
    "Dark, wet, weathered deep-sea look. Object is centred with 2 px padding. "
)


def ledger_total():
    total = 0
    for line in open(LEDGER, encoding="utf-8"):
        if not line.startswith("| 20"):
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) >= 11 and cells[8].isdigit():
            total += int(cells[8])
    return total


def worst_price(size):
    return 5 if size >= 96 else 3


def add_row(cells):
    text = open(LEDGER, encoding="utf-8").read().rstrip("\n")
    row = "| " + " | ".join(cells) + " |"
    open(LEDGER, "w", encoding="utf-8").write(text + "\n" + row + "\n")


def quoted(text):
    return '"' + text.replace('"', "'") + '"'


def anonymise(url):
    return re.sub(r"(pixel-art-assets/)[^/]+/", r"\1<account>/", url or "none")


def passes_lock(path):
    allowed = {(r, g, b) for _n, r, g, b in png_io.read_palette()}
    return not palette_lock.check_file(path, allowed)


def run_job(job, slice_max, slice_spent):
    size = job["size"]
    cost = worst_price(size)
    total = ledger_total()
    if total - SPENT_BEFORE_CAP + cost > CAP:
        print(json.dumps({"stop": "cap", "job": job["name"], "spent": total - SPENT_BEFORE_CAP}))
        return None
    if slice_max is not None and slice_spent + cost > slice_max:
        print(json.dumps({"stop": "slice-max", "job": job["name"], "slice_spent": slice_spent}))
        return None
    prompt = BLOCK.format(w=size, h=size) + job["subject"].strip()
    os.makedirs(RAW, exist_ok=True)
    prompt_file = os.path.join(RAW, "prompt.txt")
    open(prompt_file, "w", encoding="utf-8").write(prompt)
    args = argparse.Namespace(prompt_file=prompt_file, size=size, count=1, raw_dir=RAW)
    summary = {"request_id": None, "reserved": None, "remaining": None, "status": None, "outputs": []}
    body = {
        "operation": "generate",
        "prompt": prompt,
        "size": size,
        "count": 1,
        "tags": [sf_api.GAME_TAG],
        "palette": {"colors": sf_api._palette_colours()},
    }
    try:
        with urllib.request.urlopen(sf_api._request("/generate", body), timeout=600) as response:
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
                    local = os.path.join(RAW, "%s_%d.png" % (summary["request_id"], event.get("index", 0)))
                    sf_api._download(asset["assetUrl"], local)
                    summary["outputs"].append({"asset_id": asset.get("id"), "url": asset.get("assetUrl"), "raw": local})
                elif kind == "completed":
                    summary["status"] = event.get("status")
                    summary["remaining"] = event.get("credits", {}).get("remaining")
                    if event.get("error"):
                        summary["error"] = event["error"]
    except urllib.error.URLError as error:
        summary["http_error"] = str(getattr(error, "code", error))
    ok = summary["status"] == "succeeded" and summary["outputs"]
    used = summary["reserved"] if (ok and summary["reserved"] is not None) else 0
    out_path = os.path.join(ROOT, job["out"])
    rel = job["out"]
    asset_id = summary["outputs"][0]["asset_id"] if summary["outputs"] else "none"
    url = anonymise(summary["outputs"][0]["url"]) if summary["outputs"] else "none"
    note = job.get("note", "")
    notes = "%s API `generate`, `count` 1, `size` %d, tag `no-oxygen-included`, palette of the 16 colours passed." % (note, size)
    if not ok:
        notes += " Failed or interrupted (%s); credits refunded unless the account says otherwise." % summary.get("status")
    add_row([
        DATE, "`%s`" % (summary["request_id"] or "none"), "`generate`", quoted(prompt), "0",
        "`%s`" % asset_id, "`%s`" % rel, "`%s`" % url, str(used), "yes" if ok else "no", notes.strip(),
    ])
    if not ok:
        print(json.dumps(summary))
        return None
    raw_path = summary["outputs"][0]["raw"]
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    if passes_lock(raw_path):
        shutil.copyfile(raw_path, out_path)
        locked = "raw output already on the palette"
    else:
        snap_args = argparse.Namespace(asset_id=asset_id, file=None, out=out_path, mode="nearest")
        sf_api.snap(snap_args)
        locked = "snapped"
        add_row([
            DATE, "none", "`snap`",
            quoted("palette: the 16 colours of ART_BIBLE section 2.1, mode nearest, input asset `%s`" % asset_id),
            "0", "none (snap)", "`%s`" % rel, "none (saved locally)", "0", "yes", "Free operation.",
        ])
    print(json.dumps({"job": job["name"], "request_id": summary["request_id"], "credits": used,
                      "remaining": summary["remaining"], "lock": locked, "lock_ok": passes_lock(out_path)}))
    return used


def main(argv):
    parser = argparse.ArgumentParser()
    parser.add_argument("jobs")
    parser.add_argument("--slice-max", type=int, default=None)
    parser.add_argument("--only", default="")
    args = parser.parse_args(argv[1:])
    jobs = json.load(open(args.jobs, encoding="utf-8"))
    only = {name for name in args.only.split(",") if name}
    spent = 0
    for job in jobs:
        if only and job["name"] not in only:
            continue
        used = run_job(job, args.slice_max, spent)
        if used is None:
            return 1
        spent += used
    print(json.dumps({"batch_spent": spent, "cap_spent": ledger_total() - SPENT_BEFORE_CAP}))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
