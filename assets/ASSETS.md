# Assets index

Everything under `assets/` is third-party art, audio or fonts. Pack art is loaded only through `src/ui/draw/PackArt.gd` (`root = res://assets/`); paths there are relative to this folder.

| Folder | Source | License | Used by |
|---|---|---|---|
| `fonts/` | Silkscreen, Press Start 2P, Atkinson Hyperlegible | SIL OFL (`OFL-*.txt`) | `UiKit.gd` |
| `sprites/diving/` | Ansimuz *Underwater Diving* | public domain (`public-license.txt`) | `PackArt` (`PNG/` only) |
| `sprites/grotto/` | Ansimuz *Super Grotto Escape* | CC0 (`public-license.pdf`) | `PackArt` (`Assets/Environment/Layers`, `Assets/Fx/Spritesheets`) |
| `sprites/fantasy/` | Ansimuz *Underwater Fantasy* | public domain (`public-license.pdf`) | `PackArt` (`seabed`, `sand` tile texture) |
| `music/grotto/` | Super Grotto Escape soundtrack | see `public-license.txt` | not wired; the game has no music playback |

Notes:

- `sprites/diving/` also keeps the pack's original `PSD/`, `GIF/`, `Sound/` and `code/` (demo page); none of them is read by the game.
- Godot `.import` files are tracked only for sheets `PackArt` loads. `.godot/` is ignored, so the editor regenerates the rest.
- Do not commit `.DS_Store`, `.idea/` or `.vscode/` (already in `.gitignore`).
