--[[--------------------------------------------------------------------
    RotaPop – Recommendation Engine
    Pattern reference: TellMeWhen icon evaluation → snapshot output
    Priority-based rule evaluation using COMMON module snapshots.
----------------------------------------------------------------------]]

local RP = RotaPop
local Engine = {}
RP.Engine = Engine

--[[ ---------------------------------------------------------------
    Profiles / priority lists
    Each profile is a list of rules sorted by priority (highest first).
    A rule = { spellID, condition(snapshot) → bool, score }
----------------------------------------------------------------- ]]
Engine.profiles = {}
Engine.activeProfile = nil

--[[ ---------------------------------------------------------------
    Engine.RegisterProfile(name, rules)
    rules = ordered table of { spellID=number, condition=func, score=number }
----------------------------------------------------------------- ]]
function Engine.RegisterProfile(name, rules)
    Engine.profiles[name] = rules
end

function Engine.SetActiveProfile(name)
    Engine.activeProfile = name
end

--[[ ---------------------------------------------------------------
    Engine.GetSnapshot()
    Builds a snapshot of current spell states using COMMON modules.
    This is the "Tracker → Engine" bridge.
----------------------------------------------------------------- ]]
function Engine.GetSnapshot()
    return {
        GetCooldown    = RP.COMMON.Cooldowns.GetSpellCooldown,
        GetCharges     = RP.COMMON.Cooldowns.GetSpellCharges,
        GetCastCount   = RP.COMMON.Cooldowns.GetSpellCastCount,
        GetTimeRemaining = RP.COMMON.Cooldowns.GetTimeRemaining,
        IsInRange      = RP.COMMON.SpellRange.IsSpellInRange,
        IsUsable       = function(key)
            local usable = RP.COMMON.SpellUsable.IsUsableSpell(key)
            return usable
        end,
        GetAura        = RP.COMMON.Auras.GetAuraBySpellID,
        GetAuraStacks  = RP.COMMON.Auras.GetAuraStacks,
        GetAuraRemaining = RP.COMMON.Auras.GetAuraRemaining,
        time           = GetTime and GetTime() or 0,
    }
end

--[[ ---------------------------------------------------------------
    Engine.GetSpellStatus(spellID)
    Quick single-spell snapshot (used by UI tooltips etc.)
----------------------------------------------------------------- ]]
function Engine.GetSpellStatus(spellID)
    local cd      = RP.COMMON.Cooldowns.GetSpellCooldown(spellID)
    local charges = RP.COMMON.Cooldowns.GetSpellCharges(spellID)
    local usable, noMana = RP.COMMON.SpellUsable.IsUsableSpell(spellID)
    local inRange = RP.COMMON.SpellRange.IsSpellInRange(spellID, "target")
    return {
        cooldown = cd,
        charges  = charges,
        usable   = usable,
        noMana   = noMana,
        inRange  = inRange,
    }
end

--[[ ---------------------------------------------------------------
    Engine.Evaluate()
    Evaluates the active profile and returns up to N recommendations.
    Each recommendation = { spellID, score, reason, eta }
    Mirrors the icon:SetInfo snapshot semantics of TellMeWhen.
----------------------------------------------------------------- ]]

--- Maximum recommendations to return
local MAX_RECOMMENDATIONS = 4   -- 1 main + 3 next

function Engine.Evaluate()
    local profileName = Engine.activeProfile
    if not profileName then return {} end
    local rules = Engine.profiles[profileName]
    if not rules then return {} end

    local snap = Engine.GetSnapshot()
    local results = {}

    for _, rule in ipairs(rules) do
        local ok, match = pcall(rule.condition, snap, rule.spellID)
        if ok and match then
            local eta = snap.GetTimeRemaining(rule.spellID)
            results[#results + 1] = {
                spellID = rule.spellID,
                score   = rule.score or 0,
                reason  = rule.reason or "",
                eta     = eta,
            }
            if #results >= MAX_RECOMMENDATIONS then break end
        end
    end

    -- Sort by score descending (stable-ish: first match wins on tie)
    table.sort(results, function(a, b) return a.score > b.score end)

    return results
end

--[[ ---------------------------------------------------------------
    Wire to dispatcher: re-evaluate on any COMMON data change
----------------------------------------------------------------- ]]

local function onDataChanged()
    local recs = Engine.Evaluate()
    RP.FireEvent("RP_RECOMMENDATIONS_UPDATED", recs)
end

RP.RegisterCallback("RP_SPELL_UPDATE_COOLDOWN", onDataChanged)
RP.RegisterCallback("RP_SPELL_UPDATE_CHARGES",  onDataChanged)
RP.RegisterCallback("RP_SPELL_UPDATE_RANGE",    onDataChanged)
RP.RegisterCallback("RP_SPELL_UPDATE_USABLE",   onDataChanged)
RP.RegisterCallback("RP_SPELL_UPDATE_AURA",     onDataChanged)

--[[ ---------------------------------------------------------------
    Sample profiles (3 demo rotations — purely illustrative)
    In production these would be loaded from user config / SimC APL.
----------------------------------------------------------------- ]]

-- Helper: spell is ready (off CD or has charges) and usable
local function isReady(snap, spellID)
    local castable = snap.GetCastCount(spellID)
    if castable < 1 then return false end
    return snap.IsUsable(spellID)
end

-- Helper: ready + in range
local function isReadyInRange(snap, spellID)
    if not isReady(snap, spellID) then return false end
    local rng = snap.IsInRange(spellID, "target")
    return rng == true or rng == nil   -- nil = melee / no range component
end

-- 1) Generic melee filler profile
Engine.RegisterProfile("sample_melee", {
    { spellID = 100, condition = isReadyInRange, score = 100, reason = "Cooldown burst" },
    { spellID = 101, condition = isReadyInRange, score = 80,  reason = "Core rotational" },
    { spellID = 102, condition = isReadyInRange, score = 60,  reason = "Secondary ability" },
    { spellID = 103, condition = isReadyInRange, score = 40,  reason = "Filler" },
})

-- 2) Generic caster profile
Engine.RegisterProfile("sample_caster", {
    { spellID = 200, condition = isReadyInRange, score = 100, reason = "Major cooldown" },
    { spellID = 201, condition = isReadyInRange, score = 80,  reason = "DoT refresh" },
    { spellID = 202, condition = isReadyInRange, score = 60,  reason = "Nuke" },
    { spellID = 203, condition = isReadyInRange, score = 40,  reason = "Filler cast" },
})

-- 3) Generic healer profile
Engine.RegisterProfile("sample_healer", {
    { spellID = 300, condition = isReady, score = 100, reason = "Emergency heal CD" },
    { spellID = 301, condition = isReady, score = 80,  reason = "Efficient heal" },
    { spellID = 302, condition = isReady, score = 60,  reason = "HoT maintain" },
    { spellID = 303, condition = isReady, score = 40,  reason = "Filler heal" },
})

-- Default active profile
Engine.SetActiveProfile("sample_melee")
