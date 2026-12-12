local addonName, SlerneNotesViewer = ...
local frame = SlerneNotesViewer.frame

frame:SetSize(1540, 1002)
frame:SetPoint("CENTER")
frame:SetFrameStrata("FULLSCREEN_DIALOG")
frame:EnableMouse(true)
frame:SetMovable(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:Hide()

tinsert(UISpecialFrames, "SlerneNotesViewerFrame")

local bg = CreateFrame("Frame", nil, frame, "BackdropTemplate")
bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 110, 0)
bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
bg:SetFrameLevel(frame:GetFrameLevel() + 5)
SlerneNotesViewer.Skin.OuterFrame(bg)

local tabBar = CreateFrame("Frame", nil, frame)
tabBar:SetSize(90, 920)
tabBar:SetPoint("TOPLEFT", 10, -10)
tabBar:SetFrameLevel(frame:GetFrameLevel() + 1)

local btnNotes = CreateFrame("Button", nil, tabBar, "UIPanelButtonTemplate")
btnNotes:SetSize(108, 54); btnNotes:SetPoint("TOPRIGHT", tabBar, "TOPRIGHT", 22, -16)
btnNotes:SetText("Notes")

local btnSettings = CreateFrame("Button", nil, tabBar, "UIPanelButtonTemplate")
btnSettings:SetSize(108, 54); btnSettings:SetPoint("TOPRIGHT", btnNotes, "BOTTOMRIGHT", 0, -10)
btnSettings:SetText("Settings")

SlerneNotesViewer.Skin.FolderTab(btnNotes)
SlerneNotesViewer.Skin.FolderTab(btnSettings)

local CONTENT_INSET = 22
local CONTENT_LEVEL = frame:GetFrameLevel() + 15

local notesTab = CreateFrame("Frame", nil, frame)
notesTab:SetPoint("TOPLEFT", bg, "TOPLEFT", CONTENT_INSET, -CONTENT_INSET)
notesTab:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -CONTENT_INSET, CONTENT_INSET)
notesTab:SetFrameLevel(CONTENT_LEVEL)

local settingsTab = CreateFrame("Frame", nil, frame)
settingsTab:SetPoint("TOPLEFT", bg, "TOPLEFT", CONTENT_INSET, -CONTENT_INSET)
settingsTab:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -CONTENT_INSET, CONTENT_INSET)
settingsTab:SetFrameLevel(CONTENT_LEVEL)
settingsTab:Hide()

SlerneNotesViewer.Skin.AttachSecret(bg, function() return settingsTab:IsShown() end)

local header = CreateFrame("Frame", nil, notesTab, "BackdropTemplate")
header:SetHeight(42)
header:SetPoint("TOPLEFT", 0, 0)
header:SetPoint("TOPRIGHT", 0, 0)
SlerneNotesViewer.Skin.Panel(header)

local lbl = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
lbl:SetPoint("LEFT", 15, 0)
lbl:SetText("Canvas:")
SlerneNotesViewer.Skin.Title(lbl)

local canvasDropdown = CreateFrame("DropdownButton", "SlerneNotesViewerCanvasDropdown", header, "WowStyle1DropdownTemplate")
canvasDropdown:SetPoint("LEFT", lbl, "RIGHT", 12, 0)
canvasDropdown:SetWidth(260)
canvasDropdown:SetupMenu(function(dropdown, root)
    local canvases = (SlerneNotesViewer.GetCanvases and SlerneNotesViewer.GetCanvases()) or {}
    local live, archived = {}, {}
    for name in pairs(canvases) do
        if SlerneNotesViewer.IsCanvasArchived(name) then
            table.insert(archived, name)
        else
            table.insert(live, name)
        end
    end
    table.sort(live)
    table.sort(archived)

    if #live == 0 and #archived == 0 then
        root:CreateButton("(no canvases received yet)", function() end)
        return
    end

    local function isActive(name)
        return name == (SlerneNotesViewer.GetActiveCanvas and SlerneNotesViewer.GetActiveCanvas())
    end

    for _, name in ipairs(live) do
        root:CreateRadio(name,
            function() return isActive(name) end,
            function() SlerneNotesViewer.SetActiveCanvas(name) end)
    end

    if #archived > 0 then
        local aMenu = root:CreateButton("Archive")
        for _, name in ipairs(archived) do
            aMenu:CreateRadio(name,
                function() return isActive(name) end,
                function() SlerneNotesViewer.SetActiveCanvas(name) end)
        end
    end
end)
SlerneNotesViewer.Skin.Dropdown(canvasDropdown)

