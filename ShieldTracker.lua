-- ShieldTracker: Force Reactive Disk durability tracker for 1.12.1

if ShieldTracker_Classic then setfenv(1, ShieldTracker_Classic) end   -- newer clients, see Classic.lua

-- Saved variables (per character)
ShieldTracker_Settings = ShieldTracker_Settings or {}

-- Locals
local ST = {}
ST.currentDur = 0
ST.maxDur = 0
ST.testMode = false
ST.testDur = 47
ST.testMax = 50
ST.locked = true
ST.FRD_NAME = "Force Reactive Disk"
ST.SHIELD_SLOT = 17 -- off-hand/shield

local defaults = {
    warnThreshold = 10,
    warnPct = 15,        -- blink at/below this % (set with /st warn 15%)
    warnSound = true,    -- one soft sound when crossing the threshold
    locked = false,
    scale = 1.0,
    posX = nil,
    posY = nil,
}

---------------------------------------------------------------------------
-- Tooltip scanner
---------------------------------------------------------------------------
local scanTooltip

local function CreateScanTooltip()
    if scanTooltip then return end
    scanTooltip = CreateFrame("GameTooltip", "ShieldTrackerScanTooltip", nil, "GameTooltipTemplate")
    scanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
end

local function ScanDurability()
    if ST.testMode then
        return ST.testDur, ST.testMax
    end

    -- newer clients give the durability directly
    if CLASSIC_CLIENT then
        return GetInventoryItemDurability(ST.SHIELD_SLOT)
    end

    CreateScanTooltip()
    -- FIX: re-set the owner every scan. A hidden GameTooltip loses its owner,
    -- after which SetInventoryItem silently fills nothing -> stale values.
    scanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
    scanTooltip:ClearLines()
    scanTooltip:SetInventoryItem("player", ST.SHIELD_SLOT)

    for i = 1, scanTooltip:NumLines() do
        local line = getglobal("ShieldTrackerScanTooltipTextLeft" .. i)
        local text = line and line:GetText()
        if text then
            local _, _, cur, mx = string.find(text, "(%d+) / (%d+)")
            if cur and string.find(text, DURABILITY or "Durability") then
                scanTooltip:Hide()
                return tonumber(cur), tonumber(mx)
            end
        end
    end
    scanTooltip:Hide()
    return nil, nil
end

---------------------------------------------------------------------------
-- Check if Force Reactive Disk is equipped
---------------------------------------------------------------------------
local function IsFRDEquipped()
    if ST.testMode then return true end
    local link = GetInventoryItemLink("player", ST.SHIELD_SLOT)
    if link and string.find(link, ST.FRD_NAME) then
        return true
    end
    return false
end

---------------------------------------------------------------------------
-- UI creation
---------------------------------------------------------------------------
local frame = CreateFrame("Frame", "ShieldTrackerFrame", UIParent)
frame:SetWidth(160)
frame:SetHeight(48)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:SetClampedToScreen(true)
frame:Hide()

frame:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
frame:SetBackdropColor(0, 0, 0, 0.8)
frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)

-- Drag handling
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function()
    if not ST.locked then
        frame:StartMoving()
    end
end)
frame:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    -- FIX: StartMoving re-anchors the frame (usually to BOTTOMLEFT/TOPLEFT),
    -- so save the whole anchor. Restoring those offsets against CENTER pushed
    -- the frame to the bottom-right corner.
    local point, _, relPoint, x, y = frame:GetPoint(1)
    ShieldTracker_Settings.point = point
    ShieldTracker_Settings.relPoint = relPoint
    ShieldTracker_Settings.posX = x
    ShieldTracker_Settings.posY = y
end)

-- Title
local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
title:SetPoint("TOP", frame, "TOP", 0, -5)
title:SetText("FRD Durability")
title:SetTextColor(1, 0.82, 0)

-- Status bar background
local barBg = frame:CreateTexture(nil, "BACKGROUND")
barBg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
barBg:SetVertexColor(0.15, 0.15, 0.15, 1)
barBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -18)
barBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 16)

