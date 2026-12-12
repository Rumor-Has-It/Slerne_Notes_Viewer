-- Receives TimelineReminders reminders sent from Slerne Notes and loads them into the player's
-- TimelineReminders without changing TimelineReminders itself. They go into the Default profile
-- for that boss and difficulty only: its old reminders are cleared first, then it becomes the
-- selected profile, which TimelineReminders reads at every pull (Display/Display.lua,
-- OnEncounterStart). Profiles the player made themselves are never touched.
local addonName, SlerneNotesViewer = ...
local Skin = SlerneNotesViewer.Skin

local TR_PREFIX = "SlerneTR"
-- 2: "2\t<encounterID>\t<difficulty>\t<boss name>\t<!TR2: line>"
local PROTOCOL = 2
C_ChatInfo.RegisterAddonMessagePrefix(TR_PREFIX)

local DIFFICULTY_LABELS = { [1] = "Normal/Heroic", [2] = "Mythic" }

-- TimelineReminders names a fight's first profile L["Default profile"] in its own language
-- (Locales/*.lua). A profile keeps the name it was made with, so every one of them is looked for.
local DEFAULT_PROFILE_NAMES = {
    enUS = "Default profile",
    deDE = "Standardprofil",
    koKR = "기본 프로필",
    ruRU = "Стандартный профиль",
    zhCN = "默认配置文件",
    zhTW = "預設設定檔",
}

local function Print(msg)
    print("Slerne Notes Viewer: " .. msg)
end

----------------------------------------------------------------------------------------------------
-- Setting

function SlerneNotesViewer.GetTRAutoAccept()
    return SlerneNotesViewerDB and SlerneNotesViewerDB.trAutoAccept or false
end

function SlerneNotesViewer.SetTRAutoAccept(on)
    SlerneNotesViewerDB = SlerneNotesViewerDB or {}
    SlerneNotesViewerDB.trAutoAccept = on and true or false
    if SlerneNotesViewer.RefreshTRAutoAccept then SlerneNotesViewer.RefreshTRAutoAccept() end
end

----------------------------------------------------------------------------------------------------
-- TimelineReminders' saved data

-- TimelineReminders' SavedVariables, when it is loaded and they look like its own.
local function TRSaved()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("TimelineReminders")
    local sv = rawget(_G, "LiquidRemindersSaved")
    if not loaded or type(sv) ~= "table" or not tonumber(sv.internalVersion)
        or type(sv.reminders) ~= "table" or type(sv.settings) ~= "table"
        or type(sv.settings.timeline) ~= "table" or type(sv.settings.timeline.selectedProfiles) ~= "table" then
        return nil
    end
    return sv
end

-- The profiles TimelineReminders keeps for one boss and difficulty; nil when it doesn't know the fight.
local function FightProfiles(sv, encounterID, difficulty)
    local byDifficulty = sv.reminders[encounterID] and sv.reminders[encounterID][difficulty]
    return type(byDifficulty) == "table" and byDifficulty or nil
end

-- The name of the fight's Default profile, and true when it has none yet.
local function DefaultProfileName(sv, profiles)
    local own = DEFAULT_PROFILE_NAMES[sv.locale or GetLocale()] or DEFAULT_PROFILE_NAMES.enUS
    if type(profiles[own]) == "table" then return own end
    for _, name in pairs(DEFAULT_PROFILE_NAMES) do
        if type(profiles[name]) == "table" then return name end
    end
    return own, true
end

-- Reads one "!TR2:" export string as TimelineReminders does (EncodeDecode/Parsers/Serialized.lua),
-- including its refusal of strings from a newer TimelineReminders.
local function ReadExportString(line, internalVersion)
    local encoded = line and line:match("!TR2:([%w+/=]+)")
    if not encoded or not (C_EncodingUtil and C_EncodingUtil.DecodeBase64) then return nil, "unreadable" end
    local ok, decoded = pcall(C_EncodingUtil.DecodeBase64, encoded, Enum.Base64Variant.Standard)
    if not ok or not decoded then return nil, "unreadable" end
    local ok2, raw = pcall(C_EncodingUtil.DecompressString, decoded, Enum.CompressionMethod.Deflate)
    if not ok2 or not raw then return nil, "unreadable" end
    local ok3, data = pcall(C_EncodingUtil.DeserializeCBOR, raw)
    if not ok3 or type(data) ~= "table" or not tonumber(data.v) then return nil, "unreadable" end
    if tonumber(data.v) > internalVersion then return nil, "newer" end
    if type(data.r) ~= "table" then return nil, "unreadable" end
    return data.r
end

-- A reminder has the three tables TimelineReminders reads when it shows one.
local function LooksLikeReminder(r)
    return type(r) == "table" and type(r.load) == "table" and type(r.trigger) == "table"
        and type(r.display) == "table"
end

local function CountReminders(reminders)
    local n = 0
    for _, r in pairs(reminders) do
        if LooksLikeReminder(r) then n = n + 1 end
    end
    return n
end

local function Describe(p)
    return string.format("%d reminder%s for %s (%s)", p.count, p.count == 1 and "" or "s",
        p.bossName, DIFFICULTY_LABELS[p.difficulty])
end

local function Import(p)
    if not p then return end

    local sv = TRSaved()
    local profiles = sv and FightProfiles(sv, p.encounterID, p.difficulty)
    if not profiles then
        Print("TimelineReminders isn't ready, so nothing was imported.")
        return
    end

    local selectedProfiles = sv.settings.timeline.selectedProfiles
    selectedProfiles[p.encounterID] = selectedProfiles[p.encounterID] or {}
    local previous = selectedProfiles[p.encounterID][p.difficulty]

    local name, missing = DefaultProfileName(sv, profiles)
    if missing then
        -- As LRP:EmptyProfile makes one, with the options the fight's current profile already has.
        local currentProfile = previous and profiles[previous]
        profiles[name] = {
            reminders = {},
            options = CopyTable(type(currentProfile) == "table" and type(currentProfile.options) == "table"
                and currentProfile.options or {}),
            phaseOffsets = {},
        }
    end
    local profile = profiles[name]
    if type(profile.reminders) ~= "table" then profile.reminders = {} end

    -- Cleared in place: TimelineReminders' window keeps this same table and redraws from it.
    local target = profile.reminders
    wipe(target)

    local imported, skipped = 0, 0
    for id, r in pairs(p.reminders) do
        if LooksLikeReminder(r) then
            -- The flags LRP:SanitizeReminder clears on every import (Sanitize/Reminders.lua).
            r.external = nil
            r.export = nil
            r.groupMode = nil
            target[id] = r
            imported = imported + 1
        else
            skipped = skipped + 1
        end
    end

    -- The selected profile is the one that plays at the pull.
    selectedProfiles[p.encounterID][p.difficulty] = name
    local switched = previous and previous ~= name

    local msg = string.format("loaded %s from %s into your TimelineReminders \"%s\".",
        Describe({ count = imported, bossName = p.bossName, difficulty = p.difficulty }), p.sender, name)
    if skipped > 0 then
        msg = msg .. string.format(" %d unreadable one%s skipped.", skipped, skipped == 1 and " was" or "s were")
    end
    if switched then
        msg = msg .. string.format(" It is now the active profile for this fight instead of \"%s\", which is kept.", previous)
        msg = msg .. " They play at the pull. To see them in TimelineReminders' window, switch boss there or /reload."
    else
        msg = msg .. " They play at the pull. TimelineReminders' window shows them after your next loading screen, or when you switch boss there."
    end
    Print(msg)
end

----------------------------------------------------------------------------------------------------
-- Popup

local pending -- the reminders waiting on the popup

local POPUP_NAME = "SlerneNotesViewerRemindersPopup"
local popup = CreateFrame("Frame", POPUP_NAME, UIParent, "BackdropTemplate")
popup:SetSize(420, 220)
popup:SetPoint("CENTER", 0, 120)
popup:SetFrameStrata("FULLSCREEN_DIALOG")
popup:SetFrameLevel(800) -- above the Viewer window and its own dialogs
popup:EnableMouse(true)
popup:SetMovable(true)
popup:RegisterForDrag("LeftButton")
popup:SetScript("OnDragStart", popup.StartMoving)
popup:SetScript("OnDragStop", popup.StopMovingOrSizing)
Skin.OuterFrame(popup)
if popup.SetBackdropColor then popup:SetBackdropColor(0.06, 0.04, 0.08, 1) end
if popup._snGrad then popup._snGrad:SetColorTexture(0.06, 0.04, 0.08, 1) end
popup:Hide()
tinsert(UISpecialFrames, POPUP_NAME)

local popupTitle = popup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
popupTitle:SetPoint("TOP", 0, -20); popupTitle:SetText("Timeline Reminders")
Skin.Title(popupTitle)

local popupBody = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
popupBody:SetPoint("TOP", popupTitle, "BOTTOM", 0, -12)
popupBody:SetWidth(370)
popupBody:SetTextColor(1, 1, 1)

local popupNote = popup:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
popupNote:SetPoint("TOP", popupBody, "BOTTOM", 0, -8)
popupNote:SetWidth(370)
popupNote:SetTextColor(0.8, 0.8, 0.8)
popupNote:SetText("They replace the reminders in your Default profile for this fight, which becomes the active profile. Profiles you made yourself aren't touched.")

local popupCheck = CreateFrame("CheckButton", nil, popup, "UICheckButtonTemplate")
popupCheck:SetSize(24, 24)
popupCheck:SetPoint("BOTTOMLEFT", 26, 52)
if popupCheck.GetCheckedTexture then Skin.TintTexture(popupCheck:GetCheckedTexture()) end
local popupCheckLbl = popupCheck:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
popupCheckLbl:SetPoint("LEFT", popupCheck, "RIGHT", 4, 0)
popupCheckLbl:SetText("Always accept from my raid leader and assistants")
popupCheckLbl:SetTextColor(1, 1, 1)
popupCheck:SetScript("OnClick", function(self) SlerneNotesViewer.SetTRAutoAccept(self:GetChecked()) end)

local importBtn = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
importBtn:SetSize(100, 26); importBtn:SetPoint("BOTTOMLEFT", 80, 16); importBtn:SetText("Import")
importBtn:SetScript("OnClick", function()
    local p = pending
    popup:Hide()
    Import(p)
end)
Skin.Button(importBtn)

local laterBtn = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
laterBtn:SetSize(100, 26); laterBtn:SetPoint("BOTTOMRIGHT", -80, 16); laterBtn:SetText("Not now")
laterBtn:SetScript("OnClick", function() popup:Hide() end)
Skin.Button(laterBtn)

popup:SetScript("OnHide", function()
    -- Closed without importing (Not now, Escape): drop what was offered.
    pending = nil
end)

function SlerneNotesViewer.RefreshTRAutoAccept()
    popupCheck:SetChecked(SlerneNotesViewer.GetTRAutoAccept())
end

local function ShowPopup()
    popupBody:SetText(string.format("%s sent %s. Import them into your TimelineReminders?",
        pending.sender, Describe(pending)))
    popupCheck:SetChecked(SlerneNotesViewer.GetTRAutoAccept())
    popup:Show()
    popup:Raise()
end

----------------------------------------------------------------------------------------------------
-- Receiving

local function IsMe(name)
    return name == UnitName("player") or UnitIsUnit(name, "player")
end

local function SenderAllowed(name, channel)
    if IsMe(name) then
        -- Your own group sends echo back to you; only the solo test (a whisper to yourself) counts.
        return channel == "WHISPER"
    end
    return IsInGroup() and (UnitIsGroupLeader(name) or UnitIsGroupAssistant(name)) and true or false
end

local function OnComplete(payload, channel, sender)
    local name = Ambiguate(sender, "none")
    if not SenderAllowed(name, channel) then
        if not IsMe(name) then
            Print(name .. " sent TimelineReminders reminders, but only the group leader or an assistant can, so they were ignored.")
        end
        return
    end

    local protocolText, encounterText, diffText, bossName, line = strsplit("\t", payload, 5)
    local protocol = tonumber(protocolText)
    if not protocol or protocol > PROTOCOL then
        Print(name .. " sent reminders from a newer Slerne Notes. Update Slerne Notes Viewer to receive them.")
        return
    elseif protocol < PROTOCOL then
        Print(name .. " sent reminders from an older Slerne Notes. They need to update Slerne Notes to send them.")
        return
    end
    local encounterID, difficulty = tonumber(encounterText), tonumber(diffText)
    if not encounterID or not (difficulty == 1 or difficulty == 2) or not line then return end
    if not bossName or bossName == "" then bossName = "boss " .. encounterID end

    local sv = TRSaved()
    if not sv then
        Print(name .. " sent TimelineReminders reminders, but TimelineReminders isn't installed or enabled.")
        return
    end

    local reminders, why = ReadExportString(line, tonumber(sv.internalVersion))
    if not reminders then
        if why == "newer" then
            Print(name .. " sent reminders from a newer TimelineReminders. Update TimelineReminders to import them.")
        else
            Print(name .. " sent TimelineReminders reminders that couldn't be read.")
        end
        return
    end

    if not FightProfiles(sv, encounterID, difficulty) then
        Print(string.format("%s sent reminders for %s (%s), but your TimelineReminders doesn't have that fight. Update TimelineReminders.",
            name, bossName, DIFFICULTY_LABELS[difficulty]))
        return
    end

    local count = CountReminders(reminders)
    if count == 0 then
        Print(name .. " sent TimelineReminders reminders that couldn't be read.")
        return
    end

    local offer = {
        sender = name, encounterID = encounterID, difficulty = difficulty, bossName = bossName,
        reminders = reminders, count = count,
    }
    if SlerneNotesViewer.GetTRAutoAccept() then
        popup:Hide()
        Import(offer)
    else
        pending = offer -- a newer send replaces one still waiting
        ShowPopup()
    end
end

-- Chunks arrive as "msgID:part:total:text", as canvases do; kept apart per sender.
local chunks, chunkTime = {}, {}

C_Timer.NewTicker(20, function()
    local now = GetTime()
    for key, t in pairs(chunkTime) do
        if now - t > 60 then chunks[key] = nil; chunkTime[key] = nil end
    end
end)

local listener = CreateFrame("Frame")
listener:RegisterEvent("CHAT_MSG_ADDON")
listener:SetScript("OnEvent", function(_, _, prefix, text, channel, sender)
    if prefix ~= TR_PREFIX or not sender then return end
    local msgID, part, total, data = strsplit(":", text or "", 4)
    part, total = tonumber(part), tonumber(total)
    if not (tonumber(msgID) and part and total and data) then return end

    local key = sender .. ":" .. msgID
    chunks[key] = chunks[key] or {}
    chunks[key][part] = data
    chunkTime[key] = GetTime()

    for i = 1, total do
        if not chunks[key][i] then return end
    end
    local payload = table.concat(chunks[key], "", 1, total)
    chunks[key], chunkTime[key] = nil, nil
    OnComplete(payload, channel, sender)
end)
