-- The Poisons window teaches the addon: each poison's highest rank, its item and
-- its recipe, per character. Only up: a collapsed header can hide the high ranks.
-- GetTradeSkillItemID and GetTradeSkillReagentItemID are in Item.md's "Get*ItemID, companions
-- to the engine's Get*ItemLink family".
local _, R = ...
local db = R.db

local KNOWN = {}
for _, p in ipairs(R.POISONS) do KNOWN[p[2]] = true end

-- "VI" is 6; no numeral is rank 1.
local VALUE = { I = 1, V = 5, X = 10 }
local function Rank(numeral)
    local total, top = 0, 0
    for i = #numeral, 1, -1 do
        local v = VALUE[numeral:sub(i, i)]
        total = v < top and total - v or total + v
        top = math.max(top, v)
    end
    return math.max(total, 1)
end

local function Recipe(row)
    local reagents = {}
    for r = 1, GetTradeSkillNumReagents(row) do
        local id = GetTradeSkillReagentItemID(row, r)
        local _, _, count = GetTradeSkillReagentInfo(row, r)
        if not (id and count) then return end
        reagents[id] = count
    end
    return next(reagents) and reagents
end

R.events.TRADE_SKILL_SHOW = function()
    for row = 1, GetNumTradeSkills() do
        local name, kind = GetTradeSkillInfo(row)
        local poison, numeral = (name or ""):match("^(.-) ?([IVX]*)$")
        if kind ~= "header" and KNOWN[poison] then
            local rank, item, saved = Rank(numeral), GetTradeSkillItemID(row), db.poisons[poison]
            local reagents = item and (not saved or rank >= saved.rank) and Recipe(row)
            if reagents then db.poisons[poison] = { item = item, rank = rank, reagents = reagents } end
        end
    end
end
