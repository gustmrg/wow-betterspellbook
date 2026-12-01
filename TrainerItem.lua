local _, ns = ...
local SpellItem = ns.SpellItem

-- One entry in the What's Training tab. Same art as SpellItem, but a plain button: these
-- spells aren't learned yet, so there is nothing to cast.
local TrainerItem = {}
ns.TrainerItem = TrainerItem

local function Detail(item)
    local parts = {}
    if UnitLevel("player") < item.level then
        table.insert(parts, LEVEL .. " " .. item.level)
    end
    if item.quest then
        table.insert(parts, "Quest")
    elseif item.cost > 0 then
        table.insert(parts, C_CurrencyInfo.GetCoinTextureString(item.cost))
    end
    return table.concat(parts, "  ")
end

local function OnEnter(self)
    local item = self.item
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if item.itemID then
        GameTooltip:SetItemByID(item.itemID)
    elseif item.spellID then
        GameTooltip:SetSpellByID(item.spellID)
    else
        GameTooltip:SetText(item.name)
    end
    GameTooltip_AddBlankLineToTooltip(GameTooltip)

    local levelColor = UnitLevel("player") >= item.level and HIGHLIGHT_FONT_COLOR or RED_FONT_COLOR
    GameTooltip_AddColoredLine(GameTooltip, ITEM_MIN_LEVEL:format(item.level), levelColor)
    for _, requiredID in ipairs(item.requiredIds or {}) do
        local name = C_Spell.GetSpellName(requiredID)
        if name and not IsPlayerSpell(requiredID) then
            GameTooltip_AddColoredLine(GameTooltip, ITEM_REQ_SKILL:format(name), RED_FONT_COLOR)
        end
    end
    if item.quest then
        GameTooltip_AddNormalLine(GameTooltip, "Learned from a quest.")
    elseif item.cost > 0 then
        GameTooltip_AddNormalLine(GameTooltip, COSTS_LABEL .. " " .. C_CurrencyInfo.GetCoinTextureString(item.cost))
    end
    if WT_API.IsIgnored(item.id) then
        GameTooltip_AddColoredLine(GameTooltip, "Ignored in What's Training.", LIGHTYELLOW_FONT_COLOR)
    end
    GameTooltip:Show()
    SpellItem.SetHovered(self, true)
end

local function OnLeave(self)
    GameTooltip:Hide()
    SpellItem.SetHovered(self, false)
end

local function OnClick(self)
    if not InCombatLockdown() and IsModifiedClick("CHATLINK") and self.item.link then
        ChatFrameUtil.InsertLink(self.item.link)
    end
end

function TrainerItem.Create(parent, width, height)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    SpellItem.CreateArt(button, width)
    button:SetScript("OnEnter", OnEnter)
    button:SetScript("OnLeave", OnLeave)
    button:SetScript("OnClick", OnClick)
    button:Hide()
    return button
end

function TrainerItem.SetItem(button, item)
    button.item = item
    local detail = Detail(item)
    local subName = item.rank
    if detail ~= "" then
        subName = subName ~= "" and (subName .. "\n" .. detail) or detail
    end
    SpellItem.ApplyContent(button, {
        name = item.name,
        subName = subName,
        icon = item.icon,
        isPassive = item.isPassive,
        isUnlearned = item.isUnlearned,
    })
    button:Show()
end

function TrainerItem.Clear(button)
    button.item = nil
    button:Hide()
end
