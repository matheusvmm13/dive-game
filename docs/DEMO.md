# How to run a milestone demo

The builder stops after each milestone. It writes a demo file `docs/demo/M<N>.md`. The owner plays the demo in the Godot editor. Then the owner replies `continue`. [ROADMAP.md](ROADMAP.md) gives the demo script for each milestone. [GATES.md](GATES.md) defines the demo gate (G3).

A demo needs no Web build and no extra script. The Godot 4.7.2 editor is sufficient.

At the M4 and M5 demos only, the owner judges the look against [ART_BIBLE.md](ART_BIBLE.md) (section 15 is the checklist) and finds the source of each sprite in [ASSET_REGISTRY.md](ASSET_REGISTRY.md). The M4 demo starts with `docs/evidence/M4/board.png`.

## 1. Open the project

1. Start Godot 4.7.2. Do not use a different version.
2. In the Project Manager, select Import. Select the file `project.godot` in the repository root. Then select Open.
3. Wait until the import of the assets stops. The FileSystem dock shows `res://`.
4. Check out the milestone branch before you open the project. The demo file names the branch.

## 2. Run the demo

| To run | Do this |
| :--- | :--- |
| The main scene | Press F5 (macOS: Cmd+B), or select Run Project at the top right. |
| One scene | Select the scene file in the FileSystem dock. Open it (double-click). Press F6 (macOS: Cmd+R) for Run Current Scene. |
| With run arguments | Open Debug > Customize Run Instances. Turn on "Enable Multiple Instances" only if the demo file says so. Type the arguments in "Main Run Args", for example `--seed=7` or `--demo`. Select OK. Then run the main scene or the current scene. |
| Stop the game | Press F8 (macOS: Cmd+.), or close the game window. |
| Read errors | Open the Debugger panel at the bottom. The Errors tab must be empty after the demo. |
| See save files | Project > Open User Data Folder. The run save is `run.json` and the profile is `profile.json` (from M2). |

On a laptop, the F-keys may need the Fn key. The editor menus show the shortcut of each command; use the menu if a key does not work. This file names F5 and F6 for the main scene and the current scene on all systems.

Remove the run arguments after the demo. Old arguments change the next run.

### 2.1 Reset step (a fresh profile)

Some demo steps need a fresh profile, for example "Lesson 1 opens on first launch". The game keeps its saves in the Godot user data folder (`user://`). The project does not use a custom user folder, so the folder is:

| System | Folder |
| :--- | :--- |
| macOS | `~/Library/Application Support/Godot/app_userdata/<project name>/` |
| Windows | `%APPDATA%\Godot\app_userdata\<project name>\` |
| Linux | `~/.local/share/godot/app_userdata/<project name>/` |

`<project name>` is the `config/name` value in `project.godot`: `Trench Shift` before M1, `No Oxygen Included` from slice S1-03. The editor menu Project > Open User Data Folder opens the right folder.

Owner: stop the game. In that folder, delete each of these files that exists: `tutorial.cfg` (the Training flag, before M2), `profile.json` and `run.json` (from M2). Then run the demo step.

Builder: deleting the owner's save files is stop rule 6, so the builder deletes nothing. Before its own run of the demo steps, it renames each of these files to `<name>.demo-bak`. After the run, it removes the files that the run made and renames the `.demo-bak` files back. It records both renames in BUILD_NOTES (Rulings).

## 3. Reply to the builder

- Play each step of "What to try" in the demo file.
- If all steps work, reply `continue`. The builder then starts the next milestone.
- If a step does not work, reply with the step number and what you saw. Do not reply `continue`. The builder fixes the problem on the same branch, runs gate G2 again, updates the demo file and stops again.
- If you want a change that is not a bug, write it as a ruling ("change X, because Y"). The builder records it in [BUILD_NOTES.md](BUILD_NOTES.md) under "Rulings".

## 4. Template for docs/demo/M<N>.md

The builder copies this template. It fills in every field. A field with no content says "none".

```markdown
# Demo M<N>: <milestone name>

- Milestone: M<N>
- Date: <YYYY-MM-DD>
- Branch: m<N>-<slug>
- Draft pull request: <link>
- Scene to open: <res:// path, or "main scene (F5)">
- How to run: <F5 or F6, and the steps before it>
- Run arguments: <for example --seed=7, or none>

## What to try

1. <action> - Expected: <result>
2. <action> - Expected: <result>
3. ...

## Builder check

The builder ran each step of "What to try" once before it wrote this file (headless or through the MCP runtime).

| Step | How the builder ran it | Result |
| :-: | :--- | :--- |
| 1 | <headless command, or MCP calls such as game_start, simulated input, runtime screenshot> | <works, or what failed; "not run: <reason>"> |

## What is not done yet

- <feature that a later milestone adds, with the milestone id>

## Known issues

- <issue, the slice that will fix it, or "none">

## Belt-size table (M6 only; else delete this section)

| Stratum | 5-slot careful-bot rate | 4-slot careful-bot rate | Band |
| :--- | :-: | :-: | :-: |
| 1 Shallows | <W>% | <W>% | 90-100% |
| ... | | | |

Owner decision: 5 or 4 slots.

## Tag command (M7 only; else delete this section)

After the merge of the M7 pull request, the owner (never the builder) runs: `git tag v1 <merge commit>`, then `git push origin v1`.

## Gate results

| Gate | Command | Result | Summary |
| :--- | :--- | :--- | :--- |
| G0 | bash scripts/gates.sh g0 M<N> | PASS or FAIL | <one line> |
| G1 | bash scripts/gates.sh g1 M<N> | PASS or FAIL | <one line, list the WARN lines> |
| G2 | bash scripts/gates.sh g2 M<N> | PASS or FAIL | <one line, sweep numbers if any> |

## Evidence links

- [tests](../evidence/M<N>/tests.txt)
- [MCP audit excerpt](../evidence/M<N>/mcp-audit.txt)
- <one link per screenshot or file of the milestone evidence list>

## Owner reply

Reply `continue`, or list the step numbers that failed.
```
