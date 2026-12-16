-- Restock: a rogue's poison reagents and Flash Powder, bought when a vendor opens.
-- Its page is in ClassicAPI's Settings window (AddOn Options, or /restock).
-- Doc headings are ClassicAPI's docs/api; "stock" is the client's own API.
if not CLASSIC_API_VERSION then error("Restock needs ClassicAPI.", 0) end

local _, R = ...
RestockDB = RestockDB or {} -- restored first: LoadSavedVariablesFirst
local db = RestockDB
R.db = db
if type(db.poisons) ~= "table" then db.poisons = {} end -- learned from the Poisons window (Learn.lua)

-- The poisons in the user's order: the saved key, the item name and Claude's target.
R.POISONS = {
    { "keepInstant", "Instant Poison", 20 },
    { "keepDissolvent", "Dissolvent Poison", 0 },
    { "keepCrippling", "Crippling Poison", 10 },
    { "keepMindNumbing", "Mind-numbing Poison", 0 },
    { "keepDeadly", "Deadly Poison", 20 },
    { "keepCorrosive", "Corrosive Poison", 0 },
    { "keepWound", "Wound Poison", 0 },
    { "keepAgitating", "Agitating Poison", 0 },
}
R.FLASH_POWDER = 5140 -- OctoWoW's database (servers/octowow.md); the only item ID in the addon

R.events = {} -- event -> function, filled by Learn.lua and Vendor.lua

local TIP = "Reagents for this many are bought at a poison vendor. 0: none."
local rows = { "Poisons to carry" }
for _, p in ipairs(R.POISONS) do rows[#rows + 1] = { p[1], p[2], TIP, p[3] } end
rows[#rows + 1] = "Reagents"
rows[#rows + 1] = { "keepFlashPowder", "Flash Powder", "Flash Powder is bought up to this many at any vendor that sells it. 0: none.", 20 }

-- Fill the defaults now (the buying starts before the window registers the page),
-- and clear every saved key no row owns (KNOWN_PATTERNS KP-64).
local owned = { poisons = true, minimap = true, minimapAngle = true }
for _, row in ipairs(rows) do
    if type(row) == "table" then
        owned[row[1]] = true
        if db[row[1]] == nil then db[row[1]] = row[4] end
    end
end
for key in pairs(db) do if not owned[key] then db[key] = nil end end
if type(db.minimap) ~= "boolean" then db.minimap = true end -- 1.1.0: the minimap button
if type(db.minimapAngle) ~= "number" then db.minimapAngle = 336 end -- and the angle it was dragged to

local category
-- Rogues only: the page, the slash command and the events exist for no one else.
SettingsRegistrar:AddRegistrant(function()
    if select(2, UnitClass("player")) ~= "ROGUE" then return end
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory("Restock")
    for _, row in ipairs(rows) do
        if type(row) == "string" then
            layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(row))
        else
            local setting = Settings.RegisterAddOnSetting(category, "Restock_" .. row[1], row[1], db, Settings.VarType.Number, row[2], row[4])
            layout:AddInitializer(Settings.CreateControlInitializer("ClassicAPISettingsNumberBoxControlTemplate", setting, nil, row[3]))
        end
    end
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Minimap"))
    local minimap = Settings.RegisterAddOnSetting(category, "Restock_minimap", "minimap", db, Settings.VarType.Boolean,
        "Minimap button", true)
    minimap:SetValueChangedCallback(function() R.MinimapButton() end)
    Settings.CreateCheckbox(category, minimap,
        "A button on the minimap: point at it for what you carry against each number; click it for this page.")
    Settings.RegisterAddOnCategory(category)
    function R.OpenPage() Settings.OpenToCategory(category:GetID()) end
    R.MinimapButton()

    local frame = CreateFrame("Frame")
    R.frame = frame
    frame:SetScript("OnEvent", function(_, event) R.events[event]() end)
    frame:RegisterEvent("MERCHANT_SHOW")
    frame:RegisterEvent("MERCHANT_CLOSED")
    frame:RegisterEvent("TRADE_SKILL_SHOW")
    SLASH_RESTOCK1 = "/restock"
    SlashCmdList.RESTOCK = R.OpenPage
end)
