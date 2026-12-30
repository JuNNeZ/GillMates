-- Where the fish come from: every real catch, once, no matter which fishing addons are running.
--
-- New catches have one source at a time. The Fishing Log announces each catch with its weight, so it is used when it is there.
-- Otherwise this file watches the loot itself. Other addons may empty the loot window before we see it, so three things
-- are compared for every cast: the loot window, the chat line and what other addons report. The highest number wins.
local _, ns = ...
local L = ns.L
local floor, max, random = math.floor, math.max, math.random

ns.catch = { mode = "own" }
local C = ns.catch

---------------------------------------------------------------- waters
-- Every theme and souvenir belongs to one water, named in English after its zone. Some of those zones have no flight master for
-- one of the factions, so that faction has a water of its own that counts just as much. Flights to a city land in the city.
-- { id, name, water, shown to: A, H or both, landing: a city stands for its zone, more: counts too, but is not shown }
local PLACES = {
    { 1429, "Elwynn Forest", "Elwynn Forest", "A" }, { 1453, "Stormwind City", "Elwynn Forest", "A", true },
    { 1420, "Tirisfal Glades", "Elwynn Forest", "H" }, { 1458, "Undercity", "Elwynn Forest", "H", true },
    { 1426, "Dun Morogh", "Dun Morogh", "A" }, { 1455, "Ironforge", "Dun Morogh", "A", true }, { 1416, "Alterac Mountains", "Dun Morogh", "H" },
    { 1432, "Loch Modan", "Loch Modan", "A" }, { 1421, "Silverpine Forest", "Loch Modan", "H" },
    { 1437, "Wetlands", "Wetlands", "A" }, { 1417, "Arathi Highlands", "Wetlands", "H" },
    { 1433, "Redridge Mountains", "Redridge Mountains", "A" }, { 1424, "Hillsbrad Foothills", "Redridge Mountains", "H" },
    { 1439, "Darkshore", "Darkshore", "A" }, { 1440, "Ashenvale", "Darkshore", "H" },
    { 1445, "Dustwallow Marsh", "Swamp of Sorrows", "A" }, { 1435, "Swamp of Sorrows", "Swamp of Sorrows", "H" },
    { 1413, "The Barrens", "The Barrens" }, { 1443, "Desolace", "Desolace" }, { 1434, "Stranglethorn Vale", "Stranglethorn Vale" },
    { 1444, "Feralas", "Feralas" }, { 1452, "Winterspring", "Winterspring" },
    { 1438, "Teldrassil", "Teldrassil", "A" }, { 1457, "Darnassus", "Teldrassil", "A", true }, { 1412, "Mulgore", "Teldrassil", "H" }, { 1456, "Thunder Bluff", "Teldrassil", "H", true },
    { 1436, "Westfall", "Westfall", "A" }, { 1411, "Durotar", "Westfall", "H" }, { 1454, "Orgrimmar", "Westfall", "H", true },
    { 1431, "Duskwood", "Duskwood", "A" }, { 1422, "Western Plaguelands", "Duskwood", "H" }, { 1446, "Tanaris", "Tanaris" },
    -- the rest of the world counts for the water it looks like
    { 1450, "Moonglade", "Teldrassil", more = true }, { 1423, "Eastern Plaguelands", "Duskwood", more = true }, { 1448, "Felwood", "Duskwood", more = true },
    { 1430, "Deadwind Pass", "Duskwood", more = true }, { 1451, "Silithus", "Tanaris", more = true }, { 1447, "Azshara", "Darkshore", more = true },
    { 1425, "The Hinterlands", "Feralas", more = true }, { 1449, "Un'Goro Crater", "Stranglethorn Vale", more = true }, { 1442, "Stonetalon Mountains", "Loch Modan", more = true },
    { 1441, "Thousand Needles", "The Barrens", more = true }, { 1418, "Badlands", "Desolace", more = true }, { 1419, "Blasted Lands", "Desolace", more = true },
    { 1427, "Searing Gorge", "Desolace", more = true }, { 1428, "Burning Steppes", "Desolace", more = true },
}
ns.PLACES = PLACES
-- Zones new in Forever. They have a Live Pond of their own and no themed water in the big tanks.
local NEW_PLACES = {
    { 2548, "Riverglades" }, { 2521, "Zephras Isle" }, { 2665, "Zephras Isle" }, { 2652, "Shen'dralas" }, { 2482, "Mount Hyjal" },
}
ns.NEW_PLACES = NEW_PLACES
local waters, ids
local function PlaceName(p)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(p[1])
    return info and info.name or p[2]
