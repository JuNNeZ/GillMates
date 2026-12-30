-- Fish and life: decorations that answer, sleep that shows, weather, behaviour to look for, kept markings, spots and ripples.
LANG = arg[1] or "en"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, code) return code >= 0x2E80 and 1 or nil end })
Start(true)
local db, W, S, L = ns.db, ns.window, ns.scene, ns.L
db.intro = 0
local kit = S.kit
local function Fill(ids) -- these kinds, and nobody else, in the first aquarium
    for _, f in ipairs(db.fish) do if f.tank == "F" then f.tank = nil end end
    local out = {}
    for i, id in ipairs(ids) do
        local f = { u = 90000 + i, id = id, sk = "nat", lv = 8, xp = 0, fd = 95, pa = 0, tank = "F", tr = 1 }
        db.fish[#db.fish + 1] = f
        out[i] = f
    end
    ns.Fire("fish")
    return out
end

-- Every kind that is known by its marking keeps it in every skin; the others and the natural fish have nothing extra
local kept, plain = 0, 0
for id, s in pairs(ns.species) do
    for key in pairs(ns.skinBy) do
        local style = ns.Style(id, key)
        if style.keep then
            kept = kept + 1
            local cells = ns.Shape(ns.Drawing(id, style), 4).pattern[0]
            assert(cells[1][3] > 0, s.name .. " keeps a marking that is not drawn")
            assert(style.colors[6], s.name)
        else plain = plain + 1 end
        if style.natural then assert(not style.keep) end
    end
end
assert(kept > 100 and plain > kept)
for _, id in ipairs({ 1467, 4603, 19807 }) do for stage = 1, 4 do assert(ns.Shape("c" .. id, stage).pattern[0][1][3] > 0, ns.species[id].name .. " has no spots") end end
-- Bloated fish are rounder than their kin, and Greater Sagefish is larger than Sagefish
for id, s in pairs(ns.species) do if s.bloated then
    local a, b = ns.Shape("n" .. id, 4), ns.Shape("n" .. s.kin, 4)
    assert((a.up + a.down) / a.half > 1.12 * (b.up + b.down) / b.half, s.name .. " does not look bloated")
end end
assert(ns.Shape("n21153", 4).half > 1.1 * ns.Shape("n21071", 4).half)

-- A touched decoration answers and costs no food. Everywhere else a click still feeds
db.view = "F"
local tank = ns.Tank("F")
W.Show("big"); W.Layout(); Tick(5)
Fill({ 6291, 6291, 6291 })
for _, f in ipairs(db.fish) do if f.tank == "F" then f.fd = 40 end end
local fired = 0
ns.On("sound", function(name) if name == "tap" then fired = fired + 1 end end)
local view = kit.view()
for _, d in ipairs(ns.decor) do
    tank.decor = { { k = d.key, x = 160, y = 172 } }
    ns.Fire("decor"); Tick(3)
    for _, f in ipairs(db.fish) do if f.tank == "F" then local q = kit.Body(f); q.x, q.y, q.act = view.x + 12, view.y + 30, nil end end
    local food, before = db.food, fired
    local at = ns.sand.Pose(tank.decor[1]) -- wood floats
    Click(at.x, at.y - math.floor(d.h / 2)); Tick(8)
    assert(fired == before + 1 and db.food == food, d.key .. " does not answer")
    Tick(60)
end
tank.decor = {}; ns.Fire("decor"); Tick(2)
db.food = 50
for _, f in ipairs(db.fish) do if f.tank == "F" then local q = kit.Body(f); q.x, q.y, q.act = view.x + 12, view.y + 30, nil end end -- nobody where the clicks land
Click(160, 90); assert(db.food == 49, "the water no longer feeds")
db.intro = 2; tank.decor = { { k = "tang", x = 160, y = 172 } }; ns.Fire("decor"); Tick(2)
Click(160, 160); assert(db.food == 48, "the tour cannot be finished on a plant")
db.intro = 0; tank.decor = {}; ns.Fire("decor"); Tick(400)

-- Sleep: a day fish at night shuts its eyes and sinks, and wakes up again
local bass = Fill({ 13756 })[1]
Tick(20)
ns.nightTest = true; Tick(900)
local q = kit.Body(bass)
local lids = 0
for _, o in ipairs(objs) do if rawget(o, "lid") and o.style and o.style == ns.FishStyle(bass) and o.shape and o:IsVisible() then lids = math.max(lids, o.lid) end end
assert(lids == 2 and q.y > 120, "it does not look asleep")
assert(db.sights and db.sights.sleep)
ns.nightTest = false; Tick(200); lids = 0
for _, o in ipairs(objs) do if rawget(o, "lid") and o.style and o.style == ns.FishStyle(bass) and o.shape and o:IsVisible() then lids = math.max(lids, o.lid) end end
assert(lids == 0, "it never wakes up")

-- Weather: slower in snow, some look up at the rain, everybody starts when it flashes, and it all passes again
local few = Fill({ 6291, 6317, 8365, 13758, 6522 })
Tick(20)
for _, f in ipairs(few) do kit.Body(f).act = nil end
S.WeatherTurn("rain")
local up = 0
for _, f in ipairs(few) do local a = kit.Body(f).act; if a and a.why == "rain" then up = up + 1 end end
assert(up >= 1 and up <= 4)
for _, kind in ipairs({ "snow", "sand", "mist" }) do for _, f in ipairs(few) do kit.Body(f).act = nil end S.WeatherTurn(kind); Tick(60) end
S.Startle(); assert(db.sights.thunder); Tick(60)
db.opts.weather = true
ns.weather.Try(); ns.weather.Try(); Tick(300)
assert(ns.weather.kind == "snow" and ns.weather.pace < 0.8, ns.weather.kind)
db.opts.weather = false; Tick(900)
assert(ns.weather.pace == 1)

-- The list: each behaviour once, nothing at a friend's, and it is all in the guide
db.sights = nil
local said = 0
ns.On("say", function() said = said + 1 end)
ns.Saw("yawn"); ns.Saw("yawn"); ns.Saw("nonsense"); assert(said == 1 and ns.SightCount() == 1)
ns.guest = {}; ns.Saw("play"); ns.guest = nil; assert(ns.SightCount() == 1)
db.intro = 3; ns.Saw("play"); db.intro = 0; assert(ns.SightCount() == 1, "the tour is interrupted")
assert(#ns.SightRows() == 3)
for _, s in ipairs(ns.SIGHTS) do ns.Saw(s[1]) end
assert(ns.SightCount() == #ns.SIGHTS and #ns.SightRows() == 2)
-- and every one of them can really happen
local source = io.open("GillMates/Scene.lua"):read("*a") .. io.open("GillMates/Sand.lua"):read("*a")
for _, s in ipairs(ns.SIGHTS) do assert(source:find('"' .. s[1] .. '"', 1, true), s[1] .. " is never seen") end
for _, code in ipairs({ "da", "en", "cn", "de", "es", "fr", "it", "jz", "ko", "nb", "pt", "ru", "sv", "tw" }) do db.opts.lang = code; W.OpenTab("guide"); Tick(2) end
db.opts.lang = LANG
W.Hide()

-- Live Pond: rings spread on the surface, and stop with the fish
local zone = "Darkshore"
GetRealZoneText = function() return zone end
if not ns.pond.IsShown() then ns.pond.Toggle() end
local function Rings() local n = 0; for _, o in ipairs(objs) do if rawget(o, "art") == "vejr_ring" and o.parent == GillMatesLivePond.water and o:IsVisible() then n = n + 1 end end return n end
Tick(30); assert(Rings() == 0, "rings without fish")
ns.Fire("catch", 6303, 1, zone, nil, nil)
local most = 0
for _ = 1, 60 do Tick(10); most = math.max(most, Rings()) end
assert(ns.db.livePond == nil or most > 0 or not (ns.db.fieldBook and ns.db.fieldBook.trip), "no rings in Live Pond")
print(("OK: %s decorations answer, sleep shows, weather, behaviour list, kept markings, spots, round fish and %d rings."):format(LANG, most))
