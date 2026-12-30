-- Everything that helps you along: the tour, Escape, hints, wishes, moods, the field guide, the bags, keys and the wheel.
INTRO, LANG = true, arg[1] or "en"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
local bag
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) assert(kind == "item"); bag = fn end }
Enum = Enum or {}; Enum.TooltipDataType = { Item = "item" }
dofile("demo.lua")
local fight = false
function InCombatLockdown() return fight end
local create = CreateFrame
function CreateFrame(...)
    local f = create(...)
    function f:EnableKeyboard(on) self.keyboard = on end
    function f:SetPropagateKeyboardInput(on) assert(not fight, "protected in combat"); self.propagate = on end
    return f
end
Start()
local db, W, S, L = ns.db, ns.window, ns.scene, ns.L
local function Shows(text) for _, o in ipairs(objs) do if type(o.text) == "string" and o.text:find(text, 1, true) and o:IsVisible() then return o end end end
local function Press(text)
    for _, o in ipairs(objs) do if rawget(o, "Set") and type(o.text) == "table" and o.text.text == text and o:IsVisible() and not o.off then o.scr.OnClick(o); return true end end
end
local function Find(rows, want) for i, row in ipairs(rows) do for _, key in ipairs({ "title", "sub", "text", "head" }) do if row[key] and row[key]:find(want, 1, true) then return row, i end end end end
local said = {}
ns.On("say", function(text) said[#said + 1] = text end)
local function Said(text) for _, t in ipairs(said) do if t == text then return true end end end

-- The line goes in again after the first catch and its card: Live Pond is offered once, and a click opens it
assert(GillMates.AddCatch(6308, 1, "Darkshore", 2)); Tick(500)
Event("UNIT_SPELLCAST_CHANNEL_START", "player", "x", 7620); Tick(3)
local offer = assert(Shows(L("Klik for at åbne det", "Click to open it")), "Live Pond is not offered").parent
assert(Shows(L("Dagens fangster samler sig her", "Today's catches gather here")))
offer.scr.OnClick(offer)
assert(ns.pond.IsShown())
ns.pond.Close(); Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "x", 7620); Tick(400)
Event("UNIT_SPELLCAST_CHANNEL_START", "player", "x", 7620); Tick(3)
assert(not Shows(L("Klik for at åbne det", "Click to open it")), "Live Pond is offered twice")
Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "x", 7620); Tick(400)

