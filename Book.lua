local _, ns = ...
local Data, SpellItem = ns.Data, ns.SpellItem

-- The spellbook window. Built only from plain frames (nothing secure), so it opens, pages and
-- searches freely in combat and cannot spread taint to Blizzard's UI.
local Book = {}
ns.Book = Book

-- Measurements from Blizzard's retail spellbook (Blizzard_PlayerSpells, Mainline).
local FRAME_WIDTH, FRAME_HEIGHT = 1618, 883
local CONTENT_WIDTH, CONTENT_HEIGHT = 1612, 856
local PAGE_WIDTH = 680
local PAGE_TOP = -115
local PAGE_LEFT_X, PAGE_RIGHT_X = 85, -50
local COLUMN_GAP = 15
local LAYOUT = { pageHeight = 650, headerHeight = 51, rowHeight = 70, groupSpacing = 20, columns = 3 }
local COLUMN_STEP = (PAGE_WIDTH + COLUMN_GAP) / LAYOUT.columns
local ITEM_WIDTH, ITEM_HEIGHT = COLUMN_STEP - COLUMN_GAP, 60

local frame, content
local pages = {} -- [1] left, [2] right: { frame, items = {}, headers = {} }
local state = { tab = "class", spread = 1, query = "", categories = {}, pages = {} }

