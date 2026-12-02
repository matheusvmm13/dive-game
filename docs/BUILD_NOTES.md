# Build notes

The builder writes these notes. The owner reads them at each demo. Rules:

- One `## M<N>` heading per milestone. `scripts/gates.sh g2 M<N>` fails if the heading is missing, and from M1 also when the section has no filled table row. Do not rename or remove a heading.
- Three tables per milestone, and nothing else: Rulings, MCP calls, Hand-written fallback. Each table starts with the columns `Date` (`YYYY-MM-DD`) and `Slice` (for example `S2-03`, or `pre-flight`).
- Each slice adds at least one row. A slice with no decision adds a Rulings row `done: <result in one line>`. A slice is finished only when its G1 passed, its rows exist and its commit exists.
- Add each row in the same commit as the change that it describes. Never edit or delete an old row. The owner can reverse a ruling; the reversal is a new row.
- Rulings: each decision that you make alone ([GATES.md](GATES.md) sections 9 and 10), each out-of-scope idea as "parked: <idea>", each fix that you try for a failing gate, and at M0 each gap as "moved to M1: <gap>".
- MCP calls: each Godot MCP Toolkit or Sprite Fusion call that changes a file or makes evidence. Put the file path (for example `src/ui/screens/TitleScreen.tscn`) in "What". `scripts/arch_lint.sh` looks for the path of each changed `.tscn` and `.tres`.
- Hand-written fallback: each `.tscn` or `.tres` that you wrote by hand because the MCP could not do it.
- When the toolkit audit log is not readable, `docs/evidence/M<N>/mcp-audit.txt` is made from the MCP calls table ([GATES.md](GATES.md) section 6.1). Keep that table complete.
- Never write a secret, a token, an email or a name here.

## M0 Tooling and a green suite

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |

## M1 Rule amendments

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |

## M2 Run structure

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |

## M3 Data layer and shell

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |

## M4 Art foundation

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |

## M5 UI migration

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |

## M6 Balance and content

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |

## M7 Polish

### Rulings

| Date | Slice | Ruling | Why | Cost if wrong |
| :--- | :--- | :--- | :--- | :--- |

### MCP calls

| Date | Slice | Tool | What | Evidence file |
| :--- | :--- | :--- | :--- | :--- |

### Hand-written fallback

| Date | Slice | File | Why the MCP could not |
| :--- | :--- | :--- | :--- |
