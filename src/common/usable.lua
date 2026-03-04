--[[--------------------------------------------------------------------
    RotaPop – COMMON.SpellUsable
    Pattern reference: TellMeWhen IsUsableSpell / ManaCheck handling
----------------------------------------------------------------------]]

local RP = RotaPop
local SpellUsable = {}
RP.COMMON.SpellUsable = SpellUsable

--[[ ---------------------------------------------------------------
    SpellUsable.IsUsableSpell(spellKey)
    Returns (isUsable, noManaReason)
    Mirrors TellMeWhen's usability check.
----------------------------------------------------------------- ]]
function SpellUsable.IsUsableSpell(spellKey)
    -- Prefer TellMeWhen wrapper (taint-safe)
    if TMW and TMW.COMMON and TMW.COMMON.SpellUsable
       and TMW.COMMON.SpellUsable.IsUsableSpell then
        return TMW.COMMON.SpellUsable.IsUsableSpell(spellKey)
    end

    if IsUsableSpell then
        local usable, noMana = IsUsableSpell(spellKey)
        return usable and true or false, noMana and true or false
    end
    return false, false
end