local function NumSpreads()
    return math.max(1, math.ceil(#state.pages / 2))
end

local function CreateHeader(parent)
    local header = CreateFrame("Frame", nil, parent)
    header:SetSize(PAGE_WIDTH, LAYOUT.headerHeight)
    local text = header:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    text:SetPoint("LEFT", 0, 4)
    text:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    text:SetShadowOffset(0, 0)
    header.Text = text
    local divider = header:CreateTexture(nil, "ARTWORK")
    divider:SetAtlas("spellbook-divider")
    divider:SetPoint("BOTTOMLEFT", -10, 0)
    divider:SetSize(PAGE_WIDTH - 20, 11)
    return header
end

local function DrawPage(side, entries)
    local page = pages[side]
    local itemCount, headerCount = 0, 0
    for _, entry in ipairs(entries or {}) do
        if entry.kind == "header" then
            headerCount = headerCount + 1
            page.headers[headerCount] = page.headers[headerCount] or CreateHeader(page.frame)
            local header = page.headers[headerCount]
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", 0, -entry.y)
            header.Text:SetText(entry.text)
            header:Show()
        else
            itemCount = itemCount + 1
            page.items[itemCount] = page.items[itemCount] or SpellItem.Create(page.frame, ITEM_WIDTH, ITEM_HEIGHT)
            local button = page.items[itemCount]
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", entry.col * COLUMN_STEP, -entry.y)
            SpellItem.SetItem(button, entry.item)
        end
    end
    for i = itemCount + 1, #page.items do
        page.items[i]:Hide()
    end
    for i = headerCount + 1, #page.headers do
        page.headers[i]:Hide()
    end
end

local function UpdateControls()
    local spreads = NumSpreads()
    frame.PageText:SetFormattedText("Page %d/%d", state.spread, spreads)
    frame.PrevPage:SetEnabled(state.spread > 1)
    frame.NextPage:SetEnabled(state.spread < spreads)
    frame.EmptyText:SetShown(#state.pages == 0)

    local selectedIndex = 0
    for index, tab in ipairs(frame.Tabs) do
        local category = state.categories[index]
        tab:SetShown(category ~= nil)
        if category then
            tab:SetText(category.name)
            PanelTemplates_TabResize(tab, 15)
            if state.query == "" and category.key == state.tab then
                selectedIndex = index
            end
        end
    end
    PanelTemplates_SetTab(frame, selectedIndex)
end

function Book:Refresh(keepSpread)
    if not frame then
        return
    end
    state.categories = Data.GetCategories()
    local tabExists = false
    for _, category in ipairs(state.categories) do
        tabExists = tabExists or category.key == state.tab
    end
    if not tabExists then
        state.tab = "class"
    end

    local groups = Data.GetVisibleGroups(state.categories, state.tab, state.query)
    state.pages = Data.Paginate(groups, LAYOUT)
    if not keepSpread then
        state.spread = 1
    end
    state.spread = math.min(state.spread, NumSpreads())
    DrawPage(1, state.pages[state.spread * 2 - 1])
    DrawPage(2, state.pages[state.spread * 2])
    UpdateControls()
end

local function ChangeSpread(delta)
    local spread = math.max(1, math.min(NumSpreads(), state.spread + delta))
    if spread ~= state.spread then
        state.spread = spread
        PlaySound(SOUNDKIT.IG_ABILITY_PAGE_TURN)
        Book:Refresh(true)
    end
end

local function SelectTab(index)
    local category = state.categories[index]
    if not category then
        return
    end
    state.tab = category.key
    state.query = ""
    frame.SearchBox:SetText("")
    PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
    Book:Refresh(false)
end

local function CreateBackground()
    local topBar = content:CreateTexture(nil, "BACKGROUND", nil, 1)
    topBar:SetAtlas("spellbook-background-evergreen-header")
    topBar:SetSize(CONTENT_WIDTH, 54)
    topBar:SetPoint("TOPLEFT")

    local left = content:CreateTexture(nil, "BACKGROUND", nil, 1)
    left:SetAtlas("spellbook-background-evergreen-left")
    left:SetPoint("TOPLEFT", 0, -51)
    left:SetPoint("BOTTOMRIGHT", content, "BOTTOM")

    local right = content:CreateTexture(nil, "BACKGROUND", nil, 1)
    right:SetAtlas("spellbook-background-evergreen-right")
    right:SetPoint("TOPLEFT", content, "TOP", 0, -51)
    right:SetPoint("BOTTOMRIGHT")
end

local function CreateTabs()
    frame.Tabs = {}
    for index = 1, 3 do
        local tab = CreateFrame("Button", nil, content, "PanelTopTabButtonTemplate")
        tab:SetID(index)
        if index == 1 then
            tab:SetPoint("TOPLEFT", 70, -19)
        else
            tab:SetPoint("LEFT", frame.Tabs[index - 1], "RIGHT", 4, 0)
        end
        tab:SetScript("OnClick", function(self)
            SelectTab(self:GetID())
        end)
        frame.Tabs[index] = tab
    end
    PanelTemplates_SetNumTabs(frame, #frame.Tabs)
end

-- Hide Passives and Show All Spell Ranks write the same CVars as Blizzard's spellbook menu.
local function AddCVarCheckbox(root, text, cvar)
    local function IsSelected()
        return GetCVarBool(cvar)
    end
    local function Toggle()
        SetCVar(cvar, not GetCVarBool(cvar))
        Book:Refresh(true)
    end
    root:CreateCheckbox(text, IsSelected, Toggle)
end

local function CreateSettingsDropdown()
    local dropdown = CreateFrame("DropdownButton", nil, content, "UIPanelIconDropdownButtonTemplate")
    dropdown:SetPoint("TOPRIGHT", -30, -17)
    dropdown:SetupMenu(function(_, root)
        AddCVarCheckbox(root, SPELLBOOK_FILTER_PASSIVES, "spellBookHidePassives")
        -- Forever hides this option for classes without ranked spells.
        local _, classFile = UnitClass("player")
        if classFile ~= "ROGUE" and classFile ~= "WARRIOR" then
            AddCVarCheckbox(root, SHOW_ALL_SPELL_RANKS, "ShowAllSpellRanks")
        end
    end)
    return dropdown
end

local function CreateSearchBox(anchor)
    local search = CreateFrame("EditBox", nil, content, "SearchBoxTemplate")
    search:SetSize(260, 20)
    search:SetPoint("RIGHT", anchor, "LEFT", -12, 0)
    search:SetAutoFocus(false)
    -- No userInput check: the clear button empties the box from code and must drop the filter too.
    search:HookScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        if text == state.query then
            return
        end
        state.query = text
        Book:Refresh(false)
    end)
    frame.SearchBox = search
end

local function CreateNavButton(direction)
    local button = CreateFrame("Button", nil, content)
    button:SetSize(32, 32)
    local base = "Interface\\Buttons\\UI-SpellbookIcon-" .. direction .. "Page-"
    button:SetNormalTexture(base .. "Up")
    button:SetPushedTexture(base .. "Down")
    button:SetDisabledTexture(base .. "Disabled")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    return button
end

local function CreatePaging()
    local nextPage = CreateNavButton("Next")
    nextPage:SetPoint("BOTTOMRIGHT", -75, 40)
    nextPage:SetScript("OnClick", function()
        ChangeSpread(1)
    end)
    local prevPage = CreateNavButton("Prev")
    prevPage:SetPoint("RIGHT", nextPage, "LEFT", -8, 0)
    prevPage:SetScript("OnClick", function()
        ChangeSpread(-1)
    end)
    local pageText = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    pageText:SetPoint("RIGHT", prevPage, "LEFT", -8, 0)
    pageText:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    pageText:SetShadowOffset(0, 0)
    frame.PrevPage, frame.NextPage, frame.PageText = prevPage, nextPage, pageText

    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta)
        ChangeSpread(delta > 0 and -1 or 1)
    end)
end

local function CreatePages()
    for side = 1, 2 do
        local pageFrame = CreateFrame("Frame", nil, content)
        pageFrame:SetSize(PAGE_WIDTH, LAYOUT.pageHeight)
        if side == 1 then
            pageFrame:SetPoint("TOPLEFT", PAGE_LEFT_X, PAGE_TOP)
        else
            pageFrame:SetPoint("TOPRIGHT", PAGE_RIGHT_X, PAGE_TOP)
        end
        pages[side] = { frame = pageFrame, items = {}, headers = {} }
    end

    local empty = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    empty:SetPoint("CENTER", pages[1].frame, "CENTER")
    empty:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    empty:SetShadowOffset(0, 0)
    empty:SetText("No spells found.")
    frame.EmptyText = empty
end

local function SavePosition()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    ns.db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
end

function Book:ApplySettings()
    if not frame then
        return
    end
    local position = ns.db.position
    frame:ClearAllPoints()
    if position then
        frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    else
        frame:SetPoint("TOP", 0, -41)
    end
    frame:SetScale(ns.db.scale)
end

function Book:Create()
    frame = CreateFrame("Frame", "BetterSpellbookFrame", UIParent, "PortraitFrameTemplate")
    frame:SetSize(FRAME_WIDTH, FRAME_HEIGHT)
    frame:SetToplevel(true)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    frame:SetTitle(SPELLBOOK)
    frame:SetPortraitToAsset("Interface\\Icons\\INV_Misc_Book_09")
    frame:Hide()

    content = CreateFrame("Frame", nil, frame)
    content:SetSize(CONTENT_WIDTH, CONTENT_HEIGHT)
    content:SetPoint("BOTTOMLEFT", 0, 4)

    CreateBackground()
    CreateTabs()
    CreateSearchBox(CreateSettingsDropdown())
    CreatePages()
    CreatePaging()

    frame:HookScript("OnShow", function()
        PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
        Book:Refresh(true)
    end)
    frame:HookScript("OnHide", function()
        PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE)
    end)

    -- Esc closes it. Safe here because the frame is not protected.
    table.insert(UISpecialFrames, frame:GetName())
    self:ApplySettings()
end

function Book:Toggle()
    if frame then
        frame:SetShown(not frame:IsShown())
    end
end

local function RefreshIfShown()
    if frame and frame:IsShown() then
        Book:Refresh(true)
    end
end

ns.RegisterEvent("SPELLS_CHANGED", RefreshIfShown)
ns.RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE", RefreshIfShown)
ns.RegisterEvent("UNIT_PET", RefreshIfShown)
