--[[--------------------------------------------------------------------
    RotaPop – Test Harness
    Provides WoW API mocks so that addon modules can be loaded and
    tested in a plain Lua 5.1+ interpreter outside of the WoW client.
----------------------------------------------------------------------]]

-- Assertion helper
local passed, failed = 0, 0

function assert_eq(a, b, msg)
    if a == b then
        passed = passed + 1
    else
        failed = failed + 1
        print("  FAIL: " .. (msg or "") .. " | expected: " .. tostring(b) .. ", got: " .. tostring(a))
    end
end

function assert_true(v, msg)
    assert_eq(not not v, true, msg)
end

function assert_false(v, msg)
    assert_eq(not not v, false, msg)
end

function assert_nil(v, msg)
    if v == nil then
        passed = passed + 1
    else
        failed = failed + 1
        print("  FAIL: " .. (msg or "") .. " | expected nil, got: " .. tostring(v))
    end
end

function test_summary()
    print(string.format("\n=== Results: %d passed, %d failed ===", passed, failed))
    return failed == 0
end

--[[ ---------------------------------------------------------------
    Mock WoW globals
----------------------------------------------------------------- ]]

-- Time simulation
local mockTime = 1000.0
function GetTime()
    return mockTime
end
function SetMockTime(t)
    mockTime = t
end

-- Spell info mock data
local spellDB = {
    [100] = { name = "Charge",       icon = 100100, castTime = 0,    minRange = 0,  maxRange = 25 },
    [101] = { name = "Mortal Strike", icon = 100101, castTime = 0,    minRange = 0,  maxRange = 0  },
    [102] = { name = "Execute",      icon = 100102, castTime = 0,    minRange = 0,  maxRange = 0  },
    [103] = { name = "Slam",         icon = 100103, castTime = 0,    minRange = 0,  maxRange = 0  },
    [200] = { name = "Combustion",   icon = 200200, castTime = 0,    minRange = 0,  maxRange = 40 },
    [201] = { name = "Living Bomb",  icon = 200201, castTime = 0,    minRange = 0,  maxRange = 40 },
    [202] = { name = "Fireball",     icon = 200202, castTime = 2500, minRange = 0,  maxRange = 40 },
    [203] = { name = "Fire Blast",   icon = 200203, castTime = 0,    minRange = 0,  maxRange = 40 },
}

function GetSpellInfo(spellID)
    local s = spellDB[spellID]
    if not s then return nil end
    return s.name, nil, s.icon, s.castTime, s.minRange, s.maxRange, spellID
end

function GetSpellTexture(spellID)
    local s = spellDB[spellID]
    return s and s.icon or nil
end

-- Cooldown mock data   { start, duration, modRate }
local cooldownDB = {}
function SetMockCooldown(spellID, start, dur, mod)
    cooldownDB[spellID] = { start, dur, mod or 1 }
end

function GetSpellCooldown(spellID)
    local cd = cooldownDB[spellID]
    if cd then
        return cd[1], cd[2], cd[3]
    end
    return 0, 0, 1
end

-- Charges mock data  { current, max, cdStart, cdDur }
local chargesDB = {}
function SetMockCharges(spellID, cur, maxC, cdStart, cdDur)
    chargesDB[spellID] = { cur, maxC, cdStart, cdDur }
end

function GetSpellCharges(spellID)
    local c = chargesDB[spellID]
    if c then
        return c[1], c[2], c[3], c[4]
    end
    return nil
end

-- Range mock data
local rangeDB = {}
function SetMockRange(spellName, result)
    rangeDB[spellName] = result
end

function IsSpellInRange(spellName, unit)
    local r = rangeDB[spellName]
    return r   -- 1, 0, or nil
end

-- Usable mock data
local usableDB = {}
function SetMockUsable(spellID, usable, noMana)
    usableDB[spellID] = { usable, noMana }
end

function IsUsableSpell(spellID)
    local u = usableDB[spellID]
    if u then
        return u[1], u[2]
    end
    return false, false
end

-- Aura mock data
local auraDB = {}  -- { [unit] = { {name, icon, count, ...}, ... } }
function SetMockAura(unit, spellID, name, count, duration, expirationTime)
    if not auraDB[unit] then auraDB[unit] = {} end
    auraDB[unit][#auraDB[unit] + 1] = {
        name = name, icon = 999, count = count or 0,
        dispelType = nil, duration = duration or 0,
        expirationTime = expirationTime or 0, source = "player",
        spellID = spellID,
    }
end

function ClearMockAuras()
    auraDB = {}
end

function UnitAura(unit, index, filter)
    local list = auraDB[unit]
    if not list or not list[index] then return nil end
    local a = list[index]
    return a.name, a.icon, a.count, a.dispelType, a.duration,
           a.expirationTime, a.source, false, false, a.spellID
end

