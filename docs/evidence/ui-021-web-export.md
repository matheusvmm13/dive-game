# REQ-UI-021: Web export

Status: **not yet verified in a browser.** The export needs the Godot 4.7.2 Web export templates, which are not installed on the builder machine. Installing them is a download outside the repository, so the builder did not do it (stop rule 5).

## What was done (S7-07)

- `export_presets.cfg`: `exclude_filter` gained `src/dev/*` (R-31) and, in the PR review, `assets/music/*` (the tracked music duplicate, unused by code). `addons/*`, `tests/*`, `docs/*`, `scripts/*`, `.github/*` were already excluded.
- `Shell.gd`: the `--demo` flag loads `res://src/dev/DemoDriver.gd` by path only when the file exists, and never on the `web` feature. No script outside `src/dev/` names `DemoDriver` any more, so the export has no dangling reference.
- Pack check without the template: `godot --headless --export-pack "Web"` builds an 18.8 MB pack with no `src/dev/` path; the game boots from that pack with no error. Log in `docs/evidence/M7/web-export.txt`.

## What the owner does

1. Godot > Editor > Manage Export Templates > install 4.7.2.
2. `bash scripts/export_web.sh` (expect `Built build/web`).
3. `python3 -m http.server 8060 --directory build/web`, open `http://127.0.0.1:8060/index.html` in a browser.
4. Start a run, play one turn, reload the page, open the Codex: the profile must still be there (the browser keeps `user://` in IndexedDB).
5. Write the result here:

| Date | Browser | Builds | Opens | Starts a run | Saves | Notes |
| :--- | :--- | :-: | :-: | :-: | :-: | :--- |
|  |  |  |  |  |  |  |
