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
    if IsUsableSpell then
        local usable, noMana = IsUsableSpell(spellKey)
        return usable and true or false, noMana and true or false
    end
    return false, false
end
