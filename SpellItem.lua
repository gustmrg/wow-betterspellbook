local _, ns = ...

-- One spell entry in the book. It is a SecureActionButton so clicking it casts the spell; its
-- attributes can only be changed out of combat, so Book never redraws while in combat.
-- Art mirrors Blizzard's SpellBookItemTemplate and uses the same atlases, so each client
-- (retail or Forever) draws its own version of the frame.
local SpellItem = {}
ns.SpellItem = SpellItem

local ItemType = Enum.SpellBookItemType

local UNLEARNED_ALPHA = 0.6
local BACKPLATE_ALPHA, BACKPLATE_HOVER_ALPHA = 0.25, 1
local TEXT_LEFT = 50

-- Same atlases and anchors as SpellBookItemMixin.ArtSet (relative to the 40x40 icon area).
local ART = {
    Square = {
        iconMask = "spellbook-item-spellicon-mask",
        iconHighlight = "spellbook-item-iconframe-hover",
        activeBorder = "spellbook-item-iconframe",
        activeBorderOffsets = { -11, 1, 1, -7 },
        inactiveBorder = "spellbook-item-iconframe-inactive",
        inactiveBorderOffsets = { -10, 1, 2, -5 },
    },
    -- Passives keep the round border but, unlike Blizzard's book, not the square shadow behind it.
    Circle = {
        iconMask = "talents-node-circle-mask",
        iconHighlight = "spellbook-item-iconframe-passive-hover",
        activeBorder = "talents-node-circle-gray",
        activeBorderOffsets = { 0, 0, 0, 0 },
        inactiveBorder = "spellbook-item-iconframe-passive-inactive",
        inactiveBorderOffsets = { 0, 0, 0, 0 },
    },
}

local ACTION_ATTRIBUTES = { "type", "spell", "flyoutDirection", "type2", "macrotext2", "shift-type1" }

local function OnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetSpellBookItem(self.item.slot, self.item.bank)
    GameTooltip:Show()
    self.IconHighlight:Show()
    self.Backplate:SetAlpha(BACKPLATE_HOVER_ALPHA)
end

local function OnLeave(self)
    GameTooltip:Hide()
    self.IconHighlight:Hide()
    self.Backplate:SetAlpha(BACKPLATE_ALPHA)
end

-- Action bars reject drops in combat, so don't put a spell on the cursor that can't be placed.
local function OnDragStart(self)
    if not InCombatLockdown() then
        C_SpellBook.PickupSpellBookItem(self.item.slot, self.item.bank)
    end
end

-- Shift+click is mapped to "none" in the secure attributes, so it links instead of casting.
local function PostClick(self, mouseButton)
    if mouseButton == "LeftButton" and IsModifiedClick("CHATLINK") and self.item.spellID then
        local link = C_Spell.GetSpellLink(self.item.spellID)
        if link then
            ChatFrameUtil.InsertLink(link)
        end
    end
end

local function SetActions(button, item)
    for _, key in ipairs(ACTION_ATTRIBUTES) do
        button:SetAttribute(key, nil)
    end
    if not item or item.isPassive or item.isUnlearned then
        return
    end
    if item.itemType == ItemType.Spell and item.spellID then
        button:SetAttribute("type", "spell")
        button:SetAttribute("spell", item.spellID)
    elseif item.itemType == ItemType.PetAction and item.spellID then
        button:SetAttribute("type", "spell")
        button:SetAttribute("spell", item.spellID)
        -- Right click toggles autocast, as in Blizzard's spellbook.
        if C_SpellBook.GetSpellBookItemAutoCast(item.slot, item.bank) then
            button:SetAttribute("type2", "macro")
            button:SetAttribute("macrotext2", "/petautocasttoggle " .. item.name)
        end
    elseif item.itemType == ItemType.Flyout then
        button:SetAttribute("type", "flyout")
        button:SetAttribute("spell", item.actionID)
        button:SetAttribute("flyoutDirection", "RIGHT")
    end
    button:SetAttribute("shift-type1", "none")
end

local function ApplyArt(button, item)
    local art = item.isPassive and ART.Circle or ART.Square
    button.IconMask:SetAtlas(art.iconMask, TextureKitConstants.IgnoreAtlasSize)
    button.IconHighlight:SetAtlas(art.iconHighlight, TextureKitConstants.IgnoreAtlasSize)

    button.Shadow:SetShown(not item.isPassive)
    local border = item.isUnlearned and art.inactiveBorder or art.activeBorder
    local offsets = item.isUnlearned and art.inactiveBorderOffsets or art.activeBorderOffsets
    button.Border:SetAtlas(border, TextureKitConstants.IgnoreAtlasSize)
    button.Border:ClearAllPoints()
    button.Border:SetPoint("TOPLEFT", button.IconArea, "TOPLEFT", offsets[1], offsets[2])
    button.Border:SetPoint("BOTTOMRIGHT", button.IconArea, "BOTTOMRIGHT", offsets[3], offsets[4])
