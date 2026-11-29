local _, ns = ...
local Data, SpellItem, TrainerItem = ns.Data, ns.SpellItem, ns.TrainerItem

-- The spellbook window. Its spell buttons are secure (click to cast), which makes the whole
-- window protected in combat: it can only be shown/hidden through secure snippets (toggle button,
-- close button, Esc), and pages/tabs/search are frozen until combat ends.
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
local pages = {} -- [1] left, [2] right: { frame, items = {}, trainerItems = {}, headers = {} }
local state = { tab = "class", spread = 1, query = "", categories = {}, pages = {}, pending = false }

local function ShowCombatError()
    UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1)
end

local function NumSpreads()
    return math.max(1, math.ceil(#state.pages / 2))
end

-- Same layout as Blizzard's SpellBookHeaderTemplate (stretched to the page width).
local function CreateHeader(parent)
    local header = CreateFrame("Frame", nil, parent)
    header:SetSize(PAGE_WIDTH, LAYOUT.headerHeight)

    local text = header:CreateFontString(nil, "ARTWORK", "SystemFont_Huge2")
    text:SetPoint("LEFT", -8, 14)
    text:SetPoint("RIGHT", -60, 14)
    text:SetJustifyH("LEFT")
    text:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    header.Text = text

    local divider = header:CreateTexture(nil, "ARTWORK")
    divider:SetAtlas("spellbook-divider")
    divider:SetHeight(11)
    divider:SetPoint("BOTTOMLEFT", -32, 0)
    divider:SetPoint("BOTTOMRIGHT", -60, 0)

    local backplate = header:CreateTexture(nil, "BACKGROUND")
    backplate:SetAtlas("spellbook-list-backplate")
    backplate:SetAlpha(0.65)
    backplate:SetSize(416, 106)
    backplate:SetPoint("LEFT", text, "LEFT", -77, -4)
    return header
end

local function ForEachShownItem(func)
    for side = 1, 2 do
        for _, button in ipairs(pages[side].items) do
            if button.item then
                func(button)
            end
        end
    end
end

local function UpdateActionBarStatuses()
    ForEachShownItem(SpellItem.UpdateActionBarStatus)
    ForEachShownItem(SpellItem.RestartGlow)
end

local function DrawPage(side, entries)
    local page = pages[side]
    local itemCount, trainerCount, headerCount = 0, 0, 0
    for _, entry in ipairs(entries or {}) do
        if entry.kind == "header" then
            headerCount = headerCount + 1
            page.headers[headerCount] = page.headers[headerCount] or CreateHeader(page.frame)
            local header = page.headers[headerCount]
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", 0, -entry.y)
            header.Text:SetText(entry.text)
            header:Show()
        elseif entry.item.kind == "trainer" then
            trainerCount = trainerCount + 1
            page.trainerItems[trainerCount] = page.trainerItems[trainerCount]
                or TrainerItem.Create(page.frame, ITEM_WIDTH, ITEM_HEIGHT)
            local button = page.trainerItems[trainerCount]
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", entry.col * COLUMN_STEP, -entry.y)
            TrainerItem.SetItem(button, entry.item)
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
        SpellItem.Clear(page.items[i])
    end
    for i = trainerCount + 1, #page.trainerItems do
        TrainerItem.Clear(page.trainerItems[i])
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

    local emptyText = "No spells found."
    local selectedIndex = 0
    for index, tab in ipairs(frame.Tabs) do
        local category = state.categories[index]
        tab:SetShown(category ~= nil)
        if category then
            tab:SetText(category.name)
            PanelTemplates_TabResize(tab, 15)
            if state.query == "" and category.key == state.tab then
                selectedIndex = index
                emptyText = category.emptyText or emptyText
            end
        end
    end
    PanelTemplates_SetTab(frame, selectedIndex)
    frame.EmptyText:SetText(emptyText)
end

-- Redraws the book. In combat the secure buttons can't change, so it waits for combat to end.
function Book:Refresh(keepSpread)
    if not frame then
        return
    end
    if InCombatLockdown() then
        state.pending = true
        return
    end
    state.pending = false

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
    ForEachShownItem(SpellItem.RestartGlow)
    UpdateControls()
end

local function ChangeSpread(delta)
    if InCombatLockdown() then
        ShowCombatError()
        return
    end
    local spread = math.max(1, math.min(NumSpreads(), state.spread + delta))
    if spread ~= state.spread then
        state.spread = spread
        PlaySound(SOUNDKIT.IG_ABILITY_PAGE_TURN)
        Book:Refresh(true)
    end
end

local function SelectTab(index)
    if InCombatLockdown() then
        ShowCombatError()
        return
    end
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

    local ribbon = content:CreateTexture(nil, "BACKGROUND", nil, 2)
    ribbon:SetAtlas("spellbook-background-evergreen-ribbon", TextureKitConstants.UseAtlasSize)
    ribbon:SetPoint("TOPRIGHT", left, "TOPRIGHT", 62, 0)
end

local function CreateTabs()
    frame.Tabs = {}
    for index = 1, 4 do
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
-- A change made in combat is applied when combat ends (Refresh defers itself).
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
        pages[side] = { frame = pageFrame, items = {}, trainerItems = {}, headers = {} }
    end

    local empty = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    empty:SetPoint("CENTER", pages[1].frame, "CENTER")
    empty:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    empty:SetShadowOffset(0, 0)
    frame.EmptyText = empty
end

-- The template's close button hides the frame from insecure code (blocked in combat): replace it
-- with a secure one in the same spot, raised above the frame's border so it stays visible.
local function CreateCloseButton()
    local close = CreateFrame("Button", "BetterSpellbookCloseButton", frame, "UIPanelCloseButtonNoScripts, SecureHandlerClickTemplate")
    close:SetAllPoints(frame.CloseButton)
    close:SetFrameLevel(frame:GetFrameLevel() + 520)
    close:SetAttribute("_onclick", [[ self:GetParent():Hide() ]])
    frame.CloseButton:Hide()
end

-- Esc: while the book is shown, it clicks the secure close button. UISpecialFrames can't be used,
-- because it hides the frame from insecure code. Bindings set in a secure snippet work in combat.
local function CreateEscapeHandler()
    local handler = CreateFrame("Frame", nil, frame, "SecureHandlerShowHideTemplate")
    handler:SetAttribute("_onshow", [[ self:SetBindingClick(true, "ESCAPE", "BetterSpellbookCloseButton") ]])
    handler:SetAttribute("_onhide", [[ self:ClearBindings() ]])
end

-- Invisible button the keybindings click; its secure snippet can show/hide the book in combat.
local function CreateToggleButton()
    local toggle = CreateFrame("Button", "BetterSpellbookToggleButton", UIParent, "SecureHandlerClickTemplate")
    toggle:RegisterForClicks("AnyDown")
    toggle:SetFrameRef("book", frame)
    toggle:SetAttribute("_onclick", [[
        local book = self:GetFrameRef("book")
        if book:IsShown() then
            book:Hide()
        else
            book:Show()
        end
    ]])
end

local function SavePosition()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    ns.db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
end

function Book:ApplySettings()
    if not frame or InCombatLockdown() then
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
    frame:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() then
            self:StartMoving()
        end
    end)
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
    CreateCloseButton()
    CreateEscapeHandler()
    CreateToggleButton()

    frame:HookScript("OnShow", function()
        PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
        Book:Refresh(true)
    end)
    frame:HookScript("OnHide", function()
        PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE)
    end)

    self:ApplySettings()
