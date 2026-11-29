local _, ns = ...

-- Points the keys bound to Blizzard's spellbook at the book's secure toggle button. Override
-- bindings sit on top of the user's saved bindings without changing them, and disappear when the
-- addon is disabled.
local Keybinding = {}
ns.Keybinding = Keybinding

local owner = CreateFrame("Frame")
local appliedSignature
local pending = false

function Keybinding:Apply()
    if not ns.db then
        return
    end
    -- Bindings can't be changed in combat; retry when it ends.
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = false

    local keys = ns.db.replaceKey and { GetBindingKey("TOGGLESPELLBOOK") } or {}
    local signature = table.concat(keys, ",")
    -- Setting override bindings fires UPDATE_BINDINGS, which calls Apply again: stop if nothing changed.
    if signature == appliedSignature then
        return
    end
    ClearOverrideBindings(owner)
    for _, key in ipairs(keys) do
        SetOverrideBindingClick(owner, true, key, "BetterSpellbookToggleButton", "LeftButton")
    end
    appliedSignature = signature
end

ns.RegisterEvent("UPDATE_BINDINGS", function()
    Keybinding:Apply()
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if pending then
        Keybinding:Apply()
    end
end)
