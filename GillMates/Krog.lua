-- Everything on the hook that is not a fish: junk, clams, plants, bottles and chests. Most of it gives nothing, some of it a small prize.
local _, ns = ...
local L = ns.L
local min, max, random = math.min, math.max, math.random
local H = {}
ns.hook = H

---------------------------------------------------------------- what it is
local CLAMS = { [5523] = true, [5524] = true, [7973] = true, [15874] = true }
local CHESTS = {}
for _, id in ipairs({ 6307, 6351, 6352, 6353, 6354, 6355, 6356, 6357, 13874, 13875, 13918, 20708, 21113, 21150, 21228, 274974 }) do CHESTS[id] = true end
local GOODS, HERB, POOR = 7, 9, 0
function H.Kind(id)
    if CLAMS[id] then return "clam" elseif CHESTS[id] then return "chest" end
    local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
    if class == GOODS and sub == HERB or id == 5569 then return "plant" end -- Seaweed is junk to the game, but not to a fish
    return C_Item.GetItemQualityByID(id) == POOR and "junk" or "other"
end

---------------------------------------------------------------- what it gives
-- chance: the first try. Every miss in a row adds a little (ns.db.hookDry), so nobody waits for ever.
local CHANCE = { junk = 0.05, other = 0.03, clam = 0.4, plant = 0.5, chest = 1 }
H.MORE = 0.02
H.MARKS = { 1, 10, 50, 100 } -- so many of the same thing always give something
local PRIZE = { 2, 4, 8, 12 }
local CHEST_PRIZE = { 5, 10, 20, 40 }
local PLANTS, THINGS = { "tang", "rod" }, { "sten", "koral", "kiste", "anker", "lygte" }

-- The next mark for something caught n times, or nil
function H.Next(n) for _, mark in ipairs(H.MARKS) do if n < mark then return mark end end end

local function Prize(kind, was, now)
    local sum, at = 0, nil
    for i, mark in ipairs(H.MARKS) do
        if was < mark and now >= mark then sum, at = sum + (kind == "chest" and CHEST_PRIZE or PRIZE)[i], mark end
    end
    return sum, at
end
-- Returns pearls, food and the key of a decoration
local function Luck(kind)
    local db = ns.db
    if random() >= CHANCE[kind] + H.MORE * (db.hookDry or 0) then
        db.hookDry = (db.hookDry or 0) + 1
        return 0, 0
    end
    db.hookDry = nil
    if kind == "chest" then return random(5, 10), 0, random() < 0.08 and THINGS[random(#THINGS)] or nil
    elseif kind == "clam" then return random(1, 3), 0
    elseif kind == "plant" then
        if random() < 0.06 then return 0, 0, PLANTS[random(#PLANTS)] end
        local food = min(random(4, 8), ns.MAX_FOOD - db.food)
        if food > 0 then return 0, food end
        return 1, 0 -- the food is full
    end
    return kind == "junk" and random() < 0.2 and 2 or 1, 0
end

local asked = {}
function H.Name(id)
    local name = C_Item.GetItemNameByID(id)
    if not name and not asked[id] then
        asked[id] = true
        C_Item.RequestLoadItemDataByID(id)
        C_Timer.After(2, function() if C_Item.GetItemNameByID(id) then ns.Fire("page") end end)
    end
    return name or L("Ukendt ting", "Unknown item")
end

-- n of one thing from one catch. A stack is one try, but every piece counts towards the marks.
function H.Catch(id, n)
    local db, kind = ns.db, H.Kind(id)
    db.hook = db.hook or {}
    local was = db.hook[id] or 0
    local now = was + n
    db.hook[id] = now
    local pearls, food, decor = Luck(kind)
    local prize, mark = Prize(kind, was, now)
    pearls = pearls + prize
    db.pearls, db.food = db.pearls + pearls, db.food + food
    if decor then ns.GiveDecor(decor) end
    if pearls + food > 0 or decor then
        local text = mark == 1 and L("Nyt på krogen: %s", "New on the hook: %s"):format(H.Name(id))
            or mark and L("%s nummer %d på krogen", "%s number %d on the hook"):format(H.Name(id), mark) or L("På krogen: %s", "On the hook: %s"):format(H.Name(id))
        if pearls > 0 then text = text .. (pearls == 1 and L(" · +1 perle", " · +1 pearl") or L(" · +%d perler", " · +%d pearls"):format(pearls)) end
        if food > 0 then text = text .. L(" · +%d foder", " · +%d food"):format(food) end
        if decor then text = text .. L(" · %s til lageret", " · %s for the storage"):format(ns.Named(ns.decorBy[decor])) end
        ns.Fire("hook", text, decor ~= nil or kind == "chest" or (mark or 0) > 1)
        ns.Fire("stats")
    end
    ns.Fire("page")
    return pearls, food, decor
end

-- A stack may be told one by one, so it is gathered for a moment
local bag
function H.Add(id, n)
    if not bag then
        bag = {}
        C_Timer.After(0.2, function()
            local all = bag
            bag = nil
            for item, count in pairs(all) do H.Catch(item, count) end
        end)
    end
    bag[id] = (bag[id] or 0) + n
end

-- The Fishing Log remembers bottles and chests from before. They are counted, but give nothing: only new catches do.
function H.Old(credit)
    local log = _G.TheFishingLogChar
    local finds = type(log) == "table" and type(log.profile) == "table" and log.profile.finds
    if type(finds) ~= "table" then return end
    for id, e in pairs(finds) do
        local n = type(e) == "table" and tonumber(e.count) or 0
        n = n > 0 and n < 1e6 and math.floor(n) or 0
        if CHESTS[id] and n > (credit[id] or 0) then
            ns.db.hook = ns.db.hook or {}
            ns.db.hook[id] = (ns.db.hook[id] or 0) + n - (credit[id] or 0)
            credit[id] = n
        end
    end
end

---------------------------------------------------------------- the album
function H.Rows()
    local list, all, cells = {}, 0, {}
    for id, n in pairs(ns.db.hook or {}) do list[#list + 1] = id; all = all + n end
    table.sort(list, function(a, b)
        local x, y = ns.db.hook[a], ns.db.hook[b]
        if x ~= y then return x > y end
        return a < b
    end)
    for i, id in ipairs(list) do
        local n = ns.db.hook[id]
        local mark = H.Next(n)
        local _, _, _, _, icon = C_Item.GetItemInfoInstant(id)
        cells[i] = { icon = icon or 134400, note = ns.Num(n), tip = H.Name(id),
            tip2 = L("Fanget: %s", "Caught: %s"):format(ns.Num(n)) .. "\n" .. (mark and L("Næste præmie ved nummer %d.", "Next prize at number %d."):format(mark) or L("Alle præmier er hentet.", "Every prize has been won.")) }
    end
    local rows = { { head = L("Fundet på krogen, %s", "Found on the hook, %s"):format(ns.Num(all)) },
        { text = L("Skrammel, muslinger, planter og kister kan give perler, foder eller pynt. Nummer 1, 10, 50 og 100 af den samme ting giver altid perler.",
            "Junk, clams, plants and chests can give pearls, food or decorations. Number 1, 10, 50 and 100 of the same thing always give pearls.") } }
    if #cells > 0 then rows[3] = { cells = cells } end
    return rows
end
