# Shipping the Web build to itch.io

The game is Godot 4.7.2 exported to HTML5 (single-threaded, Compatibility renderer). Nothing here needs a separate web UI: `StageShell` fills whatever canvas the page gives it.

## Export

```bash
./scripts/export_web.sh        # needs the 4.7.2 Web export templates
cd build/web && zip -r ../trench-shift-web.zip .
```

Upload `trench-shift-web.zip` as an HTML5 project, tick **This file will be played in the browser**, and leave **SharedArrayBuffer support** off (the preset has `thread_support=false`, so itch needs no cross-origin headers).

## Embed settings that matter

| itch setting | Value | Why |
|---|---|---|
| Viewport dimensions | 540 x 960 (9:16), or 480 x 854 | The play column is a 270x480 canvas; the shell scales it by a whole number when it can, and always keeps 9:16. |
| Mobile friendly | on, orientation **portrait** | The project is portrait (`display/window/handheld/orientation=1`). |
| Fullscreen button | on | A phone user can fill the screen; the shell refits on resize. |
| Scrollbars | none | See below. |

## No scrollbars, no page gestures

- `html/canvas_resize_policy=2` (adaptive): the canvas always matches its parent, so the iframe is filled exactly and never overflows.
- `html/head_include` adds `html,body{overflow:hidden;touch-action:none;background:#002a3e}`: the page cannot scroll or pinch-zoom under a finger, and the area outside the canvas is the abyss blue (`PackPalette.ABYSS`), not browser white.
- `StageShell` is anchored full-rect with no `ScrollContainer`/`ScrollBar` anywhere (covered by `test_stage_shell`).

## Touch

- Godot emulates the mouse from touch (`input_devices/pointing/emulate_mouse_from_touch`), so every tap is a click on the 270x480 canvas; `StageShell` maps window pixels back to canvas pixels at any scale.
- Interactive controls are at least 22 canvas pixels square (`UiMetrics.MIN_TAP`), which is 44 px at the 2x phone reference density.
- Keycap hints (`1`-`5` on the belt) only show for a mouse and keyboard: `PointerHints` hides them as soon as a real touch is seen and the browser reports a touchscreen.

## Pixel crispness

The SubViewport and every canvas item use nearest filtering, the shell snaps to a whole-number scale when at least 85% of the exact fit survives, and the backdrop is drawn on the same pixel grid. Fonts are ASCII only (the Web export ships no system fonts).

## Smoke test before uploading

```bash
python3 -m http.server 8060 --directory build/web
```

Open `http://127.0.0.1:8060/index.html` in a desktop window and in a phone-sized responsive window; the column should fill the height, with no scrollbars and the abyss behind it.
