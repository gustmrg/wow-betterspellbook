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

local Status = ActionButtonUtil.ActionBarActionStatus
local STATUS_TOOLTIPS = {
    [Status.MissingFromAllBars] = TALENT_BUTTON_TOOLTIP_NOT_ON_ACTION_BAR,
    [Status.OnInactiveBonusBar] = TALENT_BUTTON_TOOLTIP_ON_INACTIVE_BONUSBAR,
    [Status.OnDisabledActionBar] = TALENT_BUTTON_TOOLTIP_ON_DISABLED_ACTIONBAR,
}

-- Same rules as SpellSearchUtil.GetActionbarStatusForSpellBookItemInfo. Forever's ActionButtonUtil
-- only flags the highest rank of a spell as missing.
local function GetActionBarStatus(item)
    if not ns.db.highlightUnbound or item.isPassive or item.isUnlearned then
        return Status.NotMissing
    end
    if item.itemType == ItemType.Spell then
        if C_Spell.IsAutoAttackSpell(item.spellID) or C_Spell.IsRangedAutoAttackSpell(item.spellID) then
            return Status.NotMissing
        end
        return ActionButtonUtil.GetActionBarStatusForSpell(item.actionID, true, false)
    elseif item.itemType == ItemType.PetAction then
        return ActionButtonUtil.GetActionBarStatusForPetAction(item.actionID)
    elseif item.itemType == ItemType.Flyout then
        return ActionButtonUtil.GetActionBarStatusForFlyout(item.actionID)
    end
    return Status.NotMissing
end

local function OnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetSpellBookItem(self.item.slot, self.item.bank)
    local statusText = STATUS_TOOLTIPS[self.actionBarStatus]
    if statusText then
        GameTooltip_AddColoredLine(GameTooltip, statusText, LIGHTBLUE_FONT_COLOR)
    end
    GameTooltip:Show()
    SpellItem.SetHovered(self, true)
end

local function OnLeave(self)
    GameTooltip:Hide()
    SpellItem.SetHovered(self, false)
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

function SpellItem.ApplyArt(button, item)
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

-- Art, icon and text for an item ({ name, subName, icon, isPassive, isUnlearned }).
function SpellItem.ApplyContent(button, item)
    SpellItem.ApplyArt(button, item)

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
end

-- Hover look shared with TrainerItem.
function SpellItem.SetHovered(button, hovered)
    button.IconHighlight:SetShown(hovered)
    button.Backplate:SetAlpha(hovered and BACKPLATE_HOVER_ALPHA or BACKPLATE_ALPHA)
end

-- Builds the art shared with TrainerItem: backplate, icon, border, hover highlight, name, subtext.
function SpellItem.CreateArt(button, width)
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
    SpellItem.CreateArt(button, width)
    local iconArea, icon = button.IconArea, button.Icon

    local glow = button:CreateTexture(nil, "OVERLAY", nil, 4)
    glow:SetAtlas("spellbook-item-unassigned-glow")
    glow:SetBlendMode("ADD")
    glow:SetPoint("TOPLEFT", iconArea, "TOPLEFT", -4, 3)
    glow:SetPoint("BOTTOMRIGHT", iconArea, "BOTTOMRIGHT", 3, -3)
    glow:Hide()
    local pulse = glow:CreateAnimationGroup()
    pulse:SetLooping("REPEAT")
    local fadeIn = pulse:CreateAnimation("Alpha")
    fadeIn:SetFromAlpha(0.5)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(0.5)
    fadeIn:SetSmoothing("OUT")
    fadeIn:SetOrder(1)
    local fadeOut = pulse:CreateAnimation("Alpha")
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0.5)
    fadeOut:SetDuration(0.5)
    fadeOut:SetSmoothing("IN")
    fadeOut:SetOrder(2)
    glow.Pulse = pulse
    button.ActionBarGlow = glow

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    button.Cooldown = cooldown

    -- Shown only for pet spells that allow autocast; set up out of combat in SetItem.
    local autoCast = CreateFrame("Frame", nil, button, "AutoCastOverlayTemplate")
    autoCast:SetAllPoints(icon)
    autoCast:Hide()
    button.AutoCast = autoCast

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
    SpellItem.ApplyContent(button, item)

    local autoCastAllowed = item.bank == Enum.SpellBookSpellBank.Pet and not item.isUnlearned
        and C_SpellBook.GetSpellBookItemAutoCast(item.slot, item.bank)
    button.AutoCast:SetShown(autoCastAllowed or false)

    SpellItem.UpdateCooldown(button)
    SpellItem.UpdateAutoCast(button)
    SpellItem.UpdateActionBarStatus(button)
    button:Show()
end

-- Out of combat only.
function SpellItem.Clear(button)
    button.item = nil
    SetActions(button, nil)
    button.Cooldown:Clear()
    button.ActionBarGlow.Pulse:Stop()
    button.ActionBarGlow:Hide()
    button:Hide()
end

-- The updates below only touch textures and child frames that aren't secure, so they also run in
-- combat. The duration object API is used because cooldown values can be secret for addon code.
function SpellItem.UpdateCooldown(button)
    local item = button.item
    local duration = item.spellID and not item.isPassive and C_Spell.GetSpellCooldownDuration
        and C_Spell.GetSpellCooldownDuration(item.spellID)
    if duration then
        button.Cooldown:SetCooldownFromDurationObject(duration, true)
    else
        button.Cooldown:Clear()
    end
end

function SpellItem.UpdateAutoCast(button)
    if button.AutoCast:IsShown() then
        local _, enabled = C_SpellBook.GetSpellBookItemAutoCast(button.item.slot, button.item.bank)
        button.AutoCast:ShowAutoCastEnabled(enabled)
    end
end

-- Shows the glow but doesn't start it: Book restarts all glows together so they pulse in sync.
function SpellItem.UpdateActionBarStatus(button)
    button.actionBarStatus = GetActionBarStatus(button.item)
    local missing = button.actionBarStatus == Status.MissingFromAllBars
    button.ActionBarGlow:SetShown(missing)
    if not missing then
        button.ActionBarGlow.Pulse:Stop()
    end
end

function SpellItem.RestartGlow(button)
    if button.ActionBarGlow:IsShown() then
        button.ActionBarGlow.Pulse:Restart()
    end
end
