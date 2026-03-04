# TellMeWhen API / Pattern Research

This document lists the key TellMeWhen modules, functions, and patterns that RotaPop
re-implements in its own code. **No code was copied from TellMeWhen** — only the
public API signatures and architectural patterns were studied.

## Source Files Studied

| File | Purpose |
|------|---------|
| `TellMeWhen.lua` | Core namespace, `TMW.GetSpellInfo` / `TMW.GetSpellName` wrappers |
| `Components/IconTypes/IconType_cooldown/cooldown.lua` | Cooldown icon implementation; uses `COMMON.Cooldowns`, `SpellRange`, `IsUsableSpell`, synthetic events |

## Key Wrapper Functions (TellMeWhen.lua)

- `TMW.GetSpellInfo(spellID)` — wraps `C_Spell.GetSpellInfo` / `GetSpellInfo`, returns name, icon, castTime, etc.
- `TMW.GetSpellName(spellID)` — convenience; returns only the localised spell name.
- `TMW.GetSpellTexture(spellID)` — icon texture lookup via `GetSpellTexture` / `C_Spell.GetSpellTexture`.

## COMMON.Cooldowns (cooldown.lua)

### `GetSpellCooldown(spellKey)`
Calls Blizzard `GetSpellCooldown(spellKey)` (returns `start, duration, modRate`) and
normalises into a table:

```
{ startTime, duration, modRate, isOnGCD }
```

- **GCD detection**: compares the cooldown to the GCD reference spell 61304.
- **Rune edge-case**: if the class is Death Knight and the spell costs runes, cooldown
  may come from `GetRuneCooldownDuration()` / `RUNE_POWER_UPDATE` instead.
- **Zero duration** = spell is ready.

### `GetSpellCharges(spellKey)`
Calls Blizzard `GetSpellCharges(spellKey)` and returns:

```
{ currentCharges, maxCharges, cooldownStartTime, cooldownDuration }
```

## COMMON.SpellRange

### `IsSpellInRange(spellKey, unit)`
Wraps `IsSpellInRange(spellName, unit)`. Returns `true | false | nil`.
`nil` means "spell has no range component" — consumers must handle that.

### `HasRangeEvents(spellKey)`
Indicates whether the spell emits range-related updates (used to decide whether
to subscribe to range-change events).

## SpellUsable

### `IsUsableSpell(spellKey)`
Wraps `IsUsableSpell(spellID)` → `(isUsable, noManaReason)`.
Used for the "ManaCheck" feature in TMW icons.

## Aura Tracking

- `UnitAura(unit, index, filter)` / modern `C_UnitAuras` helpers.
- Tracks stacks, durations, expiration times.
- Combat-log refresh tracking via `COMBAT_LOG_EVENT_UNFILTERED` (optional, can be noisy).

## Synthetic Events Dispatched by TellMeWhen

| Event | Fires When |
|-------|------------|
| `TMW_SPELL_UPDATE_COOLDOWN` | A tracked spell's cooldown state changes |
| `TMW_SPELL_UPDATE_CHARGES` | Charge count changes |
| `TMW_SPELL_UPDATE_RANGE` | Target enters/leaves spell range |
| `TMW_SPELL_UPDATE_USABLE` | Usability state changes (mana, requirements) |

## Blizzard Events Consumed

- `PLAYER_LOGIN`, `SPELLS_CHANGED` — initial spell data load
- `SPELL_UPDATE_COOLDOWN` — cooldown changes
- `SPELL_UPDATE_CHARGES` — charge changes
- `UNIT_AURA` — buff/debuff changes
- `UNIT_SPELLCAST_SUCCEEDED`, `UNIT_SPELLCAST_START`, `UNIT_SPELLCAST_STOP` — cast tracking
- `PLAYER_TARGET_CHANGED` — range re-evaluation
- `COMBAT_LOG_EVENT_UNFILTERED` — detailed combat events
- `RUNE_POWER_UPDATE`, `RUNE_TYPE_UPDATE` — Death Knight rune handling

## Architectural Pattern

```
Blizzard Events
      │
      ▼
 EventDispatcher  (OnEvent + debounced OnUpdate 0.05 s)
      │
      ▼
 COMMON Modules  (Cooldowns / Range / Usable / Auras)
      │  expose snapshot API
      ▼
 Recommendation Engine  (priority rules → {spellID, score, reason, eta})
      │
      ▼
 UI  (main icon + next-N icons, snapshot-driven, no polling)
```
