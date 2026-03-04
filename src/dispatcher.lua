--[[--------------------------------------------------------------------
    RotaPop – EventDispatcher
    Pattern reference: TellMeWhen cooldown.lua / core event handling
    Normalises Blizzard events and emits synthetic RP_* events.
----------------------------------------------------------------------]]

local RP = RotaPop

--[[ ---------------------------------------------------------------
    Lightweight callback registry  (mirrors TMW's internal dispatcher)
    Modules register for synthetic events; dispatcher fires them.
----------------------------------------------------------------- ]]

local callbacks = {}   -- { [eventName] = { func1, func2, … } }

--- Register a callback for a synthetic event.
function RP.RegisterCallback(eventName, fn)
    if not callbacks[eventName] then
        callbacks[eventName] = {}
    end
    callbacks[eventName][#callbacks[eventName] + 1] = fn
end

--- Unregister a specific callback for a synthetic event.
function RP.UnregisterCallback(eventName, fn)
    local list = callbacks[eventName]
    if not list then return end
    for i = #list, 1, -1 do
        if list[i] == fn then
            table.remove(list, i)
            return
        end
    end
end

--- Fire a synthetic event to all registered listeners.
function RP.FireEvent(eventName, ...)
    local list = callbacks[eventName]
    if not list then return end
    for i = 1, #list do
        list[i](eventName, ...)
    end
end

--[[ ---------------------------------------------------------------
    Blizzard event frame  (OnEvent → normalise → fire synthetic)
    Follows TellMeWhen pattern: single frame, debounced OnUpdate.
----------------------------------------------------------------- ]]

local frame = CreateFrame("Frame", "RotaPopDispatcherFrame")

-- Blizzard events we care about (mirrors TMW's list)
local BLIZZARD_EVENTS = {
    "PLAYER_LOGIN",
    "SPELLS_CHANGED",
    "SPELL_UPDATE_COOLDOWN",
    "SPELL_UPDATE_CHARGES",
    "UNIT_AURA",
    "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_START",
    "UNIT_SPELLCAST_STOP",
    "PLAYER_TARGET_CHANGED",
    "PLAYER_ENTERING_WORLD",
    "RUNE_POWER_UPDATE",
    "RUNE_TYPE_UPDATE",
}

for _, ev in ipairs(BLIZZARD_EVENTS) do
    frame:RegisterEvent(ev)
end

-- COMBAT_LOG_EVENT_UNFILTERED is optional and can cause Blizzard UI taint;
-- register it inside pcall so the addon still loads if it is restricted.
pcall(function() frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end)

--[[ ---------------------------------------------------------------
    Dirty-flag approach  (like TellMeWhen's debounced OnUpdate)
    Blizzard events set dirty flags; OnUpdate fires synthetics at
    a capped interval so we avoid per-frame spam.
----------------------------------------------------------------- ]]

local dirty = {
    cooldown = false,
    charges  = false,
    range    = false,
    usable   = false,
    aura     = false,
}

local function markAll()
    dirty.cooldown = true
    dirty.charges  = true
    dirty.range    = true
    dirty.usable   = true
    dirty.aura     = true
end

--- OnEvent handler — sets dirty flags based on Blizzard events.
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        RP.InitDB()
        markAll()
    elseif event == "SPELLS_CHANGED" then
        markAll()
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        dirty.cooldown = true
        dirty.usable   = true
    elseif event == "SPELL_UPDATE_CHARGES" then
        dirty.charges = true
    elseif event == "UNIT_AURA" then
        dirty.aura = true
    elseif event == "PLAYER_TARGET_CHANGED" then
        dirty.range  = true
        dirty.usable = true
    elseif event == "UNIT_SPELLCAST_SUCCEEDED"
        or event == "UNIT_SPELLCAST_START"
        or event == "UNIT_SPELLCAST_STOP" then
        dirty.cooldown = true
        dirty.usable   = true
    elseif event == "RUNE_POWER_UPDATE" or event == "RUNE_TYPE_UPDATE" then
        dirty.cooldown = true
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        dirty.aura = true
    end
end)

--- Debounced OnUpdate — fires synthetic events at a capped interval.
local elapsed_acc = 0

frame:SetScript("OnUpdate", function(_, elapsed)
    elapsed_acc = elapsed_acc + elapsed
    local interval = (RP.db and RP.db.updateInterval) or 0.05
    if elapsed_acc < interval then return end
    elapsed_acc = 0

    if dirty.cooldown then
        dirty.cooldown = false
        RP.FireEvent("RP_SPELL_UPDATE_COOLDOWN")
    end
    if dirty.charges then
        dirty.charges = false
        RP.FireEvent("RP_SPELL_UPDATE_CHARGES")
    end
    if dirty.range then
        dirty.range = false
        RP.FireEvent("RP_SPELL_UPDATE_RANGE")
    end
    if dirty.usable then
        dirty.usable = false
        RP.FireEvent("RP_SPELL_UPDATE_USABLE")
    end
    if dirty.aura then
        dirty.aura = false
        RP.FireEvent("RP_SPELL_UPDATE_AURA")
    end
end)