end

function SpellItem.Create(parent, width, height)
    local button = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    button:SetSize(width, height)
    -- Addon buttons follow the ActionButtonUseKeyDown CVar (on by default) unless told otherwise,
    -- and would then ignore the mouse-up click. Cast on release, like Blizzard's book: a press
    -- that turns into a drag must not cast.
    button:SetAttribute("useOnKeyDown", false)
    button:RegisterForClicks("AnyUp")
    button:RegisterForDrag("LeftButton")

    local backplate = button:CreateTexture(nil, "BACKGROUND")
    backplate:SetAtlas("spellbook-item-backplate", TextureKitConstants.UseAtlasSize)
    backplate:SetPoint("CENTER", 5, -5)
    backplate:SetAlpha(BACKPLATE_ALPHA)
    button.Backplate = backplate

    -- 40x40 area the icon art is laid out in (Blizzard's item.Button).
    local iconArea = CreateFrame("Frame", nil, button)
    iconArea:SetSize(40, 40)
    iconArea:SetPoint("LEFT")
    button.IconArea = iconArea

    local shadow = button:CreateTexture(nil, "ARTWORK", nil, 1)
    shadow:SetAtlas("spellbook-item-iconframe-shadow")
    shadow:SetPoint("TOPLEFT", iconArea, "TOPLEFT", -12, 3)
    shadow:SetPoint("BOTTOMRIGHT", iconArea, "BOTTOMRIGHT", 2, -8)
    button.Shadow = shadow

    local icon = button:CreateTexture(nil, "ARTWORK", nil, -1)
    icon:SetSize(36, 36)
    icon:SetPoint("CENTER", iconArea)
    button.Icon = icon

    local mask = button:CreateMaskTexture()
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
    button.IconMask = mask

    local border = button:CreateTexture(nil, "OVERLAY", nil, 1)
    button.Border = border

    local highlight = button:CreateTexture(nil, "OVERLAY", nil, 2)
    highlight:SetAllPoints(iconArea)
    highlight:SetBlendMode("ADD")
    highlight:SetAlpha(0.25)
    highlight:Hide()
    button.IconHighlight = highlight

    -- Explicit text widths: on the first draw after a reload the button's size isn't resolved yet,
    -- and text wrapped against an unknown width loses every line after the first.
    local textWidth = width - TEXT_LEFT
    local text = CreateFrame("Frame", nil, button)
    text:SetPoint("LEFT", TEXT_LEFT, -1)
    text:SetWidth(textWidth)
    button.TextContainer = text

    local name = text:CreateFontString(nil, "ARTWORK", "SystemFont_Large")
    name:SetPoint("TOPLEFT")
    name:SetWidth(textWidth)
    name:SetJustifyH("LEFT")
    name:SetMaxLines(3)
    name:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    button.Name = name

    local subName = text:CreateFontString(nil, "ARTWORK", "SystemFont_Med1")
    subName:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
    subName:SetWidth(textWidth)
    subName:SetJustifyH("LEFT")
    subName:SetMaxLines(2)
    subName:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    button.SubName = subName

    button:SetScript("OnEnter", OnEnter)
    button:SetScript("OnLeave", OnLeave)
    button:SetScript("OnDragStart", OnDragStart)
    button:SetScript("PostClick", PostClick)
    button:Hide()
    return button
end

-- Out of combat only (secure attributes).
function SpellItem.SetItem(button, item)
    button.item = item
    SetActions(button, item)
    ApplyArt(button, item)

    local alpha = item.isUnlearned and UNLEARNED_ALPHA or 1
    button.Icon:SetTexture(item.icon)
    button.Icon:SetDesaturated(item.isUnlearned)
    button.Icon:SetAlpha(alpha)
    button.Name:SetText(item.name)
    button.Name:SetAlpha(alpha)
    button.SubName:SetText(item.subName)
    button.SubName:SetAlpha(alpha)

    -- Center the name/subtext block vertically next to the icon.
    local height = button.Name:GetStringHeight()
    if item.subName ~= "" then
        height = height + 2 + button.SubName:GetStringHeight()
    end
    button.TextContainer:SetHeight(math.max(1, height))
    button:Show()
end

-- Out of combat only.
function SpellItem.Clear(button)
    button.item = nil
    SetActions(button, nil)
    button:Hide()
end
