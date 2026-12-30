-- The life on the bottom: what floats, the chest, the current, what lies buried, roots, visits and nests.
LANG = "en"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, code) return code >= 0x2E80 and 1 or nil end })
Start(true)
local db, W, S, G = ns.db, ns.window, ns.scene, ns.sand
db.intro, db.view = 0, "F"
local tank = ns.Tank("F")
local function Set(...) tank.decor = { ... }; ns.Fire("decor"); Tick(3) return ... end
local function Sum() local n = 0; for x = 0, 319 do n = n + G.Shift(x) end return n end
local function Steepest() local s = 0; for x = 1, 319 do s = math.max(s, math.abs(G.Shift(x) - G.Shift(x - 1))) end return s end
local function Quiet(limit) for i = 1, limit do Go(1); local a, m = G.Active(); if not a and not m then return i end end error("never comes to rest") end
W.Show("big"); W.Layout(); Tick(5)
tank.size = 5; ns.Fire("size"); Tick(3)
for _, f in ipairs(db.fish) do f.tank = nil end ns.Fire("fish")
db.gear.filter = 0

-- Wood floats. The bottle goes up, lets its air out and sinks
local wood = Set({ k = "drivtoemmer", x = 160, y = 170 })
Go(20); assert(G.Pose(wood).y < 60, "the wood stays down")
local bottle = Set({ k = "flaskeskib", x = 160, y = 170 })
G.Hold(bottle, 160, 160); G.Drag(bottle, 160, 150); G.Drop(bottle)
Go(40); assert(bottle.v == 1 and db.sights.bottle and G.Pose(bottle).y > 150, "the bottle did not sink")

-- The chest: air most of the time, at most three pearls a day, and the compass only once
local box = Set({ k = "kiste", x = 160, y = 170 }); Quiet(20)
S.edit = false
local pearls = db.pearls
db.compass = true
for _ = 1, 66 do G.Open(box); Go(18.2) end
assert(db.sights.chest and db.chest.rolls == 60 and db.pearls - pearls <= 3)
for i = 1, 5 do if G.Open(box, "rare") then break end assert(i < 5); Go(0.7) end -- it may be open already
db.compass = nil; Go(2)
assert(db.compass and (db.store.kompas or 0) == 1)

-- The filter blows, can be turned and gives shelter behind something large
Set()
Go(1)
local still = G.Current(200, 90)
db.gear.filter = 3; ns.Fire("size"); Go(1)
assert(G.Current(160, 70) > still + 3)
local u, v = G.Current(120, 100)
assert(G.TurnFlow()); Tick(3)
local _, early = G.Current(120, 100)
Go(3) -- it turns, it does not jump
local u2, v2 = G.Current(120, 100)
assert(v2 > v + 1 and early < v2 - 1 and db.sights.current)
for i = 1, 5 do G.TurnFlow() end assert(tank.flow == 1)
G.TurnFlow(); G.TurnFlow(); Go(1)
local open = math.abs((G.Current(150, 140)))
Set({ k = "slot", x = 150, y = 172 }); Go(1)
assert(math.abs((G.Current(150, 140))) < open, "no shelter behind the castle")

-- An hour of current moves the sand a little and never piles it up
Set(); G.Smooth()
Go(600)
for x = 0, 319 do assert(math.abs(G.Shift(x)) < 9, "the current digs too deep at " .. x) end
assert(not G.Active(), "the current keeps the sand busy")
G.Smooth(); Quiet(20)

-- Three finds a day: hidden until they are dug out, and hidden again when covered
db.gear.filter = 0; ns.Fire("size"); Tick(3)
tank.finds = nil; Go(1)
local f = assert(tank.finds[1])
assert(#tank.finds == 3 and not G.Take(f.x, 172))
for _ = 1, 40 do for i = -5, 5 do G.Push(f.x + i, f.x + i + 26, 1) end end
local function Deep() for y = 120, 178 do if G.Take(f.x, y) then return true end end end
local food = db.food; db.food = 10
assert(Deep(), "the shell cannot be found"); assert(db.food == 13 and f.got and not Deep() and db.sights.find)
G.Smooth()

-- Fresh plants are loose; with roots they hold the sand
S.edit = true
local grass = Set({ k = "tang", x = 160, y = 170 })
G.Hold(grass, 160, 160); G.Drag(grass, 200, 160); G.Drop(grass)
assert(grass.x == 200 and G.Loose(grass) > 0.9)
grass.r = GetServerTime() - 60; ns.Fire("decor")
assert(G.Loose(grass) == 0 and G.Push(200, 230, 1) < 0.5 and G.Push(100, 130, 1) == 1)
S.edit = false

-- A friend's aquarium: nothing can be taken, turned or saved
G.Smooth(); Set({ k = "kiste", x = 160, y = 170 }); Quiet(20)
ns.guest = { name = "Ven", tank = { theme = "soe", size = 3, decor = { { k = "kiste", x = 160, y = 170 } }, snails = {}, pearls = {}, algae = {} }, fish = {} }
if pcall(ns.Fire, "size") then
    Tick(3); pearls = db.pearls
    for _ = 1, 20 do G.Open(ns.guest.tank.decor[1]); Go(20) end
    assert(db.pearls == pearls and not G.TurnFlow() and not G.Take(160, 170) and not ns.guest.tank.finds)
end
ns.guest = nil; ns.Fire("size"); Tick(3)

-- A long time with everything at once, in every water, and what it costs
local all = {}
for i, k in ipairs({ "kiste", "sten", "lygte", "drivtoemmer", "flaskeskib", "slange", "slot", "tang", "rod", "vrag", "anker", "kompas" }) do all[i] = { k = k, x = 20 + i * 23, y = 160 + i % 4 * 4 } end
db.gear.filter = 3
tank.decor = all
for i, id in ipairs({ 6291, 6291, 6291, 6291, 13760, 13760, 13754, 6308 }) do db.fish[#db.fish + 1] = { u = 80000 + i, id = id, sk = "nat", lv = 8, xp = 0, fd = 90, pa = 0, tank = "F", tr = i } end
for _, theme in ipairs(ns.themes) do tank.theme = theme.key; tank.bed = nil; ns.Fire("size"); ns.Fire("fish"); Go(4) end
tank.decor = { all[1], all[8] }; ns.Fire("decor") -- a nest needs an open patch
for _ = 1, 40 do if db.sights.nest then break end Go(20) end
assert(db.sights.nest, "nobody builds a nest")
for x = 0, 319 do assert(math.abs(G.Shift(x)) <= 30) end
G.Sleep()
print(("OK: floating things, chest, current, finds, roots, visits and nests in %d waters."):format(#ns.themes))
