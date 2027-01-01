-- Pages that explain themselves: the fish card, the fishing book, what bites here, new looks, the empty tank, visits and the album.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
LANG = arg[1] or "en"
SW, SH = tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
dofile("demo.lua")
local global = { Press = Press }
setmetatable(ADV, { __index = function(_, c) return c >= 0x2E80 and 1 or nil end })
Start()
local db, W, S, V, A, J, L = ns.db, ns.window, ns.scene, ns.visit, ns.albumPlus, ns.extras, ns.L
db.intro = 0
local function Button(rows, want) for i, r in ipairs(rows) do for _, b in ipairs(r.buttons or {}) do if b[1] == want then return b, r, i end end end end
local function Press(rows, want) local b = assert(Button(rows, want), want); assert(not (b[3] and b[3].off), want); b[2]() end
local function Head(rows, want) for i, r in ipairs(rows) do if r.head == want then return r, i end end end
local function Tool(want)
    for _, o in ipairs(objs) do if rawget(o, "Set") and type(o.text) == "table" and o:IsVisible() and o.text.text == want then return o end end
end

---------------------------------------------------------------- before the first fish: no row of useless buttons, and what bites here
ZONE = "Darkshore"
W.Show("big"); ns.Fire("size"); Tick(30)
assert(#db.fish == 0)
local visit, hide = L("Besøg", "Visit"), L("Skjul panel", "Hide panel")
assert(Tool(visit) and Tool(hide))
local dig = false
for i = 1, 3 do dig = dig or ns.Jobs()[i].k == "dig" end
for _, t in ipairs({ L("Fodr", "Feed"), L("Flyt pynt", "Arrange") }) do if t == L("Fodr", "Feed") or not dig then assert(not Tool(t), t) else assert(Tool(t), "a job to dig needs " .. t) end end
local VIEWS = { L("Foto", "Photo"), L("Fordybelse", "Immersive"), L("Megaakvarium", "Megaquarium"), "Live Pond", L("Pausefisk", "Screensaver") }
global.Press(L("Vis som", "View as"))
for _, t in ipairs(VIEWS) do assert((Tool(t) ~= nil) == (t == "Live Pond"), t) end
ns.CloseMenu()
local rows = ns.pages.fisk()
local here = L("Det kan du fange i %s", "What you can catch in %s"):format(ns.ZoneLabel("Darkshore"))
local _, at = Head(rows, here)
assert(at, "the empty page does not say what bites here")
assert(#rows[at + 2].cells > 0)
assert(Button(rows, L("Feltguide", "Field guide")))
ZONE = "Nowhere At All"
rows = J.HereRows()
assert(#rows == 2 and rows[2].text and not rows[2].cells, "an unknown zone gets an honest answer")
W.OpenTab("felt"); Tick(5)
rows = ns.pages.felt()
assert(Head(rows, L("Det kan du fange i %s", "What you can catch in %s"):format("Nowhere At All")))
ZONE = "Darkshore"
W.OpenTab("fisk")

---------------------------------------------------------------- the first fish brings the buttons; alone in its water it is offered a name first
assert(GillMates.AddCatch(6289, 1, "Darkshore", 2))
Tick(30)
local f = assert(db.fish[1])
db.view = f.tank; ns.Fire("size"); Tick(30)
for _, t in ipairs({ L("Fodr", "Feed"), L("Flyt pynt", "Arrange"), visit }) do assert(Tool(t), t) end
global.Press(L("Vis som", "View as"))
for _, t in ipairs(VIEWS) do assert(Tool(t), t) end
ns.CloseMenu()
rows = ns.pages.fisk()
local row
for _, r in ipairs(rows) do if r.fish and r.fish[1] == f.id and r.click then row = r end end
assert(row and #row.buttons == 1)
global.Press("···")
for _, t in ipairs({ L("Giv navn", "Name it"), L("Til reserven", "To the reserve"), L("Favorit", "Favourite") }) do assert(Tool(t), t) end
ns.CloseMenu()

---------------------------------------------------------------- what bites here: missing first, caught ones marked
rows = J.HereRows()
local cells = rows[3].cells
local had, seenHad = 0, false
for _, c in ipairs(cells) do
    local id = c.fish[1]
    if db.album[id] then had = had + 1; seenHad = true; assert(not c.fish[3])
    else assert(not seenHad, "a missing species after a caught one"); assert(c.fish[3]) end
end
assert(had >= 1 and had < #cells)
rows = ns.pages.felt()
W.OpenTab("felt"); Tick(5)
assert(Head(ns.pages.felt(), here), "the field guide of your own zone says it on top")
W.OpenTab("fisk")

---------------------------------------------------------------- the card: the main actions right under the portrait, and neighbours
local card = ns.Card(f)
assert(card[2].hero and card[3].buttons[1][1] == L("Giv navn", "Name it"), "the actions are not at the top")
for _, want in ipairs({ L("Giv navn", "Name it"), L("Favorit", "Favourite"), L("Til reserven", "To the reserve") }) do
    local _, _, i = Button(card, want); assert(i == 3, want)
end
assert(Button(card, L("Sæt fri", "Set free")) and Button(card, L("Vis i chat", "Show in chat")))
assert(#card[1].buttons == 1, "nothing to step to with one fish")
local function Copy(id) local n = {}; for k, v in pairs(f) do n[k] = v end; n.u, n.id, n.name = 900000 + #db.fish, id, nil; db.fish[#db.fish + 1] = n; return n end
local g = Copy(6291)
S.Select(f.u); Tick(2)
card = ns.Card(f)
assert(#card[1].buttons == 3)
card[1].buttons[3][2](); Tick(2); assert(W.card == g.u)
card = ns.Card(g); card[1].buttons[2][2](); Tick(2); assert(W.card == f.u)

---------------------------------------------------------------- Skins shows the picker, also from far down the card
db.skins.gul = 1
f.sk = "nat"
S.Select(nil); S.Select(f.u); Tick(5)
local list = W.list
list.at = 1e6; list.Draw()
Press(list.items, L("Skins", "Skins")); Tick(2)
local picker
for _, r in ipairs(list.items) do if r.text == L("Giv fisken et skin, du har fundet. Tallet er prisen i perler. Dens eget skin er altid gratis.", "Give the fish a skin you have found. The number is the price in pearls. Its own skin is always free.") then picker = r end end
assert(picker, "no picker")
assert(picker.y >= list.at - 1 and picker.y < list.at + list.view:GetHeight(), "the picker is out of sight")

---------------------------------------------------------------- hovering names the skin
local function Named() -- the label over the fish that is looked at
    for _, o in ipairs(objs) do if type(o.text) == "string" and o:IsVisible() and o.text:find("|cffa9c4cc", 1, true) and o.text:find(ns.SkinName("gul"), 1, true) then return true end end
end
S.Select(f.u); Tick(3)
assert(not Named())
f.sk = "gul"; Tick(3)
assert(Named(), "the label does not name the skin")

---------------------------------------------------------------- a new look can be put on from the species page
db.free[6289] = 100000
local rank = ns.LookRank(6289)
assert(rank > 0)
A.Open(6289, 1)
assert(A.preview.look == 1, "the look just unlocked is not chosen")
rows = A.SpeciesRows(6289)
local wear = rows[3]
assert(wear.buttons and wear.buttons[1][1]:find(ns.FishName(f), 1, true))
wear.buttons[1][2](); assert(f.look == 1)
rows = A.SpeciesRows(6289); assert(rows[3].buttons[1][3].lit)
rows[3].buttons[1][2](); assert(not f.look, "and off again")
db.free[6303] = 100000
rows = A.SpeciesRows(6303)
assert(rows[3].text and not rows[3].buttons, "no fish to wear it: said, not offered")
A.Close()

---------------------------------------------------------------- the album shows the natural fish, and says where a missing one lives
rows = ns.pages.album()
local mine, missing
for _, r in ipairs(rows) do
    if r.fish and r.fish[1] == 6289 and r.bar then mine = r end
    for _, c in ipairs(r.cells or {}) do if c.fish and c.tip == ns.species[6303].name then missing = c end end
end
assert(mine and mine.fish[2] == ns.Style(6289, "nat"))
assert(missing and missing.tip2:find(ns.WaterName(ns.species[6303].water), 1, true))

---------------------------------------------------------------- letters from bottles are kept
db.eggs.letter, db.eggs.read = nil, nil
assert(#ns.Eggs.ReadLetters() == 0 and not Head(ns.pages.album(), L("Breve fra flasker", "Letters from bottles")))
db.eggs.letter = 2 -- an old save: two bottles opened
db.eggs.read = { [7] = true }
assert(#ns.Eggs.ReadLetters() == 3 and Head(ns.pages.album(), L("Breve fra flasker", "Letters from bottles")))

---------------------------------------------------------------- the collection: album, book and field guide in one row, and every page of the guide in its menu
local all = { L("Feltguide", "Field guide"), L("Fisketure", "Trips"), L("Fangstkalender", "Catch calendar"), L("Udstilling", "Exhibit"), L("Noter", "Notes"),
    L("Fiskerute", "Route"), L("Sammenlign", "Compare"), L("Filtrér fisk", "Fish filters"), L("Fangstdiagnostik", "Catch diagnostics") }
local keys = { "felt", "tur", "kalender", "udstilling", "noter", "rute", "sammenlign", "filtre", "diagnostik" }
for i, page in ipairs(keys) do
    W.OpenTab("album"); Tick(2)
    global.Press(all[1])
    for _, t in ipairs(all) do assert(Tool(t), t) end
    if i > 1 then global.Press(all[i]) else ns.CloseMenu(); W.OpenTab("felt") end
    Tick(2)
    assert(W.tab == page and ns.TabOf(page) == "album", page)
    rows = ns.pages[page]()
    assert(#rows[1].buttons == 3 and rows[1].buttons[3][1] == all[i] and rows[1].buttons[3][3].lit, page)
end
assert(ns.TabOf("guide") == nil and ns.TabOf("besoeg") == "besoeg")
Press(rows, L("Album", "Album")); assert(W.tab == "album")
Press(ns.pages.album(), L("Fiskenes bog", "The Book of Fishes")); assert(ns.book.IsShown()); ns.book.Hide()

---------------------------------------------------------------- visits: one place for sharing, unseen guests counted, delete asks first
assert(db.opts.visits and not db.opts.visitNames and select(2, J.ExhibitShare()) == false, "the defaults moved")
local share = V.Sharing()
Press({ share }, L("Del navne og venner", "Share names and friends")); assert(db.opts.visitNames)
Press({ V.Sharing() }, L("Skjul navne og venner", "Hide names and friends")); assert(not db.opts.visitNames)
assert(Button({ share }, L("Udstilling", "Exhibit")))
Press(ns.Card(f), L("Til udstilling", "Add to exhibit"))
Press({ V.Sharing() }, L("Del udstillingen", "Share the exhibit")); assert(select(2, J.ExhibitShare()))
C_ChatInfo = { SendAddonMessage = function() end, RegisterAddonMessagePrefix = function() end }
C_FriendList = { GetFriendInfo = function() return true end, GetNumFriends = function() return 0 end, GetFriendInfoByIndex = function() end }
W.OpenTab("fisk"); W.Hide()
assert(V.Unseen() == 0)
V.OnMessage("GillMates", "ASK", "WHISPER", "Anna"); Tick(100)
assert(V.Unseen() == 1)
W.Show("big"); Tick(30)
assert(Tool(visit .. " (1)"), "the Visit button does not count the guest")
W.OpenTab("besoeg"); Tick(30)
assert(V.Unseen() == 0 and Tool(visit), "the mark stays after the book was read")
local del, delNow = L("Slet", "Delete"), L("Slet nu?", "Delete now?")
Press(V.BookRows(), del); assert(#db.guests == 1)
Press(V.BookRows(), delNow); assert(#db.guests == 0)

print(("OK: %s card, fishing book, catches here, looks, empty tank, visits and album."):format(LANG))
