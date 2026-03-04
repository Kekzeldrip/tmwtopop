# RotaPop

A World of Warcraft addon that provides rotation recommendations, inspired by
[TellMeWhen](https://github.com/ascott18/TellMeWhen)'s architectural patterns.

**No code from Hekili or TellMeWhen is used.** Only the public API signatures
and design patterns were studied and re-implemented from scratch.

## Features

- **COMMON modules** — Cooldowns, SpellRange, SpellUsable, Auras tracking with
  normalised Blizzard API wrappers.
- **EventDispatcher** — dirty-flag debounce (0.05 s) that converts Blizzard
  events into synthetic `RP_SPELL_UPDATE_*` events.
- **Recommendation Engine** — priority-rule evaluation producing
  `{ spellID, score, reason, eta }` snapshots.
- **Snapshot-driven UI** — main icon + 3 next icons, no polling.
- **Sample profiles** — melee, caster, healer demo rotations.

## Installation

1. Copy the `RotaPop` folder (containing `RotaPop.toc` and `src/`) into your
   WoW `Interface/AddOns/` directory.
2. Restart WoW or `/reload`.
3. Type `/rotapop` for help.

## Slash Commands

| Command | Description |
|---------|-------------|
| `/rotapop` | Show help |
| `/rotapop lock` | Lock frame position |
| `/rotapop unlock` | Unlock frame (drag to move) |
| `/rotapop profile` | Show active profile name |

## Architecture

See [docs/architecture.md](docs/architecture.md) for a detailed breakdown of
each module and how the data flows from Blizzard events to the UI.

See [research/tellmewhen_api_list.md](research/tellmewhen_api_list.md) for the
TellMeWhen patterns that were studied.

## Running Tests

Tests use a WoW API mock harness and run under plain Lua 5.1+:

```bash
lua5.1 tests/run_tests.lua
```

## License

[MIT](LICENSE)