end
-- The water a zone belongs to. Takes the zone's name in English or in the language of the game.
function ns.Zone(name)
    if not waters then
        waters, ids = {}, {}
        for _, p in ipairs(PLACES) do
            for _, n in ipairs({ p[2], PlaceName(p) }) do waters[n], ids[n] = p[3], p[1] end
        end
        for _, p in ipairs(NEW_PLACES) do
            for _, n in ipairs({ p[2], PlaceName(p) }) do waters[n], ids[n] = p[2], ids[n] or p[1] end
        end
    end
    return waters[name] or name, ids[name]
end

-- A zone's English name in the language of the game.
local labels
function ns.ZoneLabel(name)
    if not labels then
        labels = {}
        for _, list in ipairs({ PLACES, NEW_PLACES }) do
            for _, p in ipairs(list) do labels[p[2]] = PlaceName(p) end
        end
    end
    return labels[name] or name
end

-- Where the player finds a water, the own faction's zone first. landing: only where a flight can end.
function ns.Places(water, landing)
    local side = UnitFactionGroup and UnitFactionGroup("player")
    side = side == "Horde" and "H" or side == "Alliance" and "A" or nil
    local mine, other = nil, nil
    for _, p in ipairs(PLACES) do
        if p[3] == water and not p.more and (landing or not p[5]) then
            if not p[4] or p[4] == side or not side and not mine then mine = PlaceName(p) else other = PlaceName(p) end
        end
    end
    if landing or not other or not mine then return mine or other or water end
    return L("%s eller %s", "%s or %s"):format(mine, other)
end

local function ZoneHere()
    local z = GetRealZoneText and GetRealZoneText()
    return z and z ~= "" and z or "?"
end

---------------------------------------------------------------- credit: what has already been counted
local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
end
C.CharKey = CharKey

local function Credit(id, n)
    local all, key = ns.db.credit, CharKey()
    all[key] = all[key] or {}
    all[key][id] = (all[key][id] or 0) + n
end

-- The game's fish have no weight. Without The Fishing Log we roll one the same way: small ones are common, big ones rare.
local function RollWeight(s)
    if s.spec > 0 and random() < 0.01 then return s.spec * (1 + random() * 0.4), true end
    return s.min + (s.max - s.min) * random() ^ 2.2, false
end

local function Count(id, n, zone, weight, spec, evidence)
    local s = ns.species[id]
    if not s then return end
    if not weight then weight, spec = RollWeight(s) end
    Credit(id, n)
    zone = zone or ZoneHere()
    ns.Catch(id, n, zone, weight, spec)
    if ns.extras then ns.extras.Diagnostic(id, n, zone, evidence or { source = C.mode }) end
end

---------------------------------------------------------------- our own listener
local cast, prev, window, unlinked
local fishingName

local function IsFishing(spellID)
    if spellID == 7620 then return true end
    local name
    if C_Spell and C_Spell.GetSpellInfo then
        if not fishingName then local i = C_Spell.GetSpellInfo(7620); fishingName = i and i.name end
        local i = C_Spell.GetSpellInfo(spellID)
        name = i and i.name
    elseif GetSpellInfo then
        fishingName = fishingName or GetSpellInfo(7620)
        name = GetSpellInfo(spellID)
    end
    return name ~= nil and name == fishingName
end

