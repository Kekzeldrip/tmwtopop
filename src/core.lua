--[[--------------------------------------------------------------------
    RotaPop – Core initialisation
    Pattern reference: TellMeWhen.lua (namespace / wrapper layer)
----------------------------------------------------------------------]]

-- Global addon namespace
RotaPop = RotaPop or {}

local RP = RotaPop

RP.version = "0.1.0"

-- Sub-namespace for shared tracking modules (mirrors TMW.COMMON)
RP.COMMON = RP.COMMON or {}

--[[ ---------------------------------------------------------------
    Spell-info wrappers  (cf. TMW.GetSpellInfo / TMW.GetSpellName)
    Normalise differences between classic / retail C_Spell APIs.
----------------------------------------------------------------- ]]

--- Return full spell info table.
-- @param spellKey  number|string  spell ID or spell name
-- @return name, rank, icon, castTime, minRange, maxRange, spellID
function RP.GetSpellInfo(spellKey)
    -- Prefer TellMeWhen wrapper (taint-safe)
    if TMW and TMW.GetSpellInfo then
        return TMW.GetSpellInfo(spellKey)
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellKey)
        if info then
            return info.name, info.rank, info.iconID,
                   info.castTime, info.minRange, info.maxRange, info.spellID
        end
    end
    if GetSpellInfo then
        return GetSpellInfo(spellKey)
    end
    return nil
end

--- Return localised spell name only.
function RP.GetSpellName(spellKey)
    -- Prefer TellMeWhen wrapper (taint-safe)
    if TMW and TMW.GetSpellName then
        return TMW.GetSpellName(spellKey)
    end
    local name = RP.GetSpellInfo(spellKey)
    return name
end

--- Return spell icon texture.
function RP.GetSpellTexture(spellKey)
    -- Prefer TellMeWhen wrapper (taint-safe)
    if TMW and TMW.GetSpellTexture then
        return TMW.GetSpellTexture(spellKey)
    end
    if C_Spell and C_Spell.GetSpellTexture then
        return C_Spell.GetSpellTexture(spellKey)
    end
    if GetSpellTexture then
        return GetSpellTexture(spellKey)
    end
    return nil
end

--[[ ---------------------------------------------------------------
    Saved-variable defaults
----------------------------------------------------------------- ]]
RP.defaults = {
    updateInterval = 0.05,   -- seconds between engine ticks (debounce)
    maxNextIcons   = 3,      -- how many "next" recommendations to show
    iconSize       = 48,
    iconSpacing    = 4,
    locked         = false,
}

function RP.InitDB()
    if not RotaPopDB then
        RotaPopDB = {}
    end
    for k, v in pairs(RP.defaults) do
        if RotaPopDB[k] == nil then
            RotaPopDB[k] = v
        end
    end
    RP.db = RotaPopDB
end
