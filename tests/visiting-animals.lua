-- 1.17.5: visiting animals, wish bubbles, long-term goals, and fish that look like their name.
LANG, SW, SH = arg[1] or "en", tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, code) return code >= 0x2E80 and 1 or nil end })
Start(true)
local db, W, S, G, L = ns.db, ns.window, ns.scene, ns.animals, ns.L
db.sights = {}
for _, s in ipairs(ns.SIGHTS) do db.sights[s[1]] = 1 end
local said = {}
ns.On("say", function(text) said[#said + 1] = text end)
local function Said(text) for _, t in ipairs(said) do if t:find(text, 1, true) then return true end end end
local function Row(rows, want) for _, r in ipairs(rows) do for _, k in ipairs({ "title", "sub", "text", "head" }) do if r[k] and r[k]:find(want, 1, true) then return r end end end end
local function Shown(prefix) for _, o in ipairs(objs) do if type(rawget(o, "art")) == "string" and o.art:find("^" .. prefix) and o:IsVisible() then return o end end end
db.intro = 0
W.Show("big"); Tick(20)

---------------------------------------------------------------- the pictures are there, and inside the sheet
local n = 0
for name, a in pairs(ns.art) do if name:find("^g_") or name:find("^oe_") then n = n + 1; assert(a[1] + a[3] <= 512 and a[2] + a[4] <= 512, name) end end
assert(n == 2 * #ns.ANIMALS + 5, n)

---------------------------------------------------------------- what calls each animal, and nothing else does
local calls = {
    froe = { "F", { "tang", "tang", "rod" }, false }, skildpadde = { "F", { "drivtoemmer" }, false }, salamander = { "F", { "sten" }, true },
    soehest = { "S", { "tang", "rod", "koral" }, false }, blaeksprutte = { "S", { "kiste" }, false }, vandmand = { "S", { "lygte" }, true },
}
for _, a in ipairs(ns.ANIMALS) do
    local c, t = calls[a[1]], ns.Tank(a[4])
    assert(c[1] == a[4])
    ns.nightTest = c[3]
    for i = 1, #t.algae do t.algae[i] = 0 end
    t.decor = {}; assert(not a[6](a[4]), a[1] .. " comes to an empty aquarium")
    for i, k in ipairs(c[2]) do t.decor[i] = { k = k, x = 60 + i * 50, y = 165 } end
    assert(a[6](a[4]), a[1] .. " never comes")
    if c[3] then ns.nightTest = false; assert(not a[6](a[4]), a[1] .. " comes by day") end
end

---------------------------------------------------------------- each of them swims all the way across, once in the album, with pearls the first time
db.animals = nil
for _, a in ipairs(ns.ANIMALS) do
    db.view = a[4]; ns.Fire("size"); Tick(2)
    said = {}
    local pearls, prizes = db.pearls, 0
    local x0, met
    G.Call(a[1])
    for i = 1, 4000 do
        Tick(1)
        local pic = Shown("g_" .. a[1])
        if pic then met = true; x0 = x0 or pic.sceneX elseif met then break end
        assert(i < 4000, a[1] .. " never leaves")
    end
    assert(met and db.animals[a[1]] == 1, a[1])
    assert(db.pearls >= pearls + G.PEARLS and Said(G.Name(a)), a[1])
    G.Call(a[1]); for i = 1, 3000 do Tick(1) if db.animals[a[1]] == 2 then break end end
    assert(db.animals[a[1]] == 2)
    ns.Fire("size"); assert(not Shown("g_"), "still there after the aquarium was drawn again")
end
assert(G.Count() == 6 and db.prizes.animals == 2, "the goals for animals")
assert(Row(ns.pages.album(), L("Dyr på besøg, %d af %d", "Visiting animals, %d of %d"):format(6, 6)))
assert(ns.copy.Load(ns.copy.Text()).animals.froe == 2, "the copy forgets the animals")

-- They come by themselves, but not to somebody who arranges, and not at a friend's
db.view = "F"; ns.Tank("F").decor = { { k = "drivtoemmer", x = 160, y = 165 } }; ns.nightTest = false; ns.Fire("size")
local before = db.animals.skildpadde
S.edit = true; Tick(30 * 700); assert(db.animals.skildpadde == before); S.edit = false
for _ = 1, 30 * 1500 do Tick(1); if db.animals.skildpadde > before then break end end
assert(db.animals.skildpadde == before + 1, "nobody came")
-- a click says hello and does not reach the fish behind
local pic = assert(Shown("g_skildpadde"))
assert(G.Under(pic.sceneX + 10, pic.sceneY + 10) and G.Click(pic.sceneX + 10, pic.sceneY + 10) and not G.Click(-50, -50))
assert(select(2, G.Thing(pic.sceneX + 10, pic.sceneY + 10)))
ns.Fire("size")

---------------------------------------------------------------- wishes
local wisher
for _, f in ipairs(db.fish) do if f.tank == "F" and ns.Way(f) ~= "hule" and ns.Way(f) ~= "sten" then f.tank = nil end end
for _, f in ipairs(db.fish) do if ns.Way(f) == "sten" and ns.Fits(f, "F") then wisher = f; break end end
if not wisher then for _, f in ipairs(db.fish) do if ns.Fits(f, "F") then wisher = f; f.id = 6360; break end end end
wisher.tank = "F"
ns.Tank("F").decor = {}; ns.Fire("fish"); ns.Fire("size"); Tick(5)
assert(ns.WishMet(wisher) == false)
assert(Row(ns.pages.fisk(), L("har et ønske", "has a wish")), "the list does not show the wish")
local function Wait(ticks) for _ = 1, ticks do Tick(1); if Shown("oe_boble") then return true end end return false end
db.opts.wishes = false; assert(not Wait(30 * 90), "bubbles though they are turned off")
db.opts.wishes = true; assert(Wait(30 * 240), "no wish bubble")
assert(Shown("oe_hule"), "the wrong sign")
Tick(20); local b = Shown("oe_boble")
assert(G.Click(b.sceneX + 8, b.sceneY + 8) and not Shown("oe_"), "a click on the bubble")
S.Select(nil); G.Wish(wisher); Tick(5); assert(Shown("oe_boble")); Tick(30 * 8); assert(not Shown("oe_boble"), "it stays")
G.Wish(wisher); Tick(5); W.Hide(); W.Show("big"); Tick(2)
said = {}
table.insert(ns.Tank("F").decor, { k = "sten", x = 160, y = 165 }); ns.Fire("decor", true); Tick(3)
assert(Said(L("Ønske opfyldt: %s.", "Wish granted: %s."):format(ns.FishName(wisher))) and not Shown("oe_boble"), "no thanks")
said = {}; ns.Tank("F").decor = {}; ns.Fire("decor", true); table.insert(ns.Tank("F").decor, { k = "sten", x = 160, y = 165 }); ns.Fire("decor", true)
assert(#said == 0, "thanked twice")

---------------------------------------------------------------- goals that go on
db.casts = 2 * ns.CATCH_GOAL - 1
said = {}
local pearls = db.pearls
local known = 6303
ns.Catch(known, 1, "Darkshore")
assert(db.casts == 2 * ns.CATCH_GOAL and db.pearls >= pearls + ns.CATCH_PRIZE and Said("+" .. ns.CATCH_PRIZE))
said = {}; ns.Catch(known, 1, "Darkshore"); assert(not Said("+" .. ns.CATCH_PRIZE), "paid twice")
assert(Row(ns.pages.album(), ns.Num(3 * ns.CATCH_GOAL)))
db.prizes = { species = 8, skins = 6 }; db.free[known] = 1000 -- a save from before, with one Master
assert(ns.LookRank(known) == 3); ns.CheckPrizes(); assert(db.prizes.masters >= 1)
local all = 0
for _, s in pairs(ns.species) do if not s.trophy and not s.mystery then all = all + 1 end end
for _, kind in ipairs({ "species", "masters" }) do assert(ns.PRIZES[kind][#ns.PRIZES[kind]][1] == all, kind .. " does not end with the last species: " .. all) end
assert(ns.copy.Load(ns.copy.Text()), "the copy cannot be read")
print(("OK: %s visiting animals, wish bubbles, thanks and goals that go on."):format(LANG))
