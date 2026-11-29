local _, ns = ...

-- One spell entry in the book: icon, name and subtext. Plain (non-secure) button: it never casts,
-- it only shows the tooltip, links to chat and can be dragged to an action bar.
local SpellItem = {}
ns.SpellItem = SpellItem

local ICON_SIZE = 40
local UNLEARNED_ALPHA = 0.6

local function OnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetSpellBookItem(self.item.slot, self.item.bank)
    GameTooltip:Show()
    self.Highlight:Show()
end

local function OnLeave(self)
    GameTooltip:Hide()
    self.Highlight:Hide()
end

-- Action bars reject drops in combat, so don't put a spell on the cursor that can't be placed.
local function OnDragStart(self)
    if not InCombatLockdown() then
        C_SpellBook.PickupSpellBookItem(self.item.slot, self.item.bank)
    end
end

local function OnClick(self)
    if IsModifiedClick("CHATLINK") and self.item.spellID then
        local link = C_Spell.GetSpellLink(self.item.spellID)
        if link then
            ChatFrameUtil.InsertLink(link)
        end
    end
end

function SpellItem.Create(parent, width, height)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    button:RegisterForDrag("LeftButton")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", 4, 0)
    button.Icon = icon

    local highlight = button:CreateTexture(nil, "OVERLAY")
    highlight:SetAllPoints(icon)
    highlight:SetColorTexture(1, 1, 1, 0.25)
    highlight:Hide()
    button.Highlight = highlight

    local name = button:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -2)
    name:SetPoint("RIGHT", button, "RIGHT", -4, 0)
    name:SetJustifyH("LEFT")
    name:SetMaxLines(2)
    name:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    name:SetShadowOffset(0, 0)
    button.Name = name

    local subName = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    subName:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
    subName:SetPoint("RIGHT", button, "RIGHT", -4, 0)
    subName:SetJustifyH("LEFT")
    subName:SetTextColor(SPELLBOOK_FONT_COLOR:GetRGB())
    subName:SetShadowOffset(0, 0)
    button.SubName = subName

    button:SetScript("OnEnter", OnEnter)
    button:SetScript("OnLeave", OnLeave)
    button:SetScript("OnDragStart", OnDragStart)
    button:SetScript("OnClick", OnClick)
    button:Hide()
    return button
end

function SpellItem.SetItem(button, item)
    button.item = item
    button.Icon:SetTexture(item.icon)
    button.Icon:SetDesaturated(item.isUnlearned)
    button.Icon:SetAlpha(item.isUnlearned and UNLEARNED_ALPHA or 1)
    button.Name:SetText(item.name)
    button.Name:SetAlpha(item.isUnlearned and UNLEARNED_ALPHA or 1)
    button.SubName:SetText(item.subName)
    button.SubName:SetAlpha(item.isUnlearned and UNLEARNED_ALPHA or 1)
    button:Show()
end
