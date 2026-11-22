-- At a vendor: the reagents for the poisons below their target, and Flash Powder,
-- one purchase at a time. The plan is made again from the bags after each one, so a
-- lost purchase is bought again. Doc headings are in API.md: C_MerchantFrame.GetItemInfo,
-- C_Container.GetContainerItemInfo (the buf form), C_Container.CalculateTotalNumberOfFreeBagSlots,
-- C_Item.GetItemCount, C_Item.GetItemMaxStackSizeByID, BAG_UPDATE_DELAYED.
local _, R = ...
local db, events = R.db, R.events

local buying, pending, token, misses, warned

local function Say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffff9e38Restock:|r " .. text) end
local function Name(id) return C_Item.GetItemNameByID(id) or ("item " .. id) end
local function Target(key) return math.max(0, math.floor(tonumber(db[key]) or 0)) end

-- What the open vendor sells: itemID -> its slot, price and items per purchase.
local function Stock()
    local stock = {}
    for slot = 1, GetMerchantNumItems() do
        local info = C_MerchantFrame.GetItemInfo(slot)
        if info then
            stock[info.itemID] = { slot = slot, price = info.price, per = math.max(1, info.stackCount or 1), left = info.numAvailable or -1 }
        end
    end
    return stock
end

-- Items to buy, pooled over the poisons below target and minus what is carried.
local function Needs(stock)
    local need, unknown = {}, {}
    for _, p in ipairs(R.POISONS) do
        local target, learned = Target(p[1]), db.poisons[p[2]]
        if target > 0 and not learned then
            unknown[#unknown + 1] = p[2]
        elseif target > 0 then
            local make, sold = target - C_Item.GetItemCount(learned.item), true
            for id in pairs(learned.reagents) do sold = sold and stock[id] end
            if make > 0 and sold then
                for id, n in pairs(learned.reagents) do need[id] = (need[id] or 0) + n * make end
            end
        end
    end
    for id, n in pairs(need) do need[id] = n - C_Item.GetItemCount(id) end
    local flash = Target("keepFlashPowder") - C_Item.GetItemCount(R.FLASH_POWDER)
    if flash > 0 and stock[R.FLASH_POWDER] then need[R.FLASH_POWDER] = (need[R.FLASH_POWDER] or 0) + flash end
    return need, unknown
end

-- The purchases in vendor order, their cost, why they cannot be made, and the
-- poisons with a target and no recipe.
local function Plan()
    local stock = Stock()
    local need, unknown = Needs(stock)
    local buys, cost, problem = {}, 0, nil
    for id, n in pairs(need) do
        local s = stock[id]
        if n > 0 then
            local bundles = math.ceil(n / s.per)
            if s.left >= 0 and s.left < bundles then problem = problem or ("the vendor has only " .. s.left * s.per .. " " .. Name(id) .. ".") end
            buys[#buys + 1] = { id = id, slot = s.slot, per = s.per, bundles = bundles }
            cost = cost + bundles * s.price
        end
    end
    table.sort(buys, function(a, b) return a.slot < b.slot end)
    if #buys > 0 and not problem then
        if cost > GetMoney() then problem = "not enough money (" .. GetCoinTextureString(cost) .. ")." end
        -- Room: the free general slots, after the partial stacks of these items fill up.
        local room, info, slots = {}, {}, 0
        for bag = 0, 4 do
            for slot = 1, GetContainerNumSlots(bag) do
                local item = C_Container.GetContainerItemInfo(bag, slot, info)
                if item and need[item.itemID] and need[item.itemID] > 0 then
                    local id = item.itemID
                    room[id] = (room[id] or 0) + (C_Item.GetItemMaxStackSizeByID(id) or 1) - item.stackCount
                end
            end
        end
        for _, buy in ipairs(buys) do
            slots = slots + math.ceil(math.max(0, buy.bundles * buy.per - (room[buy.id] or 0)) / (C_Item.GetItemMaxStackSizeByID(buy.id) or 1))
        end
        if not problem and slots > C_Container.CalculateTotalNumberOfFreeBagSlots() then problem = "not enough bag space." end
    end
    return buys, cost, problem, unknown
end

local function Stop(text)
    buying, pending, token = nil, nil, (token or 0) + 1
    R.frame:UnregisterEvent("BAG_UPDATE_DELAYED")
    if text then Say("stopped, " .. text) end
end

local Next

-- GAP: BuyMerchantItem reports no result (API.md, "No 'did it succeed' event"), so a
-- refused or lost purchase is known only by its items not arriving. A DLL should give
-- a purchase result event, or return a request the result can be matched to.
local function Missed(mine)
    if not buying or mine ~= token then return end
    misses = misses + 1
    if misses >= 3 then return Stop("the vendor did not deliver " .. Name(pending.id) .. ".") end
    Next()
end

function Next()
    local buys, _, problem = Plan()
    if problem then return Stop(problem) end
    local buy = buys[1]
    if not buy then return Stop() end
    -- At most one full stack per purchase, as the stock vendor window buys.
    local cap = buy.per > 1 and C_Item.GetItemMaxStackSizeByID(buy.id) or GetMerchantItemMaxStack(buy.slot)
    local count = math.min(buy.bundles, math.max(1, math.floor((cap or 1) / buy.per)))
    pending = { id = buy.id, want = C_Item.GetItemCount(buy.id) + count * buy.per }
    token = (token or 0) + 1
    local mine = token
    BuyMerchantItem(buy.slot, count)
    C_Timer.After(2, function() Missed(mine) end)
end

events.MERCHANT_SHOW = function()
    local buys, cost, problem, unknown = Plan()
    if #unknown > 0 and not warned then
        warned = true
        Say("open your Poisons window once to learn " .. table.concat(unknown, ", ") .. ".")
    end
    if #buys == 0 then return end
    if problem then return Say("cannot buy: " .. problem) end
    local list = {}
    for _, buy in ipairs(buys) do list[#list + 1] = buy.bundles * buy.per .. " " .. Name(buy.id) end
    Say("buying " .. table.concat(list, ", ") .. " (" .. GetCoinTextureString(cost) .. ").")
    buying, misses = true, 0
    R.frame:RegisterEvent("BAG_UPDATE_DELAYED")
    Next()
end

events.MERCHANT_CLOSED = function() if buying then Stop() end end

events.BAG_UPDATE_DELAYED = function()
    if pending and C_Item.GetItemCount(pending.id) >= pending.want then
        misses = 0
        Next()
    end
end
