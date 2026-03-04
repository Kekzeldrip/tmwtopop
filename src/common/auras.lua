--[[--------------------------------------------------------------------
    RotaPop – COMMON.Auras
    Pattern reference: TellMeWhen aura tracking (UnitAura / C_UnitAuras)
----------------------------------------------------------------------]]

local RP = RotaPop
local Auras = {}
RP.COMMON.Auras = Auras

--[[ ---------------------------------------------------------------
    Auras.GetAuraBySpellID(unit, spellID, filter)
    Returns aura info table or nil.
    filter = "HELPFUL" | "HARMFUL" | "HELPFUL|PLAYER" etc.
----------------------------------------------------------------- ]]
function Auras.GetAuraBySpellID(unit, spellID, filter)
    unit   = unit   or "player"
    filter = filter or "HELPFUL"

    -- Prefer TellMeWhen wrapper (taint-safe)
    if TMW and TMW.COMMON and TMW.COMMON.Auras
       and TMW.COMMON.Auras.GetAuraBySpellID then
        return TMW.COMMON.Auras.GetAuraBySpellID(unit, spellID, filter)
    end

    -- Modern API (Dragonflight+)
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        -- Try via spell name first
        local name = RP.GetSpellName(spellID)
        if name then
            local data = C_UnitAuras.GetAuraDataBySpellName(unit, name, filter)
            if data then return data end
        end
    end

    -- Fallback: iterate UnitAura
    if UnitAura then
        for i = 1, 40 do
            local name, icon, count, dispelType, duration, expirationTime,
                  source, isStealable, nameplateShowPersonal, auraSpellID =
                  UnitAura(unit, i, filter)
            if not name then break end
            if auraSpellID == spellID then
                return {
                    name           = name,
                    icon           = icon,
                    count          = count or 0,
                    dispelType     = dispelType,
                    duration       = duration or 0,
                    expirationTime = expirationTime or 0,
                    source         = source,
                    spellID        = auraSpellID,
                }
            end
        end
    end
    return nil
end

--[[ ---------------------------------------------------------------
    Auras.GetPlayerBuff(spellID)
    Convenience: check player for a helpful aura.
----------------------------------------------------------------- ]]
function Auras.GetPlayerBuff(spellID)
    return Auras.GetAuraBySpellID("player", spellID, "HELPFUL")
end

--[[ ---------------------------------------------------------------
    Auras.GetTargetDebuff(spellID)
    Convenience: check target for a harmful aura cast by the player.
----------------------------------------------------------------- ]]
function Auras.GetTargetDebuff(spellID)
    return Auras.GetAuraBySpellID("target", spellID, "HARMFUL|PLAYER")
end

--[[ ---------------------------------------------------------------
    Auras.GetAuraStacks(unit, spellID, filter)
    Returns stack count (0 if absent).
----------------------------------------------------------------- ]]
function Auras.GetAuraStacks(unit, spellID, filter)
    local aura = Auras.GetAuraBySpellID(unit, spellID, filter)
    return aura and aura.count or 0
end

--[[ ---------------------------------------------------------------
    Auras.GetAuraRemaining(unit, spellID, filter)
    Returns seconds remaining (0 if absent or expired).
----------------------------------------------------------------- ]]
function Auras.GetAuraRemaining(unit, spellID, filter)
    local aura = Auras.GetAuraBySpellID(unit, spellID, filter)
    if not aura or aura.duration == 0 then return 0 end
    local now = GetTime and GetTime() or 0
    local rem = aura.expirationTime - now
    return rem > 0 and rem or 0
end
