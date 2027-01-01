-- Everything answers the hand: the water, finds, the filter, a resting pointer, hints, boxes, the pond and late arrivals.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
LANG = arg[1] or "en"
SW, SH = tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, c) return c >= 0x2E80 and 1 or nil end })
Start(true)
local db, W, S, G, L = ns.db, ns.window, ns.scene, ns.sand, ns.L
local kit = S.kit
db.intro, db.view = 0, "F"
local said = {}
ns.On("say", function(text) said[#said + 1] = text end)
local function Said(text) local n = 0; for _, s in ipairs(said) do if s == text then n = n + 1 end end return n end

local function Fill(ids) -- these kinds, and nobody else, in the first aquarium
    for _, f in ipairs(db.fish) do if f.tank == "F" then f.tank = nil end end
    local out = {}
    for i, id in ipairs(ids) do
        local f = { u = 90000 + #db.fish, id = id, sk = "nat", lv = 8, xp = 0, fd = 99, pa = 0, tank = "F", tr = 1 }
        db.fish[#db.fish + 1] = f
        out[i] = f
    end
    ns.Fire("fish")
    return out
end

---------------------------------------------------------------- a fish caught while the window was closed gets its entrance
local splashed = {}
ns.On("select", function(f, time) if f and time == 6 then splashed[#splashed + 1] = f.u end end)
local function Landed(u, tank) local f = { u = u, id = 6291, sk = "nat", lv = 3, xp = 0, fd = 99, pa = 0, tank = tank, tr = 1 }; db.fish[#db.fish + 1] = f; ns.Fire("catch", f.id, 1, "Darkshore", 0, f, false, {}); return f end
local tank = ns.Tank("F")
tank.size, tank.bed, tank.decor = 5, nil, {}
db.gear.filter = 3
Fill({})
W.Hide()
local early = {}
for i = 1, 5 do early[i] = Landed(70000 + i, "F") end
ns.Import({ { 6291, "Darkshore", 3 } })
W.Show("big"); ns.Fire("size"); ns.Fire("decor"); Go(8)
assert(#splashed == 3 and splashed[1] == 70003 and splashed[3] == 70005, "the newest three, once: " .. #splashed)
W.Hide(); W.Show("big"); Go(4)
assert(#splashed == 3, "not again")

---------------------------------------------------------------- a click in the water always answers
local function Away() local v = kit.view(); for _, f in ipairs(db.fish) do if f.tank == "F" then local q = kit.Body(f); q.x, q.y, q.act = v.x + 30, v.y + 30, nil end end end
local fish = Fill({ 6291, 6289, 6291 })
for _, f in ipairs(fish) do f.fd = 30 end
Tick(5); Away()
S.Select(fish[1].u); Tick(2); Away()
local food = db.food; db.food = 20
Click(200, 90)
assert(db.food == 19 and not W.card, "one click closes the card and feeds")
-- everybody is full: nothing is spent, a ring in the water, some come to look, and it is not said every time
for _, p in ipairs(select(3, S.Debug())) do p.live = false; p:Hide() end
for _, f in ipairs(fish) do f.fd = 100 end
Tick(90); Away()
local full = L("Alle er mætte. Foderet er gemt til senere.", "Everyone is full. The food is saved for later.")
said = {}
local parts, real = 0, kit.Part
Mouse(200, 90); Tick(2)
local function Alive() local n = 0; for _, o in ipairs(objs) do if rawget(o, "life") and o.life > 0 then n = n + 1 end end return n end
local before = Alive()
S.Feed(200, 90)
assert(Alive() > before, "a ripple")
local looking = 0
for _, f in ipairs(fish) do local a = kit.Body(f).act; if a and a.k == "see" and a.x == 200 then looking = looking + 1 end end
assert(looking > 0, "nobody came to look")
S.Feed(200, 90); Click(210, 90)
assert(db.food == 19 and Said(full) == 1, Said(full))
db.food = 20

---------------------------------------------------------------- finds are picked up while arranging, and the filter turns there
local function Find()
    tank.finds = { day = date("%Y%m%d"), { x = 120, deep = 5, k = "perle" }, { x = 200, deep = 5, k = "perle", got = true }, { x = 260, deep = 5, k = "perle", got = true } }
    for _ = 1, 30 do for d = -14, 14 do G.Push(120 + d, 120 + d + (d < 0 and -30 or 30), 1) end end
    Tick(30)
    local f = tank.finds[1]
    for y = 130, 180 do if G.FindAt(f.x, y) then return f, y + 6 end end
    error("the find is not uncovered")
end
S.edit = true
local find, fy = Find()
local pearls = db.pearls
Mouse(find.x - 40, fy); Tick(2)
local water = S.water
water.scr.OnMouseDown(water, "LeftButton"); Tick(1); Mouse(find.x, fy); Tick(3); water.scr.OnMouseUp(water, "LeftButton"); Tick(1)
assert(not find.got and db.pearls == pearls, "a drag must not pick it up")
find, fy = Find()
Click(find.x, fy)
assert(find.got and db.pearls == pearls + 1, "a click picks it up while arranging")
tank.decor = { { k = "sten", x = 200, y = 165 } }; ns.Fire("decor"); Tick(3)
local at = G.Pose(tank.decor[1])
Mouse(at.x, at.y - 10); Tick(2)
water.scr.OnMouseDown(water, "LeftButton"); Tick(1); Mouse(at.x - 40, at.y - 20); Tick(5); water.scr.OnMouseUp(water, "LeftButton"); Tick(60)
assert(math.abs(tank.decor[1].x - 200) > 20, "decorations are still dragged")
tank.decor = {}; ns.Fire("decor"); Tick(3)
local view = kit.view()
local fx, filterY = view.x + 8, view.y + view.h / 3 + 16
assert(G.OnFilter(fx, filterY))
tank.flow = 1
Click(fx, filterY)
assert(tank.flow == 2, "the filter turns while arranging")
S.edit = false

---------------------------------------------------------------- a resting pointer: a name and what a click does
local function Label() return S.label:IsShown() and S.label.text:GetText() or nil end
local function Rest(x, y) Mouse(x, y); Tick(15) end
local function Has(da, en) local t = Label(); return t ~= nil and t:find(L(da, en), 1, true) ~= nil end
Away()
Rest(fx, filterY); assert(Has("klik for at dreje strømmen", "click to turn the current"), tostring(Label()))
tank.decor = { { k = "kiste", x = 160, y = 165 } }; ns.Fire("decor"); Tick(3); Away()
local chest = G.Pose(tank.decor[1])
Rest(chest.x, chest.y - 8); assert(Has("klik for at åbne", "click to open"), tostring(Label()))
W.photo = true; Rest(chest.x, chest.y - 8); assert(not Label(), "nothing in photo mode"); W.photo = false
W.immersive = true; Rest(chest.x, chest.y - 8); assert(not Label(), "nothing in full screen"); W.immersive = false
tank.snails = { { k = "a", x = 60, y = 100 } }
S.Draw(); Tick(5); Away()
local snail = tank.snails[1]
Rest(snail.x, snail.y); assert(Has("klik for at sige hej", "click to say hello"), tostring(Label()))
tank.snails = {}; S.Draw(); Tick(5)
find, fy = Find(); Away()
Rest(find.x, fy); assert(Has("klik for at samle op", "click to pick up"), tostring(Label()))
Rest(250, 60); assert(not Label(), "plain water has no name")
-- the shop says what the filter is for
local shop = false
for _, r in ipairs(ns.pages.butik()) do if r.sub and r.sub:find(L("Giver en strøm, som du drejer ved at klikke på filteret.", "Makes a current that you turn by clicking the filter."), 1, true) then shop = true end end
assert(shop)

---------------------------------------------------------------- a bubble now and then over what is still buried
tank.decor = {}; ns.Fire("decor")
tank.finds = { day = date("%Y%m%d"), { x = 40, deep = 8, k = "perle" }, { x = 150, deep = 8, k = "perle" }, { x = 270, deep = 8, k = "perle" } }
local bubbles, make = 0, G.Bubble
function G.Bubble(x, ...) for _, f in ipairs(tank.finds) do if math.abs(x - f.x) <= 3 then bubbles = bubbles + 1 end end return make(x, ...) end
math.randomseed(11)
Go(60)
assert(bubbles > 0 and bubbles < 40, "a discreet sign: " .. bubbles)
for _, f in ipairs(tank.finds) do f.got = true end
bubbles = 0; Go(60); assert(bubbles == 0, "nothing left, no sign")
G.Bubble = make

---------------------------------------------------------------- dragging in the sand says where the shaping is
local hint = L("Vil du forme sandet? Tryk på Flyt pynt, og træk i sandet.", "Want to shape the sand? Press Arrange and drag in the sand.")
local function Stroke(y)
    Mouse(100, y); Tick(2)
    water.scr.OnMouseDown(water, "LeftButton"); Tick(1); Mouse(140, y); Tick(3); water.scr.OnMouseUp(water, "LeftButton"); Tick(1)
end
for i = 1, #ns.Tank("F").algae do ns.Tank("F").algae[i] = 0 end
said = {}
Stroke(60); assert(Said(hint) == 0, "not up in the water")
Stroke(175); Stroke(175)
assert(Said(hint) == 1, "once: " .. Said(hint))

---------------------------------------------------------------- the small window has no Arrange button, so it says how to get there
local old = L("Vil du flytte pynten? Tryk på Flyt pynt, og træk den derhen, hvor den skal stå.", "Want to move decorations? Press Arrange and drag them to where they should stand.")
local tiny = L("Vil du flytte pynten? Tryk på + for det store vindue, og tryk på Flyt pynt der.", "Want to move decorations? Press + for the large window, then press Arrange there.")
tank.size = 5
W.SetMode("small"); tank.decor = { { k = "sten", x = 160, y = 165 } }; ns.Fire("decor"); Tick(5); Away()
db.decorHints, said = nil, {}
local p = G.Pose(tank.decor[1])
Mouse(p.x, p.y - 8); Tick(2)
water.scr.OnMouseDown(water, "LeftButton"); Tick(1); Mouse(p.x + 30, p.y - 8); Tick(3); water.scr.OnMouseUp(water, "LeftButton"); Tick(1)
assert(Said(tiny) == 1 and Said(old) == 0)
W.SetMode("big"); Tick(3)

---------------------------------------------------------------- arranging: the chosen piece has a name, and Escape lets go of it first
db.opts.panel = true; W.Layout()
tank.decor = { { k = "sten", x = 160, y = 165 } }; ns.Fire("decor"); Tick(3)
local function Button(text) for _, o in ipairs(objs) do if rawget(o, "Set") and type(o.text) == "table" and o:IsVisible() and o.text.text == text then return o end end end
Press(L("Flyt pynt", "Arrange")); Tick(3)
p = G.Pose(tank.decor[1])
Click(p.x, p.y - 8)
assert(S.edit and S.chosen == 1)
Rest(250, 60); assert(Label() == ns.Named(ns.decorBy.sten), "the chosen piece is named: " .. tostring(Label()))
assert(Button(L("Nu: %s", "Now: %s"):format(G.StandName(tank.decor[1]))), "the stance reads as a state")
local function Escape() GillMatesWindow.scr.OnKeyDown(GillMatesWindow, "ESCAPE") end
Escape(); Tick(3); assert(S.edit and not S.chosen and W.IsShown() and not Label(), "first the piece")
Escape(); Tick(3); assert(not S.edit and W.IsShown(), "then arranging")

---------------------------------------------------------------- the behaviour list says who can
db.sights = {}
local eel = Fill({ 6291, 6291, 6291 })[1]
eel.name, eel.tr = "Bob", 1
local lazy = 0
for i, t in ipairs(ns.TRAITS) do if t[1] == "doven" then eel.tr = i; lazy = i end end
local rows = ns.SightRows()
local text = rows[#rows].text
assert(text:find(L("Dine: %s", "Yours: %s"):format("Bob"), 1, true), "your own fish are named")
assert(text:find(L("Fang: %s", "Catch: %s"):sub(1, 4), 1, true), "and the ones to catch")

---------------------------------------------------------------- Live Pond: names under the pointer, a click opens, nothing falls through
ns.pond.Toggle()
local room = assert(GillMatesLivePond)
assert(room.mouse and room.water.mouse, "clicks stay on the pond")
local bob = fish[1]
bob.tank, bob.name = "F", "Pondy"
GillMates.AddCatch(6291, 1, "Darkshore"); Tick(150)
local swimmer
for _, o in ipairs(objs) do if rawget(o, "catch") and o:IsVisible() and o.catch.u and ns.FishBy(o.catch.u) then swimmer = o end end
assert(swimmer, "the swimmer knows its fish")
local function Over() local x, y = rect(room.water); CX, CY = x + swimmer.drawX, SH - (y + swimmer.drawY) end
Over(); Tick(3); Over()
local function PondName() for _, o in ipairs(objs) do if o._kind == "fs" and o:IsVisible() and o.parent.parent == room.water and o.text ~= "" then return o.text end end end
assert(PondName(), "a name under the pointer")
local fighting = true
local combat = InCombatLockdown
InCombatLockdown = function() return fighting end
W.card = nil
Over(); room.water.scr.OnMouseUp(room.water, "LeftButton"); assert(not W.card, "not in a fight")
fighting = false
Over(); room.water.scr.OnMouseUp(room.water, "LeftButton"); Tick(2)
assert(W.card == swimmer.catch.u, "the card of that fish")
InCombatLockdown = combat
ns.pond.Close(); S.Select(nil)

---------------------------------------------------------------- a panel never opens outside the screen, and goes back
db.opts.panel = false; W.Show("big"); W.Layout()
local win = GillMatesWindow
local wide = win:GetWidth()
db.opts.bigAt = { SW - wide, SH - 40 }
W.Hide(); W.Show("big")
local home = win:GetLeft()
db.opts.panel = true; W.Layout()
assert(win:GetLeft() + win:GetWidth() <= SW + 1 and win:GetLeft() < home, "moved in")
db.opts.panel = false; W.Layout()
assert(math.abs(win:GetLeft() - home) <= 1, "and back again")
db.opts.panel = true; W.Layout()

---------------------------------------------------------------- the copy box holds its text at every size
for _, size in ipairs({ 1, 3 }) do
    db.opts.text = size > 1 and size or nil
    ns.textNow, ns.unit = size, size == 1 and 1 or 1.38
    local r = ns.copy.Rows()[1]
    r.buttons[1][2](); Tick(2)
    local edit
    for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() then edit = o end end
    local box = edit.parent
    local label
    for _, o in ipairs(box.kids) do if o._kind == "fs" and o.text ~= "" then label = o end end
    local _, ly, _, lh = rect(label)
    local _, ey = rect(edit)
    local _, by, _, bh = rect(box)
    assert(ly + lh <= ey + 0.5 and ey < by + bh, "the text runs over the field at size " .. size)
    ns.copy.Hide()
end
db.opts.text, ns.textNow, ns.unit = nil, 1, math.max(1, SH / 1080)

---------------------------------------------------------------- a small screen may have larger text when it fits
local real = GetPhysicalScreenSize
for _, screen in ipairs({ { 1366, 768, true }, { 1024, 768, false }, { 1280, 720, false }, { 1920, 1080, true } }) do
    GetPhysicalScreenSize = function() return screen[1], screen[2] end
    db.opts.text = 2
    W.Start()
    assert(W.TextRoom() == screen[3], screen[1] .. "x" .. screen[2])
    assert((ns.unit >= 1.18 * math.max(1, screen[2] / 1080)) == screen[3])
    assert(560 * ns.unit <= screen[2] and 920 * ns.unit <= screen[1] or not screen[3])
end
GetPhysicalScreenSize = real
db.opts.text = nil
W.Start()

---------------------------------------------------------------- a visit ends with the window
ns.guest = { marks = {}, name = "Ven", fish = {}, tank = { size = 1, theme = "soe", decor = {}, pearls = {}, algae = {}, snails = {}, growth = 0 } }
for i = 1, ns.COLS * ns.ROWS do ns.guest.tank.algae[i] = 0 end
ns.Fire("size"); Tick(3)
W.Hide()
assert(not ns.guest, "the visit is over")
W.Show("big"); Tick(3)
---------------------------------------------------------------- while you arrange, a message lies neither on the water nor on the buttons
do
    local W, S, db = ns.window, ns.scene, ns.db
    W.Show("big"); Tick(1)
    for zoom = 2, 6 do
        for _, panel in ipairs({ true, false }) do
            db.opts.zoom, db.opts.panel = zoom, panel
            S.edit = false; W.Layout()
            S.edit = true; ns.Fire("chosen"); ns.Fire("say", "A message while arranging " .. zoom .. tostring(panel)); Tick(20); ns.window.Strip()
            local text
            for _, o in ipairs(objs) do if o._kind == "fs" and o:IsVisible() and o.text:find("while arranging", 1, true) then text = o end end
            if text then
                local x, y, w, h = rect(text.parent)
                local a, b, c, d = rect(S.water)
                assert(y >= b + d or y + h <= b or x >= a + c, "the message lies on the water at zoom " .. zoom)
            end
            seenStrip = seenStrip or text ~= nil
        end
    end
    assert(seenStrip)
    S.edit = false; ns.Fire("chosen")
end
print(("OK: %s the water and the things in it answer, hints, boxes, the pond and late arrivals."):format(LANG))