-- Status bar
local bar = CreateFrame("StatusBar", "ShieldTrackerBar", frame)
bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -18)
bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 16)
bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
bar:SetStatusBarColor(0.0, 0.8, 0.0)
bar:SetMinMaxValues(0, 1)
bar:SetValue(1)

-- Durability text
local durText = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
durText:SetPoint("CENTER", bar, "CENTER", 0, 0)
durText:SetText("0 / 0")

-- Percentage text
local pctText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
pctText:SetPoint("TOP", bar, "BOTTOM", 0, -2)
pctText:SetText("100%")

-- Warning flash state
local flashState = 0
local flashDir = 1
local FLASH_SPEED = 2

---------------------------------------------------------------------------
-- Display update
---------------------------------------------------------------------------
local function UpdateDisplay()
    local cur, mx
    if ST.testMode then
        cur, mx = ST.testDur, ST.testMax
    else
        cur, mx = ST.currentDur, ST.maxDur
    end

    if not cur or not mx or mx == 0 then
        durText:SetText("? / ?")
        pctText:SetText("?%")
        bar:SetValue(0)
        return
    end

    local pct = cur / mx
    durText:SetText(cur .. " / " .. mx)
    pctText:SetText(math.floor(pct * 100 + 0.5) .. "%")
    bar:SetMinMaxValues(0, mx)
    bar:SetValue(cur)

    -- Color the bar based on percentage
    if pct > 0.5 then
        bar:SetStatusBarColor(0.0, 0.8, 0.0) -- green
    elseif not ST.IsLow(cur, mx) then
        bar:SetStatusBarColor(1.0, 0.8, 0.0) -- yellow
    else
        bar:SetStatusBarColor(1.0, 0.0, 0.0) -- red
    end
end

---------------------------------------------------------------------------
-- Warning flash via OnUpdate
---------------------------------------------------------------------------
-- Is durability at/below the warning level? Uses the % setting if set,
-- otherwise the old absolute threshold.
local function IsLow(cur, mx)
    if not cur or not mx or mx == 0 then return false end
    local pctSetting = ShieldTracker_Settings.warnPct
    if pctSetting then
        return (cur / mx) * 100 <= pctSetting
    end
    return cur <= (ShieldTracker_Settings.warnThreshold or defaults.warnThreshold)
end
ST.IsLow = IsLow

-- Gentle warning: the frame stays fully visible; only the border and bar
-- pulse between their normal colour and red, about once per 1.6 seconds.
local wasLow = false
local pulseT = 0
frame:SetScript("OnUpdate", function()
    local cur, mx
    if ST.testMode then
        cur, mx = ST.testDur, ST.testMax
    else
        cur, mx = ST.currentDur, ST.maxDur
    end

    local low = IsLow(cur, mx)

    if low and not wasLow then
        -- Crossed the threshold: one soft sound + one chat line, no spam.
        if ShieldTracker_Settings.warnSound ~= false then
            PlaySound("RaidWarning")
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: |cffff4040Force Reactive Disk durability low (" ..
            cur .. "/" .. mx .. ")|r")
    end
    wasLow = low

    if low then
        pulseT = pulseT + (arg1 or 0)
        -- 0..1..0 smooth wave, period ~1.6s
        local w = (math.sin(pulseT * 3.9) + 1) / 2
        -- FIX: the old pulse only shifted the bar between two near-identical
        -- reds, so it looked static. Now three parts pulse together:
        -- border grey <-> bright red, background black <-> dark red,
        -- bar dark red <-> bright red.
        frame:SetBackdropBorderColor(0.6 + 0.4 * w, 0.6 - 0.6 * w, 0.6 - 0.6 * w, 1)
        frame:SetBackdropColor(0.45 * w, 0, 0, 0.8)
        bar:SetStatusBarColor(0.45 + 0.55 * w, 0, 0)
    elseif pulseT ~= 0 then
        pulseT = 0
        frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
        frame:SetBackdropColor(0, 0, 0, 0.8)
        UpdateDisplay() -- restore normal bar colour
    end
end)

