--[[--------------------------------------------------------------------
    RotaPop – COMMON.Cooldowns
    Pattern reference: TellMeWhen  Components/IconTypes/IconType_cooldown/cooldown.lua
    Wraps Blizzard cooldown / charge APIs into normalised tables.
----------------------------------------------------------------------]]

local RP = RotaPop
local Cooldowns = {}
RP.COMMON.Cooldowns = Cooldowns

--[[ ---------------------------------------------------------------
    GCD reference spell  (same trick TellMeWhen uses)
    Spell 61304 is the global-cooldown "spell"; if a spell's CD
    equals this one it is just the GCD, not a real cooldown.
----------------------------------------------------------------- ]]
local GCD_SPELL = 61304

local function getGCDInfo()
    -- Prefer TellMeWhen (taint-safe)
    if TMW and TMW.COMMON and TMW.COMMON.Cooldowns
       and TMW.COMMON.Cooldowns.GetSpellCooldown then
        local gcd = TMW.COMMON.Cooldowns.GetSpellCooldown(GCD_SPELL)
        return gcd.startTime or 0, gcd.duration or 0
    end
    if GetSpellCooldown then
        local start, dur = GetSpellCooldown(GCD_SPELL)
        return start or 0, dur or 0
    end
    return 0, 0
end

--[[ ---------------------------------------------------------------
    Cooldowns.GetSpellCooldown(spellKey)
    Returns { startTime, duration, modRate, isOnGCD }
    Mirrors TMW.COMMON.Cooldowns.GetSpellCooldown
----------------------------------------------------------------- ]]
function Cooldowns.GetSpellCooldown(spellKey)
    -- Prefer TellMeWhen (taint-safe)
    if TMW and TMW.COMMON and TMW.COMMON.Cooldowns
       and TMW.COMMON.Cooldowns.GetSpellCooldown then
        return TMW.COMMON.Cooldowns.GetSpellCooldown(spellKey)
    end

    local start, duration, modRate
    if GetSpellCooldown then
        start, duration, modRate = GetSpellCooldown(spellKey)
    end
    start    = start    or 0
    duration = duration or 0
    modRate  = modRate  or 1

    -- GCD detection: if the cooldown matches the GCD reference, flag it
    local gcdStart, gcdDur = getGCDInfo()
    local isOnGCD = false
    if duration > 0 and gcdDur > 0
       and math.abs(start - gcdStart) < 0.01
       and math.abs(duration - gcdDur) < 0.01 then
        isOnGCD = true
    end

    return {
        startTime = start,
        duration  = duration,
        modRate   = modRate,
        isOnGCD   = isOnGCD,
    }
end

--[[ ---------------------------------------------------------------
    Cooldowns.GetSpellCharges(spellKey)
    Returns { currentCharges, maxCharges, cooldownStartTime, cooldownDuration }
    Mirrors TMW.COMMON.Cooldowns.GetSpellCharges
----------------------------------------------------------------- ]]
function Cooldowns.GetSpellCharges(spellKey)
    -- Prefer TellMeWhen (taint-safe)
    if TMW and TMW.COMMON and TMW.COMMON.Cooldowns
       and TMW.COMMON.Cooldowns.GetSpellCharges then
        return TMW.COMMON.Cooldowns.GetSpellCharges(spellKey)
    end

    local cur, maxC, cdStart, cdDur
    if GetSpellCharges then
        cur, maxC, cdStart, cdDur = GetSpellCharges(spellKey)
    end
    return {
        currentCharges    = cur    or 0,
        maxCharges        = maxC   or 0,
        cooldownStartTime = cdStart or 0,
        cooldownDuration  = cdDur   or 0,
    }
end

--[[ ---------------------------------------------------------------
    Cooldowns.GetSpellCastCount(spellKey)
    Returns number of available casts (charge-aware).
    Convenience wrapper; 0 if on full cooldown, ≥1 otherwise.
----------------------------------------------------------------- ]]
function Cooldowns.GetSpellCastCount(spellKey)
    local charges = Cooldowns.GetSpellCharges(spellKey)
    if charges.maxCharges > 0 then
        return charges.currentCharges
    end
    local cd = Cooldowns.GetSpellCooldown(spellKey)
    if cd.duration == 0 or cd.isOnGCD then
        return 1
    end
    return 0
end

--[[ ---------------------------------------------------------------
    Cooldowns.GetTimeRemaining(spellKey)
    Returns seconds until spell is ready (0 = ready now).
----------------------------------------------------------------- ]]
function Cooldowns.GetTimeRemaining(spellKey)
    local cd = Cooldowns.GetSpellCooldown(spellKey)
    if cd.duration == 0 or cd.isOnGCD then
        return 0
    end
    local now = GetTime and GetTime() or 0
    local remaining = (cd.startTime + cd.duration) - now
    return remaining > 0 and remaining or 0
end
