local _, ns = ...

-- Reads the spellbook and shapes it like retail: a Class tab with one header per skill line,
-- a General tab and a Pet tab. No frames here.
local Data = {}
ns.Data = Data

local ItemType = Enum.SpellBookItemType
local Bank = Enum.SpellBookSpellBank

local function ReadItem(slot, bank, group)
    local info = C_SpellBook.GetSpellBookItemInfo(slot, bank)
    if not info or info.itemType == ItemType.None then
        return nil
    end
    local subName = info.subName or ""
    if subName == "" and info.isPassive then
        subName = SPELL_PASSIVE
    end
    return {
        slot = slot,
        bank = bank,
        spellID = info.spellID,
        actionID = info.actionID,
        itemType = info.itemType,
        name = info.name or "",
        subName = subName,
        icon = info.iconID,
        isPassive = info.isPassive,
        isUnlearned = group.isOffSpec or info.itemType == ItemType.FutureSpell,
    }
end

-- Same rules as Blizzard's SpellBookFrameMixin:ShouldDisplaySpellBookItem, driven by the same CVars,
-- so the preferences stay in sync with the Blizzard spellbook. Search ignores the passive/rank filters.
local function CreateFilter(searching)
    local hidePassives = not searching and GetCVarBool("spellBookHidePassives")
    local hideLowRank = not searching and not GetCVarBool("ShowAllSpellRanks")
    local hideFlyouts = GetCVarBool("spellBookHideFlyouts")
    return function(slot, bank)
        if hidePassives and C_SpellBook.IsSpellBookItemPassive(slot, bank) then
            return false
        end
        if hideLowRank and C_SpellBook.IsSpellBookItemLowRank(slot, bank) then
            return false
        end
        local isFlyout = C_SpellBook.GetSpellBookItemType(slot, bank) == ItemType.Flyout
        if hideFlyouts and isFlyout then
            return false
        end
        if not hideFlyouts and C_SpellBook.IsSpellBookItemLooseFlyoutMember(slot, bank) then
            return false
        end
        return true
    end
end

-- Returns { { key, name, groups = { { name, offset, count, bank, isOffSpec } } } }.
function Data.GetCategories()
    local class = { key = "class", name = UnitClass("player"), groups = {} }
    local general = { key = "general", name = GENERAL_SPELLS, groups = {} }

    for index = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local line = C_SpellBook.GetSpellBookSkillLineInfo(index)
        if line and not line.shouldHide then
            local group = {
                name = line.name,
                offset = line.itemIndexOffset,
                count = line.numSpellBookItems,
                bank = Bank.Player,
                isOffSpec = line.offSpecID ~= nil,
            }
            if index == Enum.SpellBookSkillLineIndex.General then
                group.name = nil
                table.insert(general.groups, group)
            else
                table.insert(class.groups, group)
            end
        end
    end

    local categories = { class, general }
    local numPetSpells = C_SpellBook.HasPetSpells()
    if numPetSpells and numPetSpells > 0 and PetHasSpellbook() then
        table.insert(categories, {
            key = "pet",
            name = PET,
            groups = { { offset = 0, count = numPetSpells, bank = Bank.Pet } },
        })
    end
    return categories
end

-- Groups to display: the selected tab or, while searching, the matches across every tab
-- (each header prefixed with its tab name). Returns { { name, items } }.
function Data.GetVisibleGroups(categories, selectedKey, query)
    local searching = query ~= ""
    local needle = query:lower()
    local keep = CreateFilter(searching)
    local visible = {}

    for _, category in ipairs(categories) do
        if searching or category.key == selectedKey then
            for _, group in ipairs(category.groups) do
                local items = {}
                for slot = group.offset + 1, group.offset + group.count do
                    if keep(slot, group.bank) then
                        local item = ReadItem(slot, group.bank, group)
                        if item and (not searching or item.name:lower():find(needle, 1, true)) then
                            table.insert(items, item)
                        end
                    end
                end
                if #items > 0 then
                    local name = group.name
                    if searching then
                        name = name and (category.name .. " - " .. name) or category.name
                    end
                    table.insert(visible, { name = name, items = items })
                end
            end
        end
    end
    return visible
end

-- Splits groups into pages (one page = one side of the book). A header never sits alone at the
-- bottom of a page. Returns { { { kind = "header", text, y } | { kind = "item", item, y, col } } }.
function Data.Paginate(groups, layout)
    local pages, page, y = {}, {}, 0
    local function NewPage()
        table.insert(pages, page)
        page, y = {}, 0
    end

    for _, group in ipairs(groups) do
        if y > 0 then
            y = y + layout.groupSpacing
        end
        if group.name then
            if y > 0 and y + layout.headerHeight + layout.rowHeight > layout.pageHeight then
                NewPage()
            end
            table.insert(page, { kind = "header", text = group.name, y = y })
            y = y + layout.headerHeight
        end
        local rowY
        for index, item in ipairs(group.items) do
            local col = (index - 1) % layout.columns
            if col == 0 then
                if y + layout.rowHeight > layout.pageHeight then
                    NewPage()
                end
                rowY = y
                y = y + layout.rowHeight
            end
            table.insert(page, { kind = "item", item = item, y = rowY, col = col })
        end
    end
    if #page > 0 then
        table.insert(pages, page)
    end
    return pages
end
