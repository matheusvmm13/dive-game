# Unit tests (GUT)

Install [GUT](https://github.com/bitwes/Gut) into `addons/gut/` (see repo README), then:

```bash
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit
```

TDD cycle for every rule: **RED** (write failing test) → **GREEN** (minimal code) → **REFACTOR**.