local function NewCast()
    prev, window = cast, nil
    cast = { at = GetTime(), done = {}, window = {}, chat = {}, other = {} }
end

-- The cast that loot seen now belongs to. A fresh bobber cannot have caught anything for the first two seconds.
local function Current()
    local now = GetTime()
    if cast and not cast.confirmed and now - cast.at < 2 then
        if prev and prev.stop and now - prev.stop < 5 then return prev end
        return
    end
    if cast and now - cast.at < 35 and (not cast.stop or now - cast.stop < 5) then return cast end
end

local function Settle(c, id, weight)
    local w, chat, other, before = c.window[id] or 0, c.chat[id] or 0, c.other[id] or 0, c.done[id] or 0
    local n = max(w, chat, other) - before
    if n > 0 then c.done[id] = before + n end
    if C.mode ~= "own" then return end
    local e = { source = "cast", window = w, chat = chat, other = other, before = before }
    if n > 0 then Count(id, n, c.zone, weight, nil, e)
    elseif ns.extras and before > 0 then
        local key = w .. "/" .. chat .. "/" .. other
        c.diagnostic = c.diagnostic or {}
        if c.diagnostic[id] ~= key then ns.extras.Diagnostic(id, 0, c.zone, e); c.diagnostic[id] = key end
    end
end

-- Something that is not a fish. It only counts from a real fishing window, so an opened clam or a picked herb never does.
local function SettleOther(c, id, from, n)
    c.finds = c.finds or {}
    local e = c.finds[id] or { window = 0, chat = 0, done = 0 }
    c.finds[id] = e
    if from == "chat" then e.chat = e.chat + n else e.window = max(e.window, n) end
    n = max(e.window, e.chat) - e.done
    if n < 1 then return end
    e.done = e.done + n
    if C.mode ~= "own" then return end
    Credit(id, n)
    ns.hook.Add(id, n)
end

local function ItemID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

local function Secret(v) return issecretvalue and issecretvalue(v) end

-- Loot from something that was alive is never a catch
local function Corpse()
    local guid = GetLootSourceInfo and GetNumLootItems() > 0 and GetLootSourceInfo(1)
    return type(guid) == "string" and not Secret(guid) and guid:find("^Creature") ~= nil
end

local function ReadWindow()
    local real = IsFishingLoot and IsFishingLoot()
    window = window or {}
    local c = window.cast or Current()
    -- The game can be a moment late in saying that this is fishing loot. A bobber that was just clicked is proof enough.
    window.real = real and not Corpse()
    if Corpse() or (not real and not (c and c.stop and GetTime() - c.stop < 1.5)) then
        window.other = true
        return
    end
    if not c then
        if not real then return end
        NewCast()
        c, window = cast, {}
        c.stop = c.at
    end
    if real then
        c.confirmed = true
        if unlinked and GetTime() - unlinked.at < 2 and unlinked.zone == (c.zone or ZoneHere()) then
            for id, amount in pairs(unlinked.other) do
                -- The addon report arrived before a loot window linked it to a cast.
                c.other[id] = max(c.other[id] or 0, amount)
                c.done[id] = max(c.done[id] or 0, amount)
            end
        end
        unlinked = nil
    end
    window.cast, window.other = c, nil
    c.zone = c.zone or ZoneHere()
    local sum, finds = {}, {}
    for slot = 1, GetNumLootItems() do
        local _, _, amount = GetLootSlotInfo(slot)
        local link = GetLootSlotLink(slot)
        if not Secret(link) and not Secret(amount) then
            local id = ItemID(link)
            local to = ns.Fished(id) and sum or id and window.real and finds
            if to then to[id] = (to[id] or 0) + max(1, amount or 1) end
        end
    end
    for id, n in pairs(sum) do
        c.window[id] = max(c.window[id] or 0, n)
        Settle(c, id)
    end
    for id, n in pairs(finds) do SettleOther(c, id, "window", n) end
end

