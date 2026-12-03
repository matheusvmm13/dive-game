# Setup

This file is a one-time checklist for the owner. Do each step. Run its check. The builder reads this file when a tool is missing.

**Stop rule.** If an MCP server is not connected, the builder stops (stop rule 1: an external blocker). It tells you which check of this file failed. It does not hand-write scenes or skip the art step to work around it.

## 1. Checklist

| # | Step | Check (expected result) |
| :-: | :--- | :--- |
| 1 | Install Godot 4.7.2 (standard build, not .NET). Put the path in `GODOT`, or put `godot` on `PATH`, or put the app in `/Applications`. | `"$GODOT" --version` prints a line that starts with `4.7.2`. |
| 2 | Install Node.js 22 or newer. | `node --version` prints `v22` or higher. |
| 3 | Open the project in the Godot editor. Install the Godot MCP Toolkit (section 2). Enable it in Project > Project Settings > Plugins. | The Output panel shows `[MCPServer] listening on 127.0.0.1:6550` (the port is in the range 6550-6560). |
| 4 | Write `.mcp.json`: Project > Tools > MCP Toolkit > Write .mcp.json. | `.mcp.json` is in the project root. It has an entry named `godot-mcp-toolkit`. |
| 5 | Confirm the dock. Keep the editor open with the plugin active while the builder works. | The MCP Toolkit dock says "listening". |
| 6 | Turn off the update check and the self-update (section 2). | Both settings read `off` in Project Settings. |
| 7 | Connect the Sprite Fusion MCP and sign in (section 4). | The MCP client lists the Sprite Fusion tools of [ASSETS.md](ASSETS.md) section 5.4. |
| 8 | Download the ansimuz music. Put the files and the license file in `assets/audio/music/`. The files stay on your machine: the license asks for credit, so the repo does not hold them. `.gitignore` keeps every file of that folder out of git, except its `README.md`. | The folder holds the music files and the license file. `git status` does not list them. Without them the game has no music and no error (slice S7-03 builds that path). |
| 9 | Nothing to do for `.cursor/mcp.json`: slice S0-02 writes it with the `godot-mcp-toolkit` entry of `.mcp.json` and commits both files (they hold no token). `npx spritefusion setup` (section 4) adds the Sprite Fusion entry for Cursor. | After S0-02, Cursor lists both servers as connected. |
| 10 | Install the Godot 4.7.2 export templates for Web (needed at M7, see `scripts/export_web.sh`). | Editor > Manage Export Templates shows 4.7.2 as installed. |
| 11 | Install the GitHub CLI and log in, so the builder can open draft pull requests (`gh pr create --draft`). | `gh auth status` says that you are logged in. |

## 2. Godot MCP Toolkit

Source: <https://github.com/NPGameDev/godot-mcp-toolkit> (README read on 2026-12-02). The owner uses this MCP.

- **What it is.** A Godot 4.2+ editor plugin. It runs on desktop only. It gives the builder scene, node, script, resource, tilemap, animation, audio, playtest and debug tools. The full tool list is in the `godot-mcp-server` docs: <https://github.com/NPGameDev/godot-mcp-server/blob/main/docs/tool-reference/README.md>.
- **Install.** Use the Asset Store tab of Godot 4.7 (search "Godot MCP Toolkit"), or take a GitHub release into `addons/`. Vendor the addon at one pinned version. Never edit it. Check the LICENSE file of the release before you commit it.
- **Bridge.** The client starts `@npgamedev/godot-mcp-server` with `npx -y`. This needs Node.js 22 or newer.
- **Client config.** The plugin writes `.mcp.json` (step 4). On Windows the command is `cmd /c npx ...`. Cursor needs the same entry in `.cursor/mcp.json`.
- **Editor must be open.** The plugin only works while the editor runs with the plugin active.
- **Headless runs.** Set `GODOT_MCP_RUNTIME=0` for every other run of the editor binary. This includes a headless `--script` test runner. Then it does not take the runtime channel (ports 6570-6585) that a playtest needs. `scripts/gates.sh`, `scripts/run_tests.sh` and `scripts/export_web.sh` set it.
- **Security.** The server listens on localhost only. Each plugin start makes a new random session token. The token is stored in `user://addons/godot_mcp_toolkit/`, outside the repo. `.mcp.json` holds no token. Never copy the token into a file in the repo. File access is limited to `res://`. Every call goes in an audit log (section 3). The server environment variable `GODOT_MCP_READ_ONLY=1` hides all tools that change things. The builder cannot set it from a session, so the S0-02 probe uses read-only tool calls instead.
- **Tool names.** The authoritative tool list is the toolkit tool reference (link above). The names that the docs use: `discover_tools`, `extensions_refresh`, `scene_open`, `editor_save_scene`, `node_get_property`, `node_set_property` (batch mode; node paths relative to the edited scene root), `folder_create`, `project_get_settings`, `project_set_setting`, `editor_get_console`, `game_start` (`wait_for_runtime` default true), `runtime_set_property`. Call `discover_tools` before the first use of a tool group.
- **Version.** The `version=` line of `addons/godot_mcp_toolkit/plugin.cfg`.
- **Updates.** Switch both off, so builds are reproducible: `mcp_toolkit/updates/check_for_updates` and `mcp_toolkit/updates/install_mode` (self-update). You can do it in Project Settings (step 6). If you do not, the builder sets both in slice S0-02 with `project_set_setting`.
- **Known limit.** A human and the AI that edit the same scene at the same time need turn-taking in two cases. See "Known limitations" in the README. Do not edit in the editor while the builder runs a slice.