function SlerneNotesViewer.RefreshCanvasDropdown()
    if canvasDropdown.GenerateMenu then canvasDropdown:GenerateMenu() end
end

function SlerneNotesViewer.UpdateHeader()
    SlerneNotesViewer.RefreshCanvasDropdown()
    if SlerneNotesViewer.RefreshArchiveButton then SlerneNotesViewer.RefreshArchiveButton() end
end

local exitBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
exitBtn:SetSize(100, 30)
exitBtn:SetPoint("RIGHT", -10, 0)
exitBtn:SetText("Exit")
exitBtn:SetScript("OnClick", function() frame:Hide() end)
SlerneNotesViewer.Skin.Button(exitBtn)

local confirmDel = CreateFrame("Frame", "SlerneNotesViewerConfirmDelete", frame, "BackdropTemplate")
confirmDel:SetSize(360, 120)
confirmDel:SetPoint("CENTER")
confirmDel:SetFrameStrata("FULLSCREEN_DIALOG")
confirmDel:SetFrameLevel(frame:GetFrameLevel() + 300)
confirmDel:EnableMouse(true)
SlerneNotesViewer.Skin.OuterFrame(confirmDel)
if confirmDel.SetBackdropColor then confirmDel:SetBackdropColor(0.06, 0.04, 0.08, 1) end
if confirmDel._snGrad then confirmDel._snGrad:SetColorTexture(0.06, 0.04, 0.08, 1) end
confirmDel:Hide()

local confirmDelTitle = confirmDel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
confirmDelTitle:SetPoint("TOP", 0, -25)
SlerneNotesViewer.Skin.Title(confirmDelTitle)

local confirmDelYes = CreateFrame("Button", nil, confirmDel, "UIPanelButtonTemplate")
confirmDelYes:SetSize(90, 26)
confirmDelYes:SetPoint("BOTTOMLEFT", 50, 20)
confirmDelYes:SetText("Delete")
confirmDelYes:SetScript("OnClick", function()
    SlerneNotesViewer.DeleteActiveCanvas()
    confirmDel:Hide()
end)
SlerneNotesViewer.Skin.Button(confirmDelYes)

local confirmDelNo = CreateFrame("Button", nil, confirmDel, "UIPanelButtonTemplate")
confirmDelNo:SetSize(90, 26)
confirmDelNo:SetPoint("BOTTOMRIGHT", -50, 20)
confirmDelNo:SetText("Cancel")
confirmDelNo:SetScript("OnClick", function() confirmDel:Hide() end)
SlerneNotesViewer.Skin.Button(confirmDelNo)

local confirmArch = CreateFrame("Frame", "SlerneNotesViewerConfirmArchive", frame, "BackdropTemplate")
confirmArch:SetSize(360, 140)
confirmArch:SetPoint("CENTER")
confirmArch:SetFrameStrata("FULLSCREEN_DIALOG")
confirmArch:SetFrameLevel(frame:GetFrameLevel() + 300)
confirmArch:EnableMouse(true)
SlerneNotesViewer.Skin.OuterFrame(confirmArch)
if confirmArch.SetBackdropColor then confirmArch:SetBackdropColor(0.06, 0.04, 0.08, 1) end
if confirmArch._snGrad then confirmArch._snGrad:SetColorTexture(0.06, 0.04, 0.08, 1) end
confirmArch:Hide()

local confirmArchTitle = confirmArch:CreateFontString(nil, "OVERLAY", "GameFontNormal")
confirmArchTitle:SetPoint("TOP", 0, -22)
SlerneNotesViewer.Skin.Title(confirmArchTitle)

