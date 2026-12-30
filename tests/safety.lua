-- Nothing gets lost: several copies in a row, undo for layouts, stored pieces and every fish set free, fights, and trophies of the right family.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
LANG = arg[1] or "en"
SW, SH = tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, c) return c >= 0x2E80 and 1 or nil end })
local cards = {} -- the catch card is the only button that lies directly on the screen and starts out without a name
local create = CreateFrame
function CreateFrame(kind, name, parent, ...)
    local f = create(kind, name, parent, ...)
    if kind == "Button" and not name and parent == UIParent then cards[#cards + 1] = f end
    return f
end
Start(true)
local db, W, S, G, K, L = ns.db, ns.window, ns.scene, ns.sand, ns.copy, ns.L
db.intro, db.view = 0, "F"
local tank = ns.Tank("F")
tank.size, tank.bed = 5, nil
tank.decor = { { k = "sten", x = 90, y = 165 }, { k = "kiste", x = 170, y = 165 } }
W.Show("big"); ns.Fire("size"); ns.Fire("decor"); Tick(30)
local function Button(rows, want) for _, r in ipairs(rows) do for _, b in ipairs(r.buttons or {}) do if b[1] == want then return b end end end end

---------------------------------------------------------------- a saved layout can be undone, with its background, sand and current
local other
for _, th in ipairs(ns.themes) do if th.key ~= tank.theme then other = th.key; break end end
db.ownThemes[other] = 1
local first = tank.theme
assert(ns.layouts.Save("F", 1))
assert(ns.UseTheme(other, "F")); tank.flow = 2
for _ = 1, 40 do G.Shape(120, 175, 134, 175, 1.5) end Tick(200); G.Keep()
local bed = assert(tank.bed)
S.edit = true; G.Remember(); tank.decor[1].x = 250; ns.Fire("decor"); S.edit = false
assert(not Button(ns.layouts.Rows("F"), L("Fortryd", "Undo")))
assert(ns.layouts.Apply("F", 1)); Tick(5)
assert(tank.theme == first and tank.decor[1].x == 90 and not tank.bed and G.LayoutUsed())
Button(ns.layouts.Rows("F"), L("Fortryd", "Undo"))[2](); Tick(5)
assert(tank.theme == other and tank.decor[1].x == 250 and tank.bed == bed and tank.flow == 2, "the arrangement is back")
assert(not Button(ns.layouts.Rows("F"), L("Fortryd", "Undo")) and G.Steps() == 1)
assert(G.Undo() and tank.decor[1].x == 90 and G.Steps() == 0, "and so is the step before it")

---------------------------------------------------------------- a piece from storage is a step of its own, and each aquarium has its own steps
db.store.sten = 1
G.Remember(); tank.decor[1].f = true
assert(ns.PlaceDecor("sten", "F") and #tank.decor == 3 and not db.store.sten and G.Steps() == 2)
assert(G.Undo() and #tank.decor == 2 and db.store.sten == 1 and tank.decor[1].f, "only the piece goes back")
db.view = "S"; ns.Fire("size")
local salt = ns.Tank("S")
local pieces = #salt.decor
assert(ns.PlaceDecor("sten", "S") and G.Steps() == 1 and G.Undo() and #salt.decor == pieces and G.Steps() == 0)
G.Remember()
db.view = "F"; ns.Fire("size")
assert(G.Steps() == 1 and G.Undo() and not tank.decor[1].f, "work in the other aquarium is no obstacle")
G.Remember()
W.Hide(); db.view = "S"; db.store.sten = 1
assert(ns.PlaceDecor("sten", "S") and G.Steps() == 1, "an aquarium that is not on screen gets no steps")
db.view = "F"; W.Show("big"); ns.Fire("size")

---------------------------------------------------------------- every fish set free comes back, the last one first
local function Fish(id) local f = { u = 90000 + #db.fish, id = id, sk = "nat", lv = 3, xp = 0, fd = 90, pa = 0, tr = 1 }; db.fish[#db.fish + 1] = f; return f end
local a, b = Fish(6291), Fish(6289)
local count, pearls = #db.fish, db.pearls
local clock, shift = GetTime, 0
GetTime = function() return clock() + shift end
ns.SetFree({ a }); shift = 100; ns.SetFree({ b })
assert(ns.UndoFree() and ns.FishBy(b.u) and not ns.FishBy(a.u) and ns.Freed() == 1)
assert(ns.UndoFree() and ns.FishBy(a.u) and ns.Freed() == 0 and #db.fish == count and db.pearls == pearls)
ns.SetFree({ a }); shift = 350; ns.SetFree({ b }); shift = 450
assert(ns.UndoFree() and ns.FishBy(b.u) and not ns.UndoFree() and not ns.FishBy(a.u), "five minutes each")
GetTime = clock

---------------------------------------------------------------- a fight: the keyboard is let go, and the cards wait
local rows = K.Rows()
Button(rows, L("Brug en kopi", "Use a copy"))[2]()
local edit
for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() then edit = o end end
assert(edit)
db.opts.combat, db.opts.toast, db.opts.calm, db.opts.ticker = true, true, nil, true
local clicked
local function Card(word) ns.Toast({ f = { id = 6291, sk = "nat" }, top = word, click = function() clicked = word end }) end
Card("one"); Tick(5)
local card
for _, c in ipairs(cards) do if c.top and c:IsShown() then card = c end end
assert(card and card.top:GetText() == "one")
Event("PLAYER_REGEN_DISABLED")
assert(not edit:IsVisible(), "the box with the copy keeps the keyboard")
assert(not card:IsShown() and not W.IsShown())
Card("two"); GillMates.AddCatch(6291, 1, "Darkshore", 2); Tick(30)
assert(not card:IsShown() and not clicked, "a card in a fight")
Event("PLAYER_REGEN_ENABLED")
assert(card:IsShown() and card.top:GetText() == "one", "the card that was cut short comes first")
card.scr.OnClick(card); assert(clicked == "one"); Tick(5)
assert(card:IsShown() and card.top:GetText() == "two")
db.opts.combat = nil
Event("PLAYER_REGEN_DISABLED"); assert(card:IsShown(), "only when it is asked for"); Event("PLAYER_REGEN_ENABLED")

---------------------------------------------------------------- weighed trophies belong to the fish they are drawn as
for id, s in pairs(ns.species) do
    if s.trophy then
        local kin = tonumber(ns.looks["n" .. id].kin:match("%d+"))
        local parent = ns.species[kin]
        assert(s.kin == kin and s.own == parent.own, s.name)
        if kin ~= 6289 then -- a large mud snapper has colours of its own and does not swim in a school
            assert(s.way == parent.way, s.name)
            for i = 1, 4 do for j = 1, 3 do assert(s.colors[i][j] == parent.colors[i][j], s.name) end end
        end
        assert(#ns.albumPlus.Where(id) == #ns.albumPlus.Where(kin), s.name)
        for key in pairs(ns.skinBy) do ns.Style(id, key) end
    end
end

---------------------------------------------------------------- several copies in a row
local home = db
local now = 0
local time = GetServerTime
GetServerTime = function() return time() + now end
local function Use(n)
    local copy = assert(K.Load(K.Text()))
    copy.pearls = n
    now = now + 60
    assert(K.Replace(copy)); ns.db = ns.Upgrade(GillMatesDB); K.Tidy()
    return ns.db
end
local function Back()
    now = now + 60
    assert(K.Replace(assert(K.Tidy()).db, true)); ns.db = ns.Upgrade(GillMatesDB); K.Tidy()
    return ns.db
end
-- What the new versions keep goes along, and a damaged daily job is refused
db.jobs = nil; ns.Jobs()[1].goal, db.jobs[1].seen = 2, { [5] = true }
db.eggs.read, tank.full, db.guests = { true }, true, { { n = "Friend", d = 9000, new = true } }
local along = assert(K.Load(K.Text()))
assert(along.jobs[1].goal == 2 and along.jobs[1].seen[5] and along.eggs.read[1] and along.tanks.F.full and along.guests[1].new)
db.jobs[1].goal = "x"; assert(not K.Load(K.Text())); db.jobs[1].goal = nil
local one, two = Use(1), Use(2)
assert(two.before.db == one and two.before.older[1].db == home and not one.before and not home.before, "the first collection waits behind the second")
assert(not K.Text():find("older", 1, true))
assert(Back() == one and Back() == home and #home.fish == count - 1, "home again")
assert(Back() == two and Back() == one and Back() == home, "and nothing disappears on the way")
for i = 3, 9 do Use(i) end
local kept = { ns.db.before.db }
for _, o in ipairs(ns.db.before.older) do kept[#kept + 1] = o.db end
assert(#kept == 3 and kept[1].pearls == 8, #kept)
local found
for _ = 1, 3 do found = found or Back() == home end
assert(found, "the first collection survives many copies")
-- Two weeks for each. One that is older makes room for the next in line
now = now + 13 * 86400
local late = Use(10)
now = now + 2 * 86400
assert(K.Tidy() and late.before.db ~= late and not late.before.older)
now = now + 14 * 86400
assert(not K.Tidy() and late.before == nil)
print(("OK: %s copies in a row, undo for layouts, stored pieces and every fish, fights, and trophies of the right family."):format(LANG))