-- The tour: tapping moves it on, the plant is a gift that is given once
db.intro = nil; W.Show("big"); ns.Intro.Start(); Tick(3)
assert(db.intro == 1)
while db.intro < 6 do assert(Press(L("Næste", "Next"))) end
assert(Shows(L("Højreklik i vandet for at banke", "Right-click the water to tap")))
Tick(20); S.Tap(160, 90)
assert(db.intro == 7 and db.store.tang == 1, "tapping the glass does not move the tour on")
local decor = #ns.Tank().decor
assert(Press(L("Stil planten op", "Place the plant")))
assert(#ns.Tank().decor == decor + 1 and not db.store.tang and db.intro == 8)
assert(Shows(L("se introen igen", "see this intro again")))
assert(Press(L("Færdig", "Done")) and db.intro == 0)
ns.Intro.Start()
while db.intro > 0 do assert(Press(L("Næste", "Next")) or Press(L("Færdig", "Done"))); assert(db.intro ~= 7, "a second plant") end
assert(not db.store.tang)

-- Escape: arranging, card and species first, then it is the game's again
local win = GillMatesWindow
local function Escape() win.scr.OnKeyDown(win, "ESCAPE") end
S.Select(nil); W.OpenTab("fisk")
assert(not win.keyboard, "Escape is taken without anything to go back from")
S.Select(db.fish[1].u)
assert(win.keyboard and win.propagate and W.card)
win.scr.OnKeyDown(win, "W"); assert(win.propagate)
Escape()
assert(not W.card and W.IsShown() and not win.keyboard)
ns.albumPlus.Open(6308); assert(win.keyboard)
S.edit = true; W.Layout(); Escape()
assert(not S.edit and ns.albumPlus.selected and win.keyboard)
win.scr.OnKeyDown(win, "A"); assert(win.propagate, "a key after Escape is kept from the game")
Escape(); assert(not ns.albumPlus.selected and not win.keyboard)
-- a fight begins with a card open: every key goes to the game
db.opts.combat = false
S.Select(db.fish[1].u); assert(win.keyboard)
Event("PLAYER_REGEN_DISABLED"); fight = true
Tick(30); W.Layout()
assert(not win.keyboard and W.card, "keys are held in a fight")
fight = false; Event("PLAYER_REGEN_ENABLED")
assert(win.keyboard)
Escape(); db.opts.combat = true

-- Dragging a decoration without Arrange explains itself, but not again and again
db.decorHints = nil
for i = 1, #ns.Tank().algae do ns.Tank().algae[i] = 0 end
local d = ns.Tank().decor[#ns.Tank().decor]
d.x, d.y = 160, 170
for _, f in ipairs(ns.InTank(db.view)) do local _, body = S.Debug(); if body[f.u] then body[f.u].x, body[f.u].y = 60, 40 end end
local text = L("Vil du flytte pynten? Tryk på Flyt pynt, og træk den derhen, hvor den skal stå.", "Want to move decorations? Press Arrange and drag them to where they should stand.")
said = {}; Click(160, 165); assert(Said(text), "no hint about Arrange")
said = {}; Click(160, 165); assert(not Said(text), "the hint nags")

-- The card: what the mood is made of, what helps, when it grows and what it wishes
local f = db.fish[1]
f.fd = 40
for _, t in ipairs({ "F", "S" }) do for i = 1, #ns.Tank(t).algae do ns.Tank(t).algae[i] = 0 end end
local parts = ns.MoodParts(f)
local sum = parts[1] + parts[2] + parts[3] + parts[4]
assert(math.abs(sum - ns.Mood(f)) <= 2, sum .. " is not " .. ns.Mood(f))
assert(Find(ns.Card(f), L("Fodr den, så stiger humøret mest.", "Feeding it helps the most.")))
f.lv, f.xp = 5, 0
local hours = ns.HoursToLevel(f)
assert(Find(ns.Card(f), L("Næste niveau om cirka %d timer med det humør, den har nu.", "Next level in about %d hours in its present mood."):format(math.floor(hours + 0.5))))
local wisher
for id, s in pairs(ns.species) do if s.way == "plante" and s.water ~= "S" and not s.trophy then wisher = wisher and math.min(wisher, id) or id end end
if wisher then
    db.view = "F"; ns.Tank("F").decor = {}
    GillMates.AddCatch(wisher, 1, "Darkshore", 1)
    local w = db.fish[#db.fish]
    w.tank = "F"
    assert(ns.WishMet(w) == false)
    local _, at = assert(Find(ns.Card(w), L("En af disse opfylder ønsket.", "Any of these grants the wish.")))
    local cells = ns.Card(w)[at + 1].cells
    assert(#cells > 0)
    db.store[ns.WishDecor(w)[1].key] = 1
    ns.Card(w)[at + 1].cells[1].click()
    assert(ns.WishMet(w), "the shown decoration does not grant the wish")
end

-- The fish that live here are the first thing on their page
local rows = ns.pages.fisk()
local _, here = Find(rows, ns.WaterName("F"))
assert(here == 2, "something stands before the fish")

-- The field guide opens where you stand, and the list is still there
ZONE = "Teldrassil"
W.OpenTab("felt"); assert(Find(ns.pages.felt(), "Teldrassil").buttons, "the field guide does not open here")
assert(ns.extras.OpenZone("Darkshore")); assert(Find(ns.pages.felt(), "Darkshore").buttons)
assert(ns.extras.OpenZone()); assert(not Find(ns.pages.felt(), "Darkshore").buttons, "no list of zones")
ZONE = "Nowhere at all"; W.OpenTab("felt"); assert(not Find(ns.pages.felt(), "Darkshore").buttons)
ZONE = nil

-- Every missing species says where to look, or honestly nothing
local hints, none = 0, 0
for id, s in pairs(ns.species) do if not db.album[id] then
    local where = ns.albumPlus.WhereText(id)
    if where:find("\n", 1, true) then hints = hints + 1 else none = none + 1 end
end end
assert(hints > none, hints .. " hints, " .. none .. " without")

-- The fish in the bags carry a line, everything else is left alone
local lines = {}
local add = GameTooltip.AddLine
GameTooltip.AddLine = function(_, t) lines[#lines + 1] = t end
bag(GameTooltip, { id = 6308 }); assert(#lines == 1 and lines[1]:find("GillMates", 1, true) and lines[1]:find("25", 1, true), lines[1])
bag(GameTooltip, { id = 2589 }); bag({}, { id = 6308 }); bag(GameTooltip, {}); assert(#lines == 1)
db.opts.tooltip = false; bag(GameTooltip, { id = 6308 }); assert(#lines == 1)
GameTooltip.AddLine = add

-- The small window tells how the fish are, the wheel changes the size of both
db.view = "F"; W.Show("small"); Tick(20)
local care = assert(Shows(L("Humør ", "Mood ")), "the small window says nothing about the fish")
local l, t, w, h = rect(win); local x, y, cw, ch = rect(care)
assert(y + ch <= t + h and x >= l)
db.opts.small = 2; S.water.scr.OnMouseWheel(S.water, 1); assert(db.opts.small == 3 and S.k == 3)
for _ = 1, 9 do S.water.scr.OnMouseWheel(S.water, 1) end assert(db.opts.small == 4)
for _ = 1, 9 do S.water.scr.OnMouseWheel(S.water, -1) end assert(db.opts.small == 1)
W.Show("big"); local k = S.k
S.water.scr.OnMouseWheel(S.water, -1); assert(S.k == math.max(2, k - 1))
for _ = 1, 9 do S.water.scr.OnMouseWheel(S.water, 1) end assert(S.k == ns.MaxZoom())

-- The keys have names, and the file that offers them calls what exists
assert(BINDING_HEADER_GILLMATES and BINDING_NAME_GILLMATES_TOGGLE and BINDING_NAME_GILLMATES_POND)
local xml = assert(io.open("GillMates/Bindings.xml")):read("*a")
local n = 0
for call in xml:gmatch("(GillMates_%w+)%(%)") do assert(type(_G[call]) == "function", call); _G[call](); n = n + 1 end
assert(n == 2 and not W.IsShown() and ns.pond.IsShown())

-- All of it fits in every language
W.Show("small")
for _, code in ipairs({ "da", "en", "cn", "de", "es", "fr", "it", "jz", "ko", "nb", "pt", "ru", "sv", "tw" }) do
    db.opts.lang = code; ns.Fire("size"); Tick(12)
    local l, _, w = rect(win)
    local x, _, cw = rect(assert(Shows("%") and care))
    assert(x + care:GetStringWidth() <= l + w + 1, code .. ": the line under the small window is too long")
end
print(("OK: %s tour, Escape, hints, moods, wishes, field guide, missing species, bags, keys and the mouse wheel."):format(LANG))
