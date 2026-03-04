# RotaPop Architecture

This document describes the internal architecture of RotaPop, a WoW addon that
provides rotation recommendations. The design is inspired by
[TellMeWhen](https://github.com/ascott18/TellMeWhen)'s architectural patterns
(Tracker → COMMON → Engine → UI) without copying any code.

## Data-Flow Diagram

```
Blizzard Events (SPELL_UPDATE_COOLDOWN, UNIT_AURA, …)
       │
       ▼
 EventDispatcher  (src/dispatcher.lua)
       │  dirty flags + debounced OnUpdate (0.05 s)
       │  fires synthetic events: RP_SPELL_UPDATE_*
       ▼
 COMMON Modules  (src/common/*.lua)
       │  Cooldowns · SpellRange · SpellUsable · Auras
       │  expose snapshot functions
       ▼
 Engine  (src/engine.lua)
       │  priority-rule evaluation → { spellID, score, reason, eta }
       │  fires RP_RECOMMENDATIONS_UPDATED
       ▼
 UI  (src/ui.lua)
       │  main icon + 3 next icons
       │  snapshot-driven, no polling
       ▼
 Player sees recommended abilities
```

## Module Reference

### src/core.lua
- Global namespace `RotaPop` (`RP`).
- Spell-info wrappers: `RP.GetSpellInfo`, `RP.GetSpellName`, `RP.GetSpellTexture`.
- Saved-variable initialisation (`RotaPopDB`).
- **TellMeWhen parallel**: `TellMeWhen.lua` — `TMW.GetSpellInfo` / `TMW.GetSpellName`.

### src/dispatcher.lua
- Lightweight callback registry: `RP.RegisterCallback`, `RP.UnregisterCallback`, `RP.FireEvent`.
- Single `CreateFrame("Frame")` that registers Blizzard events.
- Dirty-flag debounce: Blizzard events set flags, OnUpdate fires synthetic
  events (`RP_SPELL_UPDATE_COOLDOWN`, `_CHARGES`, `_RANGE`, `_USABLE`, `_AURA`)
  at a configurable interval (default 0.05 s).
- **TellMeWhen parallel**: core event dispatcher + debounced OnUpdate loop.

### src/common/cooldowns.lua — `RP.COMMON.Cooldowns`
| Function | Returns |
|----------|---------|
| `GetSpellCooldown(spellKey)` | `{ startTime, duration, modRate, isOnGCD }` |
| `GetSpellCharges(spellKey)` | `{ currentCharges, maxCharges, cooldownStartTime, cooldownDuration }` |
| `GetSpellCastCount(spellKey)` | number (charge-aware) |
| `GetTimeRemaining(spellKey)` | seconds until ready |

GCD detection uses spell 61304 as the reference (same technique as TellMeWhen).

- **TellMeWhen parallel**: `Components/IconTypes/IconType_cooldown/cooldown.lua` —
  `TMW.COMMON.Cooldowns.GetSpellCooldown`, `GetSpellCharges`.

### src/common/range.lua — `RP.COMMON.SpellRange`
| Function | Returns |
|----------|---------|
| `IsSpellInRange(spellKey, unit)` | `true \| false \| nil` |
| `HasRangeEvents(spellKey)` | boolean |

`nil` return means the spell has no range component (e.g. melee).

- **TellMeWhen parallel**: `SpellRange.IsSpellInRange` in cooldown.lua.

### src/common/usable.lua — `RP.COMMON.SpellUsable`
| Function | Returns |
|----------|---------|
| `IsUsableSpell(spellKey)` | `(isUsable, noManaReason)` |

- **TellMeWhen parallel**: `IsUsableSpell` usage in cooldown.lua (ManaCheck).

### src/common/auras.lua — `RP.COMMON.Auras`
| Function | Returns |
|----------|---------|
| `GetAuraBySpellID(unit, spellID, filter)` | aura table or nil |
| `GetPlayerBuff(spellID)` | aura table or nil |
| `GetTargetDebuff(spellID)` | aura table or nil |
| `GetAuraStacks(unit, spellID, filter)` | number |
| `GetAuraRemaining(unit, spellID, filter)` | seconds |

Falls back from `C_UnitAuras` (modern) to `UnitAura` iteration.

### src/engine.lua — `RP.Engine`
- Profile registry: `RegisterProfile(name, rules)`, `SetActiveProfile(name)`.
- `GetSnapshot()` — returns a table of callable COMMON functions (stateless).
- `GetSpellStatus(spellID)` — quick single-spell status.
- `Evaluate()` — iterates rules, returns up to 4 `{ spellID, score, reason, eta }`.
- Subscribes to all `RP_SPELL_UPDATE_*` events; fires `RP_RECOMMENDATIONS_UPDATED`.
- Ships with 3 sample profiles: `sample_melee`, `sample_caster`, `sample_healer`.

### src/ui.lua — `RP.UI`
- Creates an anchor frame + 1 main icon + 3 next icons (configurable).
- Subscribes to `RP_RECOMMENDATIONS_UPDATED` — snapshot-driven, no polling.
- Icons show spell texture and cooldown sweep overlay.
- Slash commands: `/rotapop lock|unlock|profile`.

## Synthetic Events

| Event | Meaning |
|-------|---------|
| `RP_SPELL_UPDATE_COOLDOWN` | A spell's cooldown state changed |
| `RP_SPELL_UPDATE_CHARGES` | Charge count changed |
| `RP_SPELL_UPDATE_RANGE` | Range state changed (target change) |
| `RP_SPELL_UPDATE_USABLE` | Usability changed |
| `RP_SPELL_UPDATE_AURA` | Aura data changed |
| `RP_RECOMMENDATIONS_UPDATED` | Engine produced new recommendations |

## Testing

Tests run under plain Lua 5.1 using a WoW API mock harness (`tests/test_harness.lua`).

```bash
lua5.1 tests/run_tests.lua
```
