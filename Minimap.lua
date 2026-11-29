-- Restock: the minimap button (1.1.0), for rogues only, as the page. Click or
-- right-click: the page; drag: round the minimap, the angle saved. The tooltip
-- holds what you carry against each target. AutoLazy's tray takes it in like any
-- other minimap button.
local _, R = ...
if not R.db then return end -- no ClassicAPI: Core.lua said so
local db = R.db
local RADIUS = 80 -- UNVERIFIED with a square minimap (Tweaks): there the tray holds it

local button = CreateFrame("Button", "Restock_Minimap", Minimap)
button:Hide() -- shown by the page's registration, for rogues

local function Place()
    local angle = math.rad(db.minimapAngle)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", RADIUS * math.cos(angle), RADIUS * math.sin(angle))
end

-- While dragged only: the angle from the minimap's centre to the pointer.
local function Drag()
    local x, y = GetCursorPosition()
    local scale, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
    db.minimapAngle = math.floor(math.deg(math.atan2(y / scale - cy, x / scale - cx)) + 0.5)
    Place()
end

-- One line per poison or reagent with a target: carried / target, gold when it is
-- reached. A poison whose recipe the Poisons window has not shown yet is counted by
-- nothing (its item is not known), so it says so.
local function Line(name, have, target)
    local done = have and have >= target
    GameTooltip:AddDoubleLine(name, have and (have .. " / " .. target) or "open your Poisons window",
        1, 1, 1, 1, done and 0.82 or 0.62, done and 0 or 0.22)
end
local function Tip()
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText("Restock")
    local any
    for _, p in ipairs(R.POISONS) do
        local target, learned = math.floor(tonumber(db[p[1]]) or 0), db.poisons[p[2]]
        if target > 0 then
            Line(p[2], learned and C_Item.GetItemCount(learned.item), target)
            any = true
        end
    end
    local flash = math.floor(tonumber(db.keepFlashPowder) or 0)
    if flash > 0 then Line("Flash Powder", C_Item.GetItemCount(R.FLASH_POWDER), flash); any = true end
    if not any then GameTooltip:AddLine("Nothing to carry yet.", 1, 0.62, 0.22) end
    GameTooltip:AddLine("Click: settings. Drag: move.", 1, 1, 1)
    GameTooltip:Show()
end

button:SetSize(32, 32)
button:SetFrameStrata("MEDIUM")
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:RegisterForDrag("LeftButton")
local icon = button:CreateTexture(nil, "BACKGROUND")
icon:SetSize(20, 20)
icon:SetPoint("CENTER", button, "CENTER", 0, 1)
icon:SetTexture("Interface\\AddOns\\Restock\\media\\Restock-Icon") -- two vials, one being filled
local border = button:CreateTexture(nil, "OVERLAY")
border:SetSize(54, 54)
border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
button:SetScript("OnClick", function() GameTooltip:Hide(); R.OpenPage() end)
button:SetScript("OnEnter", Tip)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)
button:SetScript("OnDragStart", function() GameTooltip:Hide(); this:SetScript("OnUpdate", Drag) end)
button:SetScript("OnDragStop", function() this:SetScript("OnUpdate", nil) end)
button:SetScript("OnHide", function() this:SetScript("OnUpdate", nil) end)
Place()

-- The page's switch; the page exists for rogues only.
function R.MinimapButton() button:SetShown(R.OpenPage ~= nil and db.minimap) end