local confirmArchBody = confirmArch:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
confirmArchBody:SetPoint("TOP", confirmArchTitle, "BOTTOM", 0, -10)
confirmArchBody:SetWidth(310)
confirmArchBody:SetText("It moves into the Archive folder in the canvas dropdown. Nothing is deleted.")
confirmArchBody:SetTextColor(0.8, 0.8, 0.8)

local confirmArchYes = CreateFrame("Button", nil, confirmArch, "UIPanelButtonTemplate")
confirmArchYes:SetSize(90, 26)
confirmArchYes:SetPoint("BOTTOMLEFT", 55, 18)
confirmArchYes:SetText("Archive")
confirmArchYes:SetScript("OnClick", function()
    SlerneNotesViewer.SetCanvasArchived(SlerneNotesViewer.GetActiveCanvas(), true)
    SlerneNotesViewer.UpdateHeader()
    confirmArch:Hide()
end)
SlerneNotesViewer.Skin.Button(confirmArchYes)

local confirmArchNo = CreateFrame("Button", nil, confirmArch, "UIPanelButtonTemplate")
confirmArchNo:SetSize(90, 26)
confirmArchNo:SetPoint("BOTTOMRIGHT", -55, 18)
confirmArchNo:SetText("Cancel")
confirmArchNo:SetScript("OnClick", function() confirmArch:Hide() end)
SlerneNotesViewer.Skin.Button(confirmArchNo)

local archiveBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
archiveBtn:SetSize(100, 30)
archiveBtn:SetPoint("LEFT", canvasDropdown, "RIGHT", 15, 0)
archiveBtn:SetText("Archive")
archiveBtn:SetScript("OnClick", function()
    local active = SlerneNotesViewer.GetActiveCanvas()
    if not active then return end
    if SlerneNotesViewer.IsCanvasArchived(active) then
        SlerneNotesViewer.SetCanvasArchived(active, false)
        SlerneNotesViewer.UpdateHeader()
    else
        confirmArchTitle:SetText("Archive \"" .. active .. "\"?")
        confirmArch:Show()
    end
end)
SlerneNotesViewer.Skin.Button(archiveBtn)

function SlerneNotesViewer.RefreshArchiveButton()
    local active = SlerneNotesViewer.GetActiveCanvas()
    archiveBtn:SetText((active and SlerneNotesViewer.IsCanvasArchived(active)) and "Unarchive" or "Archive")
end
SlerneNotesViewer.RefreshArchiveButton()

local delBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
delBtn:SetSize(120, 30)
delBtn:SetPoint("LEFT", archiveBtn, "RIGHT", 12, 0)
delBtn:SetText("Delete Canvas")
delBtn:SetScript("OnClick", function()
    local active = SlerneNotesViewer.GetActiveCanvas()
    if not active then return end
    confirmDelTitle:SetText("Delete \"" .. active .. "\"?")
    confirmDel:Show()
end)
SlerneNotesViewer.Skin.Button(delBtn)

SlerneNotesViewer.header = header
SlerneNotesViewer.headerDeleteBtn = delBtn

SlerneNotesViewer.canvasPanel = CreateFrame("Frame", nil, notesTab)
SlerneNotesViewer.canvasPanel:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -10)
SlerneNotesViewer.canvasPanel:SetPoint("BOTTOMRIGHT", notesTab, "BOTTOMRIGHT", 0, 0)

local function GetVTheme()
    SlerneNotesViewerDB.theme = SlerneNotesViewerDB.theme or { font = "Default", button = "Default" }
    return SlerneNotesViewerDB.theme
end
local function MakeThemeDropdown(parent, getKey, setKey)
    local dd = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    dd:SetWidth(160)
    SlerneNotesViewer.Skin.Dropdown(dd)
    dd:SetupMenu(function(dropdown, root)
        for _, c in ipairs(SlerneNotesViewer.ThemeColorChoices) do
            root:CreateRadio(c.label,
                function() return getKey() == c.key end,
                function()
                    setKey(c.key)
                    SlerneNotesViewer.Skin.RefreshTheme()
                    if dropdown.GenerateMenu then dropdown:GenerateMenu() end
                end)
        end
    end)
    return dd
