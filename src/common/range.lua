--[[--------------------------------------------------------------------
    RotaPop – COMMON.SpellRange
    Pattern reference: TellMeWhen SpellRange module
    Wraps IsSpellInRange with nil-safe fallback handling.
----------------------------------------------------------------------]]

local RP = RotaPop
local SpellRange = {}
RP.COMMON.SpellRange = SpellRange

--[[ ---------------------------------------------------------------
    SpellRange.IsSpellInRange(spellKey, unit)
    Returns true | false | nil
    nil means "spell has no range component" — callers must handle.
    Mirrors TellMeWhen's SpellRange.IsSpellInRange wrapper.
----------------------------------------------------------------- ]]
function SpellRange.IsSpellInRange(spellKey, unit)
    unit = unit or "target"

    -- Prefer TellMeWhen wrapper (taint-safe)
    if TMW and TMW.COMMON and TMW.COMMON.SpellRange
       and TMW.COMMON.SpellRange.IsSpellInRange then
        return TMW.COMMON.SpellRange.IsSpellInRange(spellKey, unit)
    end

    -- Resolve name if given a spell ID (IsSpellInRange historically
    -- requires the localised name on some API versions)
    local name = spellKey
    if type(spellKey) == "number" then
        name = RP.GetSpellName(spellKey) or spellKey
    end

    if IsSpellInRange then
        local result = IsSpellInRange(name, unit)
        -- Blizzard returns 1/0/nil — normalise to bool/nil
        if result == 1 then return true end
        if result == 0 then return false end
        return nil  -- spell has no range component
    end
    return nil
end

--[[ ---------------------------------------------------------------
    SpellRange.HasRangeEvents(spellKey)
    Returns true if the spell has a range component (i.e. it makes
    sense to subscribe to RP_SPELL_UPDATE_RANGE for this spell).
----------------------------------------------------------------- ]]
function SpellRange.HasRangeEvents(spellKey)
    -- We determine this by checking the spell's maxRange via GetSpellInfo
    local _, _, _, _, _, maxRange = RP.GetSpellInfo(spellKey)
    if maxRange and maxRange > 0 then
        return true
    end
    return false
end