-- Frame mock (minimal)
local FrameMT = {}
FrameMT.__index = FrameMT
function FrameMT:SetSize() end
function FrameMT:SetPoint() end
function FrameMT:SetMovable() end
function FrameMT:EnableMouse() end
function FrameMT:RegisterForDrag() end
function FrameMT:RegisterEvent() end
function FrameMT:SetScript(name, fn)
    self._scripts = self._scripts or {}
    self._scripts[name] = fn
end
function FrameMT:GetScript(name)
    return self._scripts and self._scripts[name]
end
function FrameMT:Show() end
function FrameMT:Hide() end
function FrameMT:SetAlpha() end
function FrameMT:CreateTexture(_, layer)
    local tex = {}
    function tex:SetAllPoints() end
    function tex:SetTexCoord() end
    function tex:SetTexture() end
    function tex:SetDesaturated() end
    return tex
end
function FrameMT:CreateFontString()
    local fs = {}
    function fs:SetPoint() end
    return fs
end
function FrameMT:StartMoving() end
function FrameMT:StopMovingOrSizing() end
function FrameMT:SetAllPoints() end
function FrameMT:SetDrawEdge() end
function FrameMT:SetCooldown() end
function FrameMT:Clear() end

function CreateFrame(frameType, name, parent, template)
    local f = setmetatable({}, FrameMT)
    f._scripts = {}
    -- If cooldown template, add cooldown-like methods
    if template == "CooldownFrameTemplate" then
        function f:SetCooldown() end
        function f:Clear() end
        function f:SetDrawEdge() end
        function f:SetAllPoints() end
    end
    return f
end

-- UIParent mock
UIParent = CreateFrame("Frame", "UIParent")

-- C_Spell / C_UnitAuras not present in mock (we test fallback paths)
C_Spell = nil
C_UnitAuras = nil

-- TellMeWhen mock (nil by default; tests enable it selectively)
TMW = nil

--- Build a TMW mock that delegates to the same underlying mock data.
--- Call this to simulate TellMeWhen being loaded.
function EnableMockTMW()
    TMW = {
        GetSpellInfo = function(spellID)
            return GetSpellInfo(spellID)
        end,
        GetSpellName = function(spellID)
            local name = GetSpellInfo(spellID)
            return name
        end,
        GetSpellTexture = function(spellID)
            return GetSpellTexture(spellID)
        end,
        COMMON = {
            Cooldowns = {
                GetSpellCooldown = function(spellKey)
                    local start, duration, modRate = GetSpellCooldown(spellKey)
                    start    = start    or 0
                    duration = duration or 0
                    modRate  = modRate  or 1
                    local gStart, gDur = GetSpellCooldown(61304)
                    gStart = gStart or 0
                    gDur   = gDur   or 0
                    local isOnGCD = false
                    if duration > 0 and gDur > 0
                       and math.abs(start - gStart) < 0.01
                       and math.abs(duration - gDur) < 0.01 then
                        isOnGCD = true
                    end
                    return {
                        startTime = start,
                        duration  = duration,
                        modRate   = modRate,
                        isOnGCD   = isOnGCD,
                    }
                end,
                GetSpellCharges = function(spellKey)
                    local cur, maxC, cdStart, cdDur = GetSpellCharges(spellKey)
                    return {
                        currentCharges    = cur    or 0,
                        maxCharges        = maxC   or 0,
                        cooldownStartTime = cdStart or 0,
                        cooldownDuration  = cdDur   or 0,
                    }
                end,
            },
            SpellRange = {
                IsSpellInRange = function(spellKey, unit)
                    unit = unit or "target"
                    local name = spellKey
                    if type(spellKey) == "number" then
                        name = GetSpellInfo(spellKey) or spellKey
                    end
                    local result = IsSpellInRange(name, unit)
                    if result == 1 then return true end
                    if result == 0 then return false end
                    return nil
                end,
            },
            SpellUsable = {
                IsUsableSpell = function(spellKey)
                    local usable, noMana = IsUsableSpell(spellKey)
                    return usable and true or false, noMana and true or false
                end,
            },
            Auras = {
                GetAuraBySpellID = function(unit, spellID, filter)
                    unit   = unit   or "player"
                    filter = filter or "HELPFUL"
                    for i = 1, 40 do
                        local name, icon, count, dispelType, duration,
                              expirationTime, source, isStealable,
                              nameplateShowPersonal, auraSpellID =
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
                    return nil
                end,
            },
        },
    }
end

function DisableMockTMW()
    TMW = nil
end

-- Slash command mocks
SLASH_ROTAPOP1 = nil
SLASH_ROTAPOP2 = nil
SlashCmdList = SlashCmdList or {}

-- string.trim polyfill (WoW provides this, Lua 5.1 doesn't)
if not string.trim then
    function string:trim()
        return self:match("^%s*(.-)%s*$")
    end
end

-- NumberFontNormalSmall (font object name, harmless)
NumberFontNormalSmall = "Fonts\\FRIZQT__.TTF"
