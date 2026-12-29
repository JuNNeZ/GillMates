-- Fish newer than this version: recognised by icon, kept as mystery fish, and handed over when a version knows the species.
local original = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return original("tests/" .. path) end
    return original(path)
end
LANG = "en"
dofile("demo.lua")
local tfl = arg[1] == "tfl"
local FISH, LATE, CLAM, SCROLL, OLD = 299001, 299002, 299003, 299004, 5503
local items = { [FISH] = { 237320, 7 }, [LATE] = { 133900, 15 }, [CLAM] = { 134431, 7 }, [SCROLL] = { 133887, 9 }, [OLD] = { 133887, 7 } }
local names = { [FISH] = "Moonlit Gulper" }
C_Item.GetItemInfoInstant = function(id) local i = items[id]; if i then return id, "", "", "", i[1], i[2], 0 end end
C_Item.GetItemNameByID = function(id) return names[id] end
local report
if tfl then
    TheFishingLog = { On = function(_, _, f) report = f end }
    TheFishingLogChar = { caughtIn = { [251524] = { ["Redridge Mountains"] = { c = 4, b = 3.2, s = 0 } }, [LATE] = { Westfall = { c = 2, b = 1.5, s = 0 } }, [CLAM] = { Westfall = { c = 9, b = 1, s = 0 } } } }
end
local stock = 0
for _ in pairs(ns.species) do stock = stock + 1 end
assert(ns.species[251524].name == "Whimsyfin" and ns.species[251524].water == "F")
Start()

local function Catch(id, weight)
    if tfl then report(nil, { itemID = id, zone = "Westfall", weight = weight }) else GillMates.AddCatch(id, 1, "Westfall", weight) end
    Tick(90)
end
if tfl then
    assert(ns.Caught(251524) == 4 and ns.Caught(LATE) == 2, "old catches from the log move in")
    assert(not ns.species[CLAM] and not ns.db.seen[CLAM])
    report(nil, { itemID = FISH, junk = true, weight = 0 })
    assert(not ns.species[FISH])
end
for _, id in ipairs({ CLAM, SCROLL, OLD, 299999 }) do
    Catch(id, 1)
    assert(not ns.species[id] and not ns.db.seen[id] and ns.db.mystery[id] == nil, "only new fish count: " .. id)
end
Catch(FISH, 3.7)
Catch(FISH, 1.2)
local s = assert(ns.species[FISH])
assert(s.mystery and s.name == "Moonlit Gulper" and ns.Caught(FISH) == 2 and ns.Best(FISH) == 3.7)

-- The name can arrive late
if not tfl then Catch(LATE, 1.5) end
names[LATE] = "Tide Whisperer"
Catch(FISH, 1)
if not tfl then Tick(200); assert(ns.species[LATE].name == "Tide Whisperer" and ns.db.mystery[LATE] == "Tide Whisperer") end

-- Every page and both aquariums can show it
local holder = CreateFrame("Frame")
holder:SetSize(200, 200); holder:SetPoint("TOPLEFT")
local f = ns.NewFish(holder)
for look = 0, 3 do for stage = 1, 4 do f:Dress(FISH, ns.Style(FISH, "nat", look > 0 and look or nil), stage, 1) end end
assert(ns.Style(FISH, "nat").pattern == "star")
SlashCmdList.GILLMATES("")
ns.albumPlus.Open(FISH)
Tick(60)
local text = false
for _, o in ipairs(objs) do if type(o.text) == "string" and o.text:find("newer than this version", 1, true) then text = true end end
assert(text, "the album explains the mystery fish")
Tick(300)

-- After a reload it is still there, and nothing was put aside
local before, seen = #ns.db.fish, ns.Caught(FISH)
ns.species[FISH], ns.species[LATE] = nil, nil
ns.Upgrade(ns.db)
assert(ns.species[FISH].mystery and ns.species[FISH].name == "Moonlit Gulper" and #ns.db.fish == before and #ns.db.lost.fish == 0 and ns.Caught(FISH) == seen)

-- A later version with its own drawing takes over
ns.species[FISH] = { name = "Moonlit Gulper", look = "6291", min = 1, max = 5, spec = 6, water = "F", way = "nys", own = "scale", kin = FISH, colors = ns.species[6291].colors }
ns.Upgrade(ns.db)
assert(ns.db.mystery[FISH] == nil and not ns.species[FISH].mystery and #ns.db.fish == before and ns.Caught(FISH) == seen)
local now = 0
for _ in pairs(ns.species) do now = now + 1 end
assert(now == stock + 2)
print("OK: new fish are recognised, junk is not, and their catches survive a reload and a later version. " .. (tfl and "The Fishing Log" or "Own listener"))