end

local themePanel = CreateFrame("Frame", nil, settingsTab, "BackdropTemplate")
themePanel:SetSize(440, 220)
themePanel:SetPoint("TOPLEFT", 20, -20)
SlerneNotesViewer.Skin.Panel(themePanel)

local themeTitle = themePanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
themeTitle:SetPoint("TOP", 0, -14); themeTitle:SetText("Theme")
SlerneNotesViewer.Skin.Title(themeTitle)

local fontLbl = themePanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
fontLbl:SetPoint("TOPLEFT", 24, -56); fontLbl:SetText("Font color")
SlerneNotesViewer.Skin.Title(fontLbl)
local fontColorDD = MakeThemeDropdown(themePanel, function() return GetVTheme().font end, function(k) GetVTheme().font = k end)
fontColorDD:SetPoint("TOPLEFT", 22, -76)

local btnLbl = themePanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
btnLbl:SetPoint("TOPLEFT", 24, -122); btnLbl:SetText("Button background color")
SlerneNotesViewer.Skin.Title(btnLbl)
local btnColorDD = MakeThemeDropdown(themePanel, function() return GetVTheme().button end, function(k) GetVTheme().button = k end)
btnColorDD:SetPoint("TOPLEFT", 22, -142)

local previewLbl = themePanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
previewLbl:SetPoint("TOPLEFT", 252, -56); previewLbl:SetText("Preview")
SlerneNotesViewer.Skin.Title(previewLbl)

local sampleBtn = CreateFrame("Button", nil, themePanel, "UIPanelButtonTemplate")
sampleBtn:SetSize(170, 30); sampleBtn:SetPoint("TOPLEFT", 250, -80); sampleBtn:SetText("Sample Button")
SlerneNotesViewer.Skin.Button(sampleBtn)

local sampleTitle = themePanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
sampleTitle:SetPoint("TOP", sampleBtn, "BOTTOM", 0, -14); sampleTitle:SetText("Sample Title")
SlerneNotesViewer.Skin.Title(sampleTitle)

local mmPanel = CreateFrame("Frame", nil, settingsTab, "BackdropTemplate")
mmPanel:SetSize(300, 220)
mmPanel:SetPoint("TOPLEFT", themePanel, "TOPRIGHT", 20, 0)
SlerneNotesViewer.Skin.Panel(mmPanel)

local mmTitle = mmPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
mmTitle:SetPoint("TOP", 0, -14); mmTitle:SetText("Minimap")
SlerneNotesViewer.Skin.Title(mmTitle)

local mmCheck = CreateFrame("CheckButton", nil, mmPanel, "UICheckButtonTemplate")
mmCheck:SetSize(24, 24)
mmCheck:SetPoint("TOPLEFT", 24, -56)
if mmCheck.GetCheckedTexture then SlerneNotesViewer.Skin.TintTexture(mmCheck:GetCheckedTexture()) end
local mmCheckLbl = mmCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
mmCheckLbl:SetPoint("LEFT", mmCheck, "RIGHT", 4, 0); mmCheckLbl:SetText("Hidden")
mmCheckLbl:SetTextColor(1, 1, 1)
mmCheck:SetScript("OnClick", function(self)
    if SlerneNotesViewer.SetMinimapHidden then SlerneNotesViewer.SetMinimapHidden(self:GetChecked()) end
end)

local trPanel = CreateFrame("Frame", nil, settingsTab, "BackdropTemplate")
trPanel:SetSize(300, 220)
trPanel:SetPoint("TOPLEFT", mmPanel, "TOPRIGHT", 20, 0)
SlerneNotesViewer.Skin.Panel(trPanel)

local trTitle = trPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
trTitle:SetPoint("TOP", 0, -14); trTitle:SetText("Timeline Reminders")
SlerneNotesViewer.Skin.Title(trTitle)

