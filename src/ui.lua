--[[--------------------------------------------------------------------
    RotaPop – UI
    Pattern reference: TellMeWhen icon:SetInfo snapshot-driven rendering
    Main icon + N next icons, subscribes to Engine output (no polling).
----------------------------------------------------------------------]]

local RP = RotaPop
local UI = {}
RP.UI = UI

--[[ ---------------------------------------------------------------
    Icon pool
    icons[1] = main recommendation, icons[2..N+1] = next N
----------------------------------------------------------------- ]]
UI.icons = {}

local function createIcon(parent, size, index)
    local f = CreateFrame("Frame", "RotaPopIcon" .. index, parent)
    f:SetSize(size, size)

    -- Backdrop texture (spell icon)
    f.texture = f:CreateTexture(nil, "ARTWORK")
    f.texture:SetAllPoints()
    f.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- trim default border

    -- Cooldown sweep overlay
    f.cooldown = CreateFrame("Cooldown", "RotaPopIconCD" .. index, f, "CooldownFrameTemplate")
    f.cooldown:SetAllPoints()
    f.cooldown:SetDrawEdge(false)

    -- Keybind / label text
    f.text = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    f.text:SetPoint("BOTTOMRIGHT", -2, 2)

    return f
end

--[[ ---------------------------------------------------------------
    UI.Init()  — called once on PLAYER_LOGIN
----------------------------------------------------------------- ]]
function UI.Init()
    local db   = RP.db or RP.defaults
    local size = db.iconSize or 48
    local gap  = db.iconSpacing or 4
    local count = 1 + (db.maxNextIcons or 3) -- main + next

    -- Anchor frame (movable)
    local anchor = CreateFrame("Frame", "RotaPopAnchor", UIParent)
    anchor:SetSize(size * count + gap * (count - 1), size)
    anchor:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
    anchor:SetMovable(true)
    anchor:EnableMouse(not db.locked)
    anchor:RegisterForDrag("LeftButton")
    anchor:SetScript("OnDragStart", function(self) self:StartMoving() end)
    anchor:SetScript("OnDragStop",  function(self) self:StopMovingOrSizing() end)
    UI.anchor = anchor

    for i = 1, count do
        local icon = createIcon(anchor, size, i)
        local offsetX = (i - 1) * (size + gap)
        icon:SetPoint("LEFT", anchor, "LEFT", offsetX, 0)
        -- Scale down "next" icons slightly
        if i > 1 then
            icon:SetAlpha(0.75)
        end
        icon:Show()
        UI.icons[i] = icon
    end
end

--[[ ---------------------------------------------------------------
    UI.SetIcon(index, spellID, eta)
    Snapshot-driven: sets texture + cooldown sweep in one call.
    Mirrors TellMeWhen icon:SetInfo semantics.
----------------------------------------------------------------- ]]
function UI.SetIcon(index, spellID, eta)
    local icon = UI.icons[index]
    if not icon then return end

    local texture = RP.GetSpellTexture(spellID)
    if texture then
        icon.texture:SetTexture(texture)
        icon.texture:SetDesaturated(false)
    else
        icon.texture:SetTexture(134400) -- question mark fallback
        icon.texture:SetDesaturated(true)
    end

    -- Cooldown sweep (CooldownFrameTemplate)
    if eta and eta > 0 then
        local now = GetTime and GetTime() or 0
        icon.cooldown:SetCooldown(now, eta)
    else
        icon.cooldown:Clear()
    end
end

--[[ ---------------------------------------------------------------
    UI.ClearIcons()
----------------------------------------------------------------- ]]
function UI.ClearIcons()
    for i, icon in ipairs(UI.icons) do
        icon.texture:SetTexture(nil)
        icon.cooldown:Clear()
    end
end

--[[ ---------------------------------------------------------------
    Subscribe to Engine recommendations (event-driven, no polling)
----------------------------------------------------------------- ]]

RP.RegisterCallback("RP_RECOMMENDATIONS_UPDATED", function(_, recs)
    if not recs or #recs == 0 then
        UI.ClearIcons()
        return
    end
    local count = #UI.icons
    for i = 1, count do
        local rec = recs[i]
        if rec then
            UI.SetIcon(i, rec.spellID, rec.eta)
        else
            -- No recommendation for this slot
            local icon = UI.icons[i]
            if icon then
                icon.texture:SetTexture(nil)
                icon.cooldown:Clear()
            end
        end
    end
end)

--[[ ---------------------------------------------------------------
    Slash command: /rotapop
----------------------------------------------------------------- ]]

SLASH_ROTAPOP1 = "/rotapop"
SLASH_ROTAPOP2 = "/rp"
SlashCmdList["ROTAPOP"] = function(msg)
    msg = (msg or ""):lower():trim()
    if msg == "lock" then
        RP.db.locked = true
        UI.anchor:EnableMouse(false)
        print("|cff00ccffRotaPop:|r Frame locked.")
    elseif msg == "unlock" then
        RP.db.locked = false
        UI.anchor:EnableMouse(true)
        print("|cff00ccffRotaPop:|r Frame unlocked — drag to move.")
    elseif msg == "profile" then
        print("|cff00ccffRotaPop:|r Active profile: " ..
              (RP.Engine.activeProfile or "none"))
    else
        print("|cff00ccffRotaPop|r v" .. RP.version)
        print("  /rotapop lock   — lock frame position")
        print("  /rotapop unlock — unlock frame (drag to move)")
        print("  /rotapop profile — show active profile")
    end
end

--[[ ---------------------------------------------------------------
    Init hook (fired via dispatcher on PLAYER_LOGIN)
----------------------------------------------------------------- ]]
RP.RegisterCallback("RP_SPELL_UPDATE_COOLDOWN", function()
    -- Lazy-init UI on first data event (PLAYER_LOGIN already fired)
    if not UI.anchor then
        UI.Init()
    end
end)