local patterns
local function Pattern(text)
    local parts, captures = { "^" }, {}
    local start, count = 1, 0
    while true do
        local first, last, kind = text:find("%%%d*%$?([sd%%])", start)
        parts[#parts + 1] = text:sub(start, first and first - 1 or -1):gsub("([%%%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
        if not first then break end
        if kind == "%" then
            parts[#parts + 1] = "%%"
        else
            count = count + 1
            captures[kind] = count
            parts[#parts + 1] = kind == "d" and "(%d+)" or "(.+)"
        end
        start = last + 1
    end
    parts[#parts + 1] = "$"
    return { match = table.concat(parts), link = captures.s, amount = captures.d }
end

local BUSY = { "MerchantFrame", "MailFrame", "TradeFrame", "BankFrame", "AuctionHouseFrame", "AuctionFrame", "QuestFrame" }

local function ReadChat(text, guid, lineID)
    if Secret(text) or Secret(guid) or type(text) ~= "string" then return end
    if guid and guid ~= "" and guid ~= UnitGUID("player") then return end
    if window and window.other then return end
    for _, f in ipairs(BUSY) do if _G[f] and _G[f].IsShown and _G[f]:IsShown() then return end end
    if not patterns then
        patterns = { Pattern(LOOT_ITEM_SELF_MULTIPLE or "You receive loot: %sx%d."), Pattern(LOOT_ITEM_SELF or "You receive loot: %s.") }
    end
    local pattern = patterns[1]
    local a, b = text:match(pattern.match)
    if not a then
        pattern = patterns[2]
        a, b = text:match(pattern.match)
    end
    local link = pattern.link == 1 and a or b
    local amount = pattern.amount == 1 and a or pattern.amount == 2 and b
    local id = ItemID(link)
    local c = window and window.cast or Current()
    local fish = ns.Fished(id)
    if not c or not id or not fish and not (window and window.real) then return end
    if not Secret(lineID) and type(lineID) == "number" and lineID > 0 then
        c.lines = c.lines or {}
        if c.lines[lineID] then return end
        c.lines[lineID] = true
    end
    c.zone = c.zone or ZoneHere()
    if not fish then return SettleOther(c, id, "chat", tonumber(amount) or 1) end
    c.chat[id] = (c.chat[id] or 0) + (tonumber(amount) or 1)
    Settle(c, id)
end

---------------------------------------------------------------- open door for other addons
-- GillMates.AddCatch(itemID, amount, zone, weight). Safe to call even if we saw the same catch ourselves.
function C.AddCatch(id, n, zone, weight)
    id, n = tonumber(id), floor(tonumber(n) or 1)
    if not id or not (n >= 1 and n <= 1000) or not ns.Fished(id) or not ns.db then return false end
    if C.mode == "tfl" then return false end -- The Fishing Log already reports every catch
    weight = tonumber(weight)
    if not (weight and weight > 0 and weight < math.huge) then weight = nil end
    local c = window and window.cast or Current()
    if c then
        c.zone = c.zone or zone
        c.other[id] = (c.other[id] or 0) + n
        Settle(c, id, weight)
    else
        local now, place = GetTime(), ZoneHere()
        if not unlinked or now - unlinked.at >= 2 or unlinked.zone ~= place then
            unlinked = { at = now, zone = place, other = {} }
        end
        unlinked.other[id] = (unlinked.other[id] or 0) + n
        Count(id, n, zone, weight, nil, { source = "addon" })
    end
    return true
end

---------------------------------------------------------------- readers for old catches
local function T(v, ...)
    for i = 1, select("#", ...) do
        if type(v) ~= "table" then return nil end
        v = v[(select(i, ...))]
    end
    return type(v) == "table" and v or nil
end
local function N(v) v = tonumber(v); return v and v > 0 and v < 1e7 and floor(v) or 0 end
local function Pairs(t) if type(t) == "table" then return pairs(t) end return function() end end

-- scope: "char" knows this character only, "all" covers the whole account. add(itemID, zone, count, best, specimen)
C.readers = {
    { name = "The Fishing Log", addon = "TheFishingLog", scope = "char", read = function(add)
        for id, waters in Pairs(T(_G.TheFishingLogChar, "caughtIn")) do
            for zone, e in Pairs(waters) do
                if type(e) == "table" then add(id, zone, N(e.c), tonumber(e.b), tonumber(e.s)) end
            end
        end
    end },
    { name = "OneCast", addon = "OneCast", scope = "char", read = function(add)
        local known = {}
        for zone, z in Pairs(T(_G.OneCastCharDB, "zoneStats")) do
            for id, e in Pairs(T(z, "items")) do
                local n = type(e) == "table" and N(e.count) or 0
                known[id] = (known[id] or 0) + n
                add(id, zone, n)
            end
        end
        for id, e in Pairs(T(_G.OneCastCharDB, "lifetime", "items")) do
            add(id, "?", max(0, (type(e) == "table" and N(e.count) or 0) - (known[id] or 0)))
        end
    end },
    { name = "SBF: One Button Fishing", addon = "SBF", scope = "all", read = function(add)
        local stats, known = T(_G.SBFData, "db", "stats"), {}
        for _, z in Pairs(T(stats, "zones")) do
            for id, n in Pairs(T(z, "items")) do
                known[id] = (known[id] or 0) + N(n)
                add(id, type(z.zone) == "string" and z.zone ~= "" and z.zone or "?", N(n))
            end
        end
        for id, e in Pairs(T(stats, "items")) do
            add(id, "?", max(0, (type(e) == "table" and N(e.n) or 0) - (known[id] or 0)))
        end
    end },
    { name = "Fishing Buddy", addon = "FishingBuddy", scope = "all", read = function(add)
        for place, items in Pairs(T(_G.FishingBuddy_Info, "FishingHoles")) do
            local info = type(place) == "number" and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(floor(place / 1000))
            for id, n in Pairs(items) do add(id, info and info.name or "?", N(n)) end
        end
    end },
}

local function ReadAll(scope)
    local best = {} -- [itemID] = { total, rows }
    for _, r in ipairs(C.readers) do
        if r.scope == scope then
            local mine, total = {}, 0
            local ok = pcall(r.read, function(id, zone, n, b, s)
                id = tonumber(id)
                if n < 1 or not ns.Fished(id) then return end
                zone = type(zone) == "string" and zone or "?"
                local e = mine[id]
                if not e then e = { total = 0, rows = {} }; mine[id] = e end
                e.total, total = e.total + n, total + n
                table.insert(e.rows, { id, zone, n, b or 0, s or 0 })
            end)
            r.total = ok and total or 0
            for id, e in pairs(mine) do
                if ok and (not best[id] or e.total > best[id].total) then best[id] = e end
            end
        end
    end
    return best
end

-- Bring in what other addons remember and we have not counted. Several addons saw the same fish, so the highest number is used.
function C.Sync()
    local db, key, rows = ns.db, CharKey(), {}
    db.credit[key], db.credit["*"] = db.credit[key] or {}, db.credit["*"] or {}
    local mine, pool = db.credit[key], db.credit["*"]
    ns.hook.Old(mine)
    local function Take(e, want)
        table.sort(e.rows, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end return a[2] < b[2] end)
        for _, r in ipairs(e.rows) do
            local n = math.min(want, r[3])
            want = want - n
            -- a new record counts even when the number of catches is unchanged
            local s = db.seen[r[1]] and db.seen[r[1]][r[2]]
            if n > 0 then rows[#rows + 1] = { r[1], r[2], n, r[4], r[5] }
            elseif s and r[4] > s[2] then s[2] = r[4] end
        end
    end
    for id, e in pairs(ReadAll("char")) do
        local missing = e.total - (mine[id] or 0)
        if missing > 0 then
            -- an account-wide log may have given us these already
            local known = math.min(missing, pool[id] or 0)
            if known > 0 then pool[id] = pool[id] - known end
            mine[id] = e.total
            Take(e, missing - known)
        else
            Take(e, 0)
        end
    end
    for id, e in pairs(ReadAll("all")) do
        local have = 0
        for _, c in pairs(db.credit) do have = have + (c[id] or 0) end
        if e.total > have then
            pool[id] = (pool[id] or 0) + e.total - have
        end
        Take(e, max(0, e.total - have))
    end
    if #rows == 0 then return 0, {} end
    table.sort(rows, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
    return ns.Import(rows)
end

---------------------------------------------------------------- the known fishing addons, for the log page
C.KNOWN = {
    { "The Fishing Log", { "TheFishingLog", "TheFishingLogMerged" }, "Melder hver fangst med vægt. Gamle fangster hentes.", "Reports each catch with its weight. Old catches are read." },
    { "OneCast", { "OneCast" }, "Gamle fangster hentes.", "Old catches are read." },
    { "SBF: One Button Fishing", { "SBF" }, "Gamle fangster hentes.", "Old catches are read." },
    { "Fishing Buddy", { "FishingBuddy" }, "Gamle fangster hentes.", "Old catches are read." },
    { "Better Fishing", { "BetterFishing" }, "Nye fangster tælles. Den gemmer ikke gamle.", "New catches count. It keeps no old ones." },
    { "Angleur", { "Angleur", "AngleurForever" }, "Nye fangster tælles. Den gemmer ikke gamle.", "New catches count. It keeps no old ones." },
    { "Angler Atlas", { "AnglerAtlas" }, "Nye fangster tælles. Den er et opslagsværk.", "New catches count. It is a reference book." },
    { "Forever Fishing", { "ForeverFishing" }, "Nye fangster tælles.", "New catches count." },
    { "FishFry", { "FishFry" }, "Nye fangster tælles.", "New catches count." },
    { "FishMate", { "FishMate" }, "Nye fangster tælles.", "New catches count." },
    { "Schmendrick Fishing", { "SchmendrickFishingForever", "SchmendrickFishing" }, "Nye fangster tælles.", "New catches count." },
}
function C.Loaded(names)
    local fn = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    for _, n in ipairs(names) do if fn and fn(n) then return true end end
    return false
end

---------------------------------------------------------------- wiring
function C.OnEvent(event, ...)
    if event == "UNIT_SPELLCAST_CHANNEL_START" then
        local _, _, spellID = ...
        if not Secret(spellID) and IsFishing(spellID) then NewCast(); ns.Fire("fishing", true) end
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        local _, _, spellID = ...
        if cast and not cast.stop and not Secret(spellID) and IsFishing(spellID) then cast.stop = GetTime(); ns.Fire("fishing", false) end
    elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
        ReadWindow()
    elseif event == "LOOT_CLOSED" then
        local w = window
        C_Timer.After(0.3, function() if window == w then window = nil end end)
    elseif event == "CHAT_MSG_LOOT" then
        local text, lineID, guid = ..., select(11, ...)
        C_Timer.After(0, function() ReadChat(text, guid, lineID) end)
    end
end

function C.Start()
    local TFL = _G.TheFishingLog
    if type(TFL) == "table" and type(TFL.On) == "function" and not TFL.inert then
        C.mode = "tfl"
        TFL:On("TFL_CATCH", function(_, c)
            local id = type(c) == "table" and not c.test and tonumber(c.itemID)
            if not id then return end
            if c.junk or not ns.Fished(id) then -- its word is enough: nothing it calls junk becomes a new species
                if not ns.species[id] then Credit(id, 1); ns.hook.Add(id, 1) end
                return
            end
            Count(c.itemID, 1, c.zone, tonumber(c.weight), c.specimen and true or false)
        end)
    end
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "CHAT_MSG_LOOT" }) do f:RegisterEvent(e) end
    f:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    f:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    f:SetScript("OnEvent", function(_, event, ...) C.OnEvent(event, ...) end)
end