local trCheck = CreateFrame("CheckButton", nil, trPanel, "UICheckButtonTemplate")
trCheck:SetSize(24, 24)
trCheck:SetPoint("TOPLEFT", 24, -56)
if trCheck.GetCheckedTexture then SlerneNotesViewer.Skin.TintTexture(trCheck:GetCheckedTexture()) end
local trCheckLbl = trCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
trCheckLbl:SetPoint("TOPLEFT", trCheck, "TOPRIGHT", 4, -4)
trCheckLbl:SetWidth(230); trCheckLbl:SetJustifyH("LEFT")
trCheckLbl:SetText("Always accept from my raid leader and assistants")
trCheckLbl:SetTextColor(1, 1, 1)
trCheck:SetScript("OnClick", function(self)
    if SlerneNotesViewer.SetTRAutoAccept then SlerneNotesViewer.SetTRAutoAccept(self:GetChecked()) end
end)

local trNote = trPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
trNote:SetPoint("TOPLEFT", 28, -104)
trNote:SetWidth(250); trNote:SetJustifyH("LEFT")
trNote:SetText("When this is off, you're asked before reminders sent from Slerne Notes go into your TimelineReminders.")
trNote:SetTextColor(0.8, 0.8, 0.8)

local function RefreshSettingsControls()
    if SlerneNotesViewer.IsMinimapHidden then mmCheck:SetChecked(SlerneNotesViewer.IsMinimapHidden()) end
    if SlerneNotesViewer.GetTRAutoAccept then trCheck:SetChecked(SlerneNotesViewer.GetTRAutoAccept()) end
end

SlerneNotesViewer.tabs = { btnNotes, btnSettings }
local function SetActiveTab(active)
    for _, t in ipairs(SlerneNotesViewer.tabs) do
        SlerneNotesViewer.Skin.SetFolderTabActive(t, t == active)
    end
end
local function ShowOnly(which)
    notesTab:SetShown(which == "notes")
    settingsTab:SetShown(which == "settings")
    SlerneNotesViewer.activeViewTab = which
    if SlerneNotesViewer.RefreshPageTabs then SlerneNotesViewer.RefreshPageTabs() end
end
btnNotes:SetScript("OnClick", function() ShowOnly("notes"); SetActiveTab(btnNotes) end)
btnSettings:SetScript("OnClick", function() ShowOnly("settings"); SetActiveTab(btnSettings); RefreshSettingsControls() end)

local pageTabPool = {}
local PAGE_TAB_W, PAGE_TAB_H, PAGE_TAB_STEP = 30, 37, 34
local function getViewerPageTab(idx)
    local t = pageTabPool[idx]
    if not t then
        t = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        t:SetSize(PAGE_TAB_W, PAGE_TAB_H)
        SlerneNotesViewer.Skin.PageTab(t)
        t._snBaseLevel = math.max(1, bg:GetFrameLevel() - 1)
        pageTabPool[idx] = t
    end
    return t
end

function SlerneNotesViewer.RefreshPageTabs()
    for _, t in ipairs(pageTabPool) do t:Hide() end
    if SlerneNotesViewer.activeViewTab == "settings" then return end
    local count = SlerneNotesViewer.GetPageCount()
    local active = SlerneNotesViewer.GetActivePage()
    for p = 1, count do
        local t = getViewerPageTab(p)
        t:SetText(tostring(p))
        local fs = t:GetFontString()
        if fs then fs:SetPoint("CENTER", t, "CENTER", p == 1 and -1 or 0, 4) end
        t:SetScript("OnClick", function() SlerneNotesViewer.SetActivePage(p) end)
        t:ClearAllPoints()
        t:SetPoint("BOTTOMLEFT", bg, "TOPLEFT", 16 + (p - 1) * PAGE_TAB_STEP, -13)
        SlerneNotesViewer.Skin.SetPageTabActive(t, p == active)
        t:Show()
    end
end

ShowOnly("notes")
SetActiveTab(btnNotes)