---------------------------------------------------------------------------
-- Rescan durability and refresh
---------------------------------------------------------------------------
local function RescanDurability()
    if ST.testMode then
        UpdateDisplay()
        return
    end

    if not IsFRDEquipped() then
        frame:Hide()
        return
    end

    local cur, mx = ScanDurability()
    if cur and mx then
        ST.currentDur = cur
        ST.maxDur = mx
        UpdateDisplay()
        frame:Show()
    end
end

---------------------------------------------------------------------------
-- Event frame
---------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame", "ShieldTrackerEventFrame", UIParent)
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
eventFrame:RegisterEvent("UPDATE_INVENTORY_ALERTS")       -- fires on durability changes
eventFrame:RegisterEvent("CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF")
eventFrame:RegisterEvent("CHAT_MSG_SPELL_SELF_DAMAGE")    -- some FRD procs log here
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

-- One reusable timer: rescan a few times after a proc, because the server
-- updates durability with a variable delay. Also poll every 1s in combat.
local timer = CreateFrame("Frame")
local rescanAt = {}          -- pending rescan times
local inCombat = false
local nextPoll = 0
local function ScheduleRescans()
    local now = GetTime()
    rescanAt[1], rescanAt[2], rescanAt[3] = now + 0.15, now + 0.5, now + 1.2
end
timer:SetScript("OnUpdate", function()
    local now = GetTime()
    local due = false
    for i = 1, 3 do
        if rescanAt[i] and now >= rescanAt[i] then rescanAt[i] = nil; due = true end
    end
    if inCombat and now >= nextPoll then
        nextPoll = now + 1
        due = true
    end
    if due then RescanDurability() end
end)

-- Global event handler so it can be called from /script
function ShieldTracker_OnEvent(event, a1, a2, a3, a4)
    if event == "PLAYER_LOGIN" then
        -- Load settings
        if ShieldTracker_Settings.warnThreshold == nil then
            ShieldTracker_Settings.warnThreshold = defaults.warnThreshold
        end
        if ShieldTracker_Settings.warnPct == nil and not ShieldTracker_Settings.warnAbsolute then
            ShieldTracker_Settings.warnPct = defaults.warnPct
        end
        if ShieldTracker_Settings.warnSound == nil then
            ShieldTracker_Settings.warnSound = defaults.warnSound
        end
        if ShieldTracker_Settings.locked == nil then
            ShieldTracker_Settings.locked = defaults.locked
        end
        ST.locked = ShieldTracker_Settings.locked

        -- Restore scale
        local scale = ShieldTracker_Settings.scale or defaults.scale
        frame:SetScale(scale)

        -- Restore position
        if ShieldTracker_Settings.posX and ShieldTracker_Settings.posY then
            frame:ClearAllPoints()
            frame:SetPoint(ShieldTracker_Settings.point or "CENTER", UIParent,
                ShieldTracker_Settings.relPoint or "CENTER",
                ShieldTracker_Settings.posX, ShieldTracker_Settings.posY)
        end

        -- Initial scan after a short delay (let UI settle)
        local delayFrame = CreateFrame("Frame")
        local elapsed = 0
        delayFrame:SetScript("OnUpdate", function()
            elapsed = elapsed + arg1
            if elapsed > 1 then
                delayFrame:SetScript("OnUpdate", nil)
                RescanDurability()
            end
        end)

        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r loaded. Type |cffffd100/st help|r for all commands.")

    elseif event == "UNIT_INVENTORY_CHANGED" then
        local unit = a1 or arg1
        if unit == "player" then
            RescanDurability()
        end

    elseif event == "UPDATE_INVENTORY_ALERTS" then
        RescanDurability()

    elseif event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
    elseif event == "PLAYER_REGEN_ENABLED" then
        inCombat = false
        ScheduleRescans()

    elseif event == "CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF" or event == "CHAT_MSG_SPELL_SELF_DAMAGE" then
        local msg = a1 or arg1
        if msg and string.find(msg, "Force Reactive Disk") then
            if ST.testMode then
                -- Decrement test durability
                ST.testDur = ST.testDur - 1
                if ST.testDur < 0 then ST.testDur = 0 end
                UpdateDisplay()
            else
                -- FIX: reuse one timer (the old code made a new frame per proc)
                -- and retry a few times until the server has updated durability.
                ScheduleRescans()
            end
        end
    end