end

-- For /bsb and the options panel. Keybindings go through the secure toggle button instead, which
-- also works in combat.
local function SetShownOutOfCombat(shown)
    if not frame then
        return
    end
    if InCombatLockdown() then
        ShowCombatError()
        return
    end
    frame:SetShown(shown)
end

function Book:Toggle()
    SetShownOutOfCombat(frame and not frame:IsShown())
end

function Book:Open()
    SetShownOutOfCombat(true)
end

local function RefreshIfShown()
    if frame and frame:IsShown() then
        Book:Refresh(true)
    end
end

ns.RegisterEvent("SPELLS_CHANGED", RefreshIfShown)
ns.RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE", RefreshIfShown)
ns.RegisterEvent("UNIT_PET", RefreshIfShown)
if WT_API then
    for _, event in ipairs({ "READY", "SPELLS_CHANGED", "LEVEL_CHANGED", "IGNORED_CHANGED" }) do
        WT_API.RegisterCallback(ns, WT_API.Event[event], RefreshIfShown)
    end
end
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if state.pending then
        RefreshIfShown()
    end
end)

ns.RegisterEvent("SPELL_UPDATE_COOLDOWN", function()
    if frame and frame:IsShown() then
        ForEachShownItem(SpellItem.UpdateCooldown)
    end
end)

-- Action bar events come in bursts (e.g. one per slot when bars change): handle them once per frame.
local actionBarUpdateQueued = false
local function QueueActionBarUpdate()
    if actionBarUpdateQueued or not (frame and frame:IsShown()) then
        return
    end
    actionBarUpdateQueued = true
    C_Timer.After(0, function()
        actionBarUpdateQueued = false
        if frame:IsShown() then
            ForEachShownItem(SpellItem.UpdateAutoCast)
            UpdateActionBarStatuses()
        end
    end)
end

ns.RegisterEvent("ACTIONBAR_SLOT_CHANGED", QueueActionBarUpdate)
ns.RegisterEvent("PET_BAR_UPDATE", QueueActionBarUpdate)
ns.RegisterEvent("UPDATE_SHAPESHIFT_FORM", QueueActionBarUpdate)
