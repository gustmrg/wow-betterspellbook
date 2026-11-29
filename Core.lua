local addonName, ns = ...

_G["BINDING_NAME_CLICK BetterSpellbookToggleButton:LeftButton"] = "Toggle BetterSpellbook"

local DEFAULTS = {
    replaceKey = true,
    scale = 1,
    highlightUnbound = true,
    showTrainer = true,
}
ns.DEFAULTS = DEFAULTS

local eventFrame = CreateFrame("Frame")
local handlers = {}

function ns.RegisterEvent(event, handler)
    if not handlers[event] then
        handlers[event] = {}
        eventFrame:RegisterEvent(event)
    end
    table.insert(handlers[event], handler)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    for _, handler in ipairs(handlers[event]) do
        handler(event, ...)
    end
end)

ns.RegisterEvent("ADDON_LOADED", function(_, loadedName)
    if loadedName ~= addonName then
        return
    end
    BetterSpellbookDB = BetterSpellbookDB or {}
    for key, value in pairs(DEFAULTS) do
        if BetterSpellbookDB[key] == nil then
            BetterSpellbookDB[key] = value
        end
    end
    ns.db = BetterSpellbookDB
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    ns.Book:Create()
    ns.Keybinding:Apply()
end)

SLASH_BETTERSPELLBOOK1 = "/bsb"
SlashCmdList.BETTERSPELLBOOK = function(message)
    if message:lower():match("^%s*config") then
        ns.Config:Open()
    else
        ns.Book:Toggle()
    end
end