## 3. MCP audit log

The README says that the toolkit writes every call to an audit log. It does not say where the log is or which tool reads it. Slice S0-02 finds the method (read-only) and writes it here. [GATES.md](GATES.md) section 6.1 has the steps and the fallback.

- Method found in S0-02: a readable log file. Path: `<Godot user data folder>/<project name>/addons/godot_mcp_toolkit/project_instance_<id>/mcp_audit.log` (macOS: `~/Library/Application Support/Godot/app_userdata/Trench Shift/addons/godot_mcp_toolkit/project_instance_<id>/mcp_audit.log`). One line per call, three tab-separated fields: `<UTC timestamp>`, `<tool name as in the server, for example project.get_settings>`, `<12-hex parameter hash>`. It already has the format that `mcp-audit.txt` needs, and no parameter values. The token file `mcp_token` is in the same folder: never read or copy it. No tool of the toolkit reads the log (`discover_tools` finds no audit or log group).
- Export for a milestone: `awk -F'\t' '$1>="<UTC start of the milestone>"' <path to mcp_audit.log> > docs/evidence/M<N>/mcp-audit.txt`. `discover_tools` itself is not in the log.
- The export for `docs/evidence/M<N>/mcp-audit.txt` has one line per call: `<timestamp> <tool name> <parameter hash>`. No file contents, no token, no parameter values.
- Godot user data folder (`user://`): macOS `~/Library/Application Support/Godot/app_userdata/<project name>/`, Windows `%APPDATA%\Godot\app_userdata\<project name>\`, Linux `~/.local/share/godot/app_userdata/<project name>/`. `<project name>` is `config/name` in `project.godot`. The toolkit folder is `addons/godot_mcp_toolkit/` inside it. It also holds the token: never copy that file.
- If S0-02 finds no audit tool and no readable log file, the builder writes `mcp-audit.txt` from its BUILD_NOTES MCP calls table, and the first line of the file says so.

## 4. Sprite Fusion MCP

Source: the Sprite Fusion "AI Agents" documentation page (the owner read it on 2026-12-02). Sprite Fusion makes only the gaps that [ASSET_REGISTRY.md](ASSET_REGISTRY.md) marks `SF` (ledges, relics, tool art, props, the submarine). The builder checks the connection at the M4 pre-flight, slice S4-06. Slices S4-01 to S4-05 need no Sprite Fusion. After the 4 anchors of S4-06 the builder stops: you approve `docs/evidence/M4/board.png` and set the credit cap in [ASSETS.md](ASSETS.md) section 5.5. You sign in once in the browser. No API key is used.

- Claude Code: `claude mcp add --transport http spritefusion https://www.spritefusion.com/mcp` (for this project; put `--scope user` before `spritefusion` for every project). Then type `/mcp`, choose `spritefusion` and sign in.
- Cursor and other clients: `npx spritefusion setup`. It adds the MCP server to Cursor, Claude Code, Codex, VS Code and others, and it tells you how to sign in.
- Codex: `codex mcp add spritefusion --url https://www.spritefusion.com/mcp`, then `codex mcp login spritefusion`.
- Optional: the Sprite Fusion skills (`npx skills add Sprite-Fusion/spritefusion-skills`). The builder does not need them.
- Never store a login or a token in the repository.
- The tools, the palette step and the credit cap are in [ASSETS.md](ASSETS.md) section 5.