end

eventFrame:SetScript("OnEvent", function()
    ShieldTracker_OnEvent(event, arg1, arg2, arg3, arg4)
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
SLASH_SHIELDTRACKER1 = "/shieldtracker"
SLASH_SHIELDTRACKER2 = "/st"

SlashCmdList["SHIELDTRACKER"] = function(msg)
    msg = string.lower(msg or "")

    if msg == "show" then
        if frame:IsVisible() then
            frame:Hide()
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Frame hidden.")
        else
            RescanDurability()
            frame:Show()
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Frame shown.")
        end

    elseif msg == "lock" then
        ST.locked = true
        ShieldTracker_Settings.locked = true
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Frame locked.")

    elseif msg == "unlock" then
        ST.locked = false
        ShieldTracker_Settings.locked = false
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Frame unlocked. Drag to move.")

    elseif msg == "test" then
        if ST.testMode then
            ST.testMode = false
            frame:Hide()
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Test mode |cffff0000OFF|r.")
            RescanDurability() -- re-check real state
        else
            ST.testMode = true
            ST.testDur = 47
            ST.testMax = 50
            frame:Show()
            UpdateDisplay()
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Test mode |cff00ff00ON|r (47/50). Use '/st testproc' to simulate procs.")
        end

    elseif msg == "testproc" then
        if not ST.testMode then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Enable test mode first with '/st test'.")
            return
        end
        ShieldTracker_OnEvent("CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF",
            "Your Force Reactive Disk hits Mob for 10 Nature damage.")
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Simulated proc. Durability: " .. ST.testDur .. "/" .. ST.testMax)

    elseif msg == "testreset" then
        if not ST.testMode then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Enable test mode first with '/st test'.")
            return
        end
        ST.testDur = ST.testMax
        UpdateDisplay()
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Test durability reset to " .. ST.testDur .. "/" .. ST.testMax .. ".")

    elseif msg == "testsim" then
        if not ST.testMode then
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Enable test mode first with '/st test'.")
            return
        end
        if ST.simRunning then
            ST.simRunning = false
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Simulation stopped.")
            return
        end
        ST.simRunning = true
        local simFrame = CreateFrame("Frame")
        local simElapsed = 0
        simFrame:SetScript("OnUpdate", function()
            if not ST.simRunning or not ST.testMode or ST.testDur <= 0 then
                ST.simRunning = false
                simFrame:SetScript("OnUpdate", nil)
                DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Simulation finished.")
                return
            end
            simElapsed = simElapsed + arg1
            if simElapsed >= 1 then
                simElapsed = 0
                ShieldTracker_OnEvent("CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF",
                    "Your Force Reactive Disk hits Mob for 10 Nature damage.")
            end
        end)
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Simulation running (1 proc/sec). Type '/st testsim' to stop.")

    elseif msg == "sound" then
        ShieldTracker_Settings.warnSound = not (ShieldTracker_Settings.warnSound ~= false)
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Warning sound " ..
            (ShieldTracker_Settings.warnSound and "on" or "off") .. ".")

    elseif string.find(msg, "^warn%s*(%d+)") then
        local _, _, val, pct = string.find(msg, "^warn%s*(%d+)%s*(%%?)")
        val = tonumber(val)
        if val and val >= 0 then
            if pct == "%" then
                ShieldTracker_Settings.warnPct = val
                ShieldTracker_Settings.warnAbsolute = nil
                DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Warning at " .. val .. "% durability.")
            else
                ShieldTracker_Settings.warnThreshold = val
                ShieldTracker_Settings.warnPct = nil
                ShieldTracker_Settings.warnAbsolute = true
                DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Warning at " .. val .. " durability points.")
            end
            UpdateDisplay()
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Usage: /st warn <number>")
        end

    elseif string.find(msg, "^scale%s*(.+)") then
        local _, _, val = string.find(msg, "^scale%s*(.+)")
        val = tonumber(val)
        if val and val >= 0.5 and val <= 2.0 then
            ShieldTracker_Settings.scale = val
            frame:SetScale(val)
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Scale set to " .. val .. ".")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Usage: /st scale <0.5-2.0>")
        end

    elseif msg == "status" then
        local mode = ST.testMode and "TEST" or "LIVE"
        local lockStr = ST.locked and "locked" or "unlocked"
        local equipped = IsFRDEquipped() and "yes" or "no"
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r Status:")
        DEFAULT_CHAT_FRAME:AddMessage("  Mode: " .. mode)
        DEFAULT_CHAT_FRAME:AddMessage("  FRD equipped: " .. equipped)
        DEFAULT_CHAT_FRAME:AddMessage("  Frame: " .. lockStr)
        if ShieldTracker_Settings.warnPct then
            DEFAULT_CHAT_FRAME:AddMessage("  Warning at: " .. ShieldTracker_Settings.warnPct .. "%")
        else
            DEFAULT_CHAT_FRAME:AddMessage("  Warning at: " .. (ShieldTracker_Settings.warnThreshold or defaults.warnThreshold) .. " points")
        end
        DEFAULT_CHAT_FRAME:AddMessage("  Warning sound: " .. ((ShieldTracker_Settings.warnSound ~= false) and "on" or "off"))
        DEFAULT_CHAT_FRAME:AddMessage("  Scale: " .. (ShieldTracker_Settings.scale or defaults.scale))
        if ST.testMode then
            DEFAULT_CHAT_FRAME:AddMessage("  Test durability: " .. ST.testDur .. "/" .. ST.testMax)
        elseif ST.currentDur and ST.maxDur and ST.maxDur > 0 then
            DEFAULT_CHAT_FRAME:AddMessage("  Durability: " .. ST.currentDur .. "/" .. ST.maxDur)
        end

    elseif msg == "reset" then
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
        ShieldTracker_Settings.posX = nil
        ShieldTracker_Settings.posY = nil
        ShieldTracker_Settings.point = nil
        ShieldTracker_Settings.relPoint = nil
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffShieldTracker|r: Position reset to center.")

    else
        -- "/st", "/st help" or anything unknown shows the full command list
        local function H(text) DEFAULT_CHAT_FRAME:AddMessage(text) end
        local C, Y, G = "|cff00ccff", "|cffffd100", "|cff999999"
        H(C .. "ShieldTracker|r - Force Reactive Disk durability tracker")
        H(Y .. "Frame|r")
        H("  /st show " .. G .. "- show or hide the frame|r")
        H("  /st unlock " .. G .. "- allow dragging the frame|r")
        H("  /st lock " .. G .. "- lock the frame in place|r")
        H("  /st reset " .. G .. "- move the frame back to the centre|r")
        H("  /st scale <0.5-2.0> " .. G .. "- frame size, e.g. /st scale 1.2|r")
        H(Y .. "Low durability warning|r")
        H("  /st warn <n>% " .. G .. "- warn at a percentage, e.g. /st warn 15%  (default)|r")
        H("  /st warn <n> " .. G .. "- warn at durability points, e.g. /st warn 10|r")
        H("  /st sound " .. G .. "- turn the warning sound on/off|r")
        H(G .. "  When low: border and bar pulse red, plus one chat line and sound.|r")
        H(Y .. "Info & testing|r")
        H("  /st status " .. G .. "- show current settings and durability|r")
        H("  /st test " .. G .. "- toggle test mode (fake 47/50 durability)|r")
        H("  /st testproc " .. G .. "- simulate one shield proc|r")
        H("  /st testsim " .. G .. "- start/stop simulated procs (1 per second)|r")
        H("  /st testreset " .. G .. "- refill test durability|r")
        H(G .. "  /shieldtracker works too. Type /st help to see this list again.|r")
    end
end
