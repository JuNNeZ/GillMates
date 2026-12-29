-- The bottom: sand that can be shaped, and decorations with weight.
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

-- Untouched sand is flat, costs nothing and is not saved
Set(); Quiet(20)
assert(Sum() == 0 and not tank.bed and not G.Shaped())

-- The hand makes a hollow and a bank. No sand is lost, the sides slide until they can stand, and it is there next time
S.edit = true
local function Drag(ax, ay, bx, by)
    local w = S.water
    Mouse(ax, ay); Tick(2); w.scr.OnMouseDown(w, "LeftButton"); Tick(1)
    for i = 1, 12 do Mouse(ax + (bx - ax) * i / 12, ay + (by - ay) * i / 12); Tick(1) end
    w.scr.OnMouseUp(w, "LeftButton"); Tick(1)
end
for _ = 1, 6 do Drag(140, 172, 185, 172) end
assert(math.abs(Sum()) < 0.01, "sand came from nowhere: " .. Sum())
Quiet(40)
assert(math.abs(Sum()) < 0.01)
local low, high = 0, 0
for x = 0, 319 do low, high = math.max(low, G.Shift(x)), math.min(high, G.Shift(x)) end
assert(low > 3 and high < -3, ("the hand did not shape the sand: %.1f %.1f"):format(low, high))
assert(#tank.bed == 160 and G.Shaped() and not tank.bed:find("[%c\"|]"))
local before = {}
for x = 0, 319 do before[x] = G.Shift(x) end
local kept = tank.bed
db.view = "S"; ns.Fire("size"); Tick(5)
db.view = "F"; ns.Fire("size"); Tick(5)
for x = 0, 319 do assert(math.abs(before[x] - G.Shift(x)) <= 1.6, x) end
assert(tank.bed == kept)

-- Heavy things follow the ground under them, and nothing ends up outside the aquarium
S.edit = true
for _, spec in ipairs(ns.decor) do
    if not spec.plant and spec.key ~= "drivtoemmer" and spec.key ~= "flaskeskib" then
        for _, x in ipairs({ 40, 150, 180, 290 }) do
            local d = Set({ k = spec.key, x = x, y = 170 })
            G.Hold(d, x, 160); G.Drag(d, x, 90); Tick(4); G.Drop(d)
            Quiet(30)
            local p = G.Pose(d)
            assert(d.x >= 6 and d.x <= 314 and d.y >= 130 and d.y <= 177, spec.key .. " " .. d.x .. " " .. d.y)
            assert(p.x == p.x and p.y > 120 and p.y <= 182, spec.key .. " lies at " .. tostring(p.y))
            assert(math.abs(p.a) <= math.pi / 2 + 0.01)
        end
    end
end

-- What it is told: stands firm, or rises again by itself
G.Smooth(); Set(); Quiet(30)
assert(not tank.bed)
local lamp = Set({ k = "lygte", x = 160, y = 170 })
assert(G.Stand(lamp) == "r")
lamp.a = 10; G.WakeAll(); Tick(2)
assert(math.abs(G.Pose(lamp).a) > 1)
Go(14)
assert(math.abs(G.Pose(lamp).a) < 0.1 and db.sights.rise, "the lantern did not rise")
G.SetStand(lamp); assert(G.Stand(lamp) == "l" and lamp.o == "l")
G.SetStand(lamp); assert(G.Stand(lamp) == "f" and lamp.o == "f")
G.SetStand(lamp); assert(G.Stand(lamp) == "r" and lamp.o == nil)

-- One on top of another: the upper one falls when the lower one goes
local stone, chest = { k = "sten", x = 160, y = 170 }, { k = "kiste", x = 160, y = 170 }
Set(stone, chest); Quiet(20)
G.Hold(chest, 160, 160); G.Drag(chest, 160, 120); Tick(4); G.Drop(chest); Quiet(30)
local resting = G.Pose(chest).y
G.Hold(stone, stone.x, 160); G.Drag(stone, 60, 160); Tick(4); G.Drop(stone); Quiet(40)
assert(G.Pose(chest).y >= resting and G.Pose(chest).y > 160, "the chest hangs in the water")

-- Two things in the same place push each other apart
local a, b = { k = "kranie", x = 150, y = 170 }, { k = "kranie", x = 156, y = 170 }
Set(a, b); G.WakeAll(); Quiet(40)
assert(math.abs(a.x - b.x) > 10, "they stand inside each other: " .. math.abs(a.x - b.x))

G.Sleep()
print(("OK: sand that keeps its shape, and %d decorations that fall, tip, rise and push."):format(#ns.decor))
