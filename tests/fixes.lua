-- Small things that used to go wrong: favourites, names, words for rarity, fights, a lost window and a new screen.
INTRO, LANG = nil, arg[1] or "en"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
local create = CreateFrame
function CreateFrame(kind, name, ...)
    local f = create(kind, name, ...)
    if kind == "EditBox" then f.cleared = 0; function f:ClearFocus() self.cleared = self.cleared + 1 end end
    if name == "GillMatesWindow" or name == "GillMatesMegaAquarium" then function f:EnableKeyboard(on) self.keyboard = on end end
    function f:SetScale(s) self.scale = s end
    return f
end
Start()
local db, W, S, L = ns.db, ns.window, ns.scene, ns.L
local function Rows(rows, want)
    for _, row in ipairs(rows) do for _, key in ipairs({ "title", "sub", "text", "head" }) do
        if row[key] and row[key]:find(want, 1, true) then return row end
    end end
end
local function Button(rows, text)
    for _, row in ipairs(rows) do for _, b in ipairs(row.buttons or {}) do if b[1] == text then return b end end end
end
assert(GillMates.AddCatch(6308, 1, "Darkshore", 2) and GillMates.AddCatch(6289, 1, "Darkshore", 2))
local a, b = db.fish[1], db.fish[2]
W.Show("big")

-- A favourite is never set free, not even from a list
a.favorite = true
ns.SetFree({ a })
assert(#db.fish == 2 and db.fish[1] == a, "a favourite was set free")
assert(Button(ns.Card(a), L("Sæt fri", "Set free"))[3].off)
a.favorite = nil
assert(not (Button(ns.Card(a), L("Sæt fri", "Set free"))[3] or {}).off)

-- The species stays visible when the fish has a name, and rarity is written out
a.name, a.sk = "Finley", "fro"
assert(ns.Species(a) == ns.species[6308].name and not ns.Species(b))
local row = assert(Rows(ns.pages.fisk(), "Finley"))
assert(row.sub:find(ns.species[6308].name, 1, true) and row.sub:find(ns.RarityName(ns.FishRank(a)), 1, true))
assert(Rows(ns.pages.album(), ns.RarityName(1)), "the album only shows rarity as a colour")

-- Natural colours: the card shows the real dress and says why the aquarium does not
db.opts.naturals = true
local card = ns.Card(a)
assert(card[2].fish[2] == ns.FishStyle(a, true) and card[2].fish[2] ~= ns.FishStyle(a))
Button(card, L("Vis skins", "Show skins"))[2]()
assert(not db.opts.naturals and ns.FishStyle(a) == ns.FishStyle(a, true))

-- The box for a name closes when another fish is picked
S.Select(a.u); ns.Fire("rename", a)
local box
for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() then box = o end end
assert(box)
S.Select(b.u)
assert(not box:IsVisible(), "the name would go to the wrong fish")

-- Live Pond makes room for a fight, comes back, and Escape knows it
ns.pond.Toggle()
local known
for _, name in ipairs(UISpecialFrames) do known = known or name == "GillMatesLivePond" end
assert(known and ns.pond.IsShown())
Event("PLAYER_REGEN_DISABLED")
assert(not ns.pond.IsShown() and not W.IsShown())
Event("PLAYER_REGEN_ENABLED")
assert(ns.pond.IsShown() and W.IsShown())
ns.pond.Close()

-- Wherever the window was left, its top bar can be reached
local function Bar()
    local x, y = rect(GillMatesWindow)
    local head = GillMatesWindow.kids[1]
    for _, o in ipairs(GillMatesWindow.kids) do if o.title and o.shut then head = o end end
    local _, _, w = rect(head)
    return x, y, w
end
for _, at in ipairs({ { -5000, -5000 }, { 9000, 9000 }, { -2000, 500 }, { 5000, 20 } }) do
    db.opts.bigAt = at
    W.Hide(); W.Show("big")
    local x, y, w = Bar()
    assert(x + w >= 100 and x <= SW - 100 and y >= 0 and y <= SH - 30, ("lost at %d, %d"):format(x, y))
end

-- A new resolution: the scale follows, and the window is still inside
for _, screen in ipairs({ { 1280, 720 }, { 3840, 2160 }, { 1920, 1080 } }) do
    SW, SH = screen[1], screen[2]
    Event("DISPLAY_SIZE_CHANGED")
    local s = GillMatesWindow.scale
    local x, y, w = Bar()
    local real = SH / 768 * s -- screen pixels for one of the window's own
    assert(math.abs(real - math.max(1, SH / 1080)) < 0.001, SH .. ": " .. real)
    assert(x + w >= 100 and x <= SW / real - 100)
end

-- Places without a theme give their own decoration, not always the stone arch
local function Pass(zone)
    for i, id in ipairs({ 6289, 6308, 6291 }) do db.seen[id] = db.seen[id] or {}; db.seen[id][zone] = { 5, 1 } end
    local before = {}
    for k, v in pairs(db.store) do before[k] = v end
    assert(ns.extras.Claim(zone), zone)
    for k, v in pairs(db.store) do if v ~= (before[k] or 0) then return k end end
end
assert(Pass("Riverglades") == "vrag" and Pass("Zephras Isle") == "koral" and Pass("Darkshore") == "s_i")
assert(not db.souvenirs.s_i and ns.OwnsDecor("s_i"))

-- A click in the Megaquarium gives the keys back to the game
ns.mega.Show()
local search = GillMatesMegaAquarium.search
local before = search.cleared
for _, o in ipairs(objs) do if o.scr.OnClick and o:IsVisible() and not rawget(o, "Set") and o.objectType == "Button" then CX, CY = SW / 2, SH / 2; o.scr.OnClick(o, "LeftButton") end end
assert(search.cleared > before, "the search box keeps the keyboard")
print("OK: favourites, names, rarity, naturals, naming, fights, lost window, new screen, passport and search.")
