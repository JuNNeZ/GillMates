-- What a new player meets first: the welcome, the first catches, growing up, a full aquarium, visits and the album.
INTRO, LANG = true, arg[1] or "en"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, code) return code >= 0x2E80 and 1 or nil end }) -- Asian characters are as wide as they are high
local create = CreateFrame
function CreateFrame(kind, name, ...)
    local f = create(kind, name, ...)
    if kind == "EditBox" then function f:ClearFocus() end end
    if name == "GillMatesWindow" then function f:EnableKeyboard(on) self.keyboard = on end end
    return f
end
local chat, show = {}, print
function print(...) chat[#chat + 1] = table.concat({ ... }, " ") end
Start()
print = show
local db, W, S, L = ns.db, ns.window, ns.scene, ns.L
local function Shows(text)
    for _, o in ipairs(objs) do if type(o.text) == "string" and o.text:find(text, 1, true) and o:IsVisible() then return o end end
end
local function Hear() -- everything said until the next call
    local said = {}
    ns.On("say", function(text) said[#said + 1] = text end)
    return function() local all = table.concat(said, "\n"); said = {}; return all end
end
local Said = Hear()
local function PressPrecisely(text)
    for _, o in ipairs(objs) do
        if rawget(o, "Set") and type(o.text) == "table" and o.text.text == text and o:IsVisible() and not o.off then o.scr.OnClick(o); return true end
    end
end

-- One line of welcome in chat, once
assert(#chat >= 1 and table.concat(chat):find("/gillmates", 1, true) and db.welcomed == 1, "a new player is told nothing")

-- The first fish is young, and its card opens it
local CAT = 6308
local function Lucky() -- ordinary catches until one of them lives
    local n = #db.fish
    for _ = 1, 200 do GillMates.AddCatch(CAT, 1, "Darkshore", 1); if #db.fish > n then return db.fish[#db.fish] end end
    error("no ordinary catch ever lives")
end
assert(GillMates.AddCatch(CAT, 1, "Darkshore", 2))
local first = assert(db.fish[1])
assert(first.lv == 1 and ns.Stage(first) == 1 and ns.Growing(first) == 1)
Tick(5)
local hint = assert(Shows(L("Klik for at se fisken", "Click to see the fish")), "the catch card does not say that it can be clicked")
local card = hint.parent
db.opts.panel = false
card.scr.OnClick(card)
assert(W.IsShown() and W.mode == "big" and db.opts.panel and db.view == first.tank, "the card did not open the aquarium")
assert(W.card, "the card did not open the fish")
db.intro = 0

-- Every further catch gets an answer, in the window and outside it
Tick(200) -- a finished job is read first
assert(GillMates.AddCatch(CAT, 1, "Darkshore", 1) and #db.fish == 1)
assert(Shows(ns.species[CAT].name .. " +1"), "a catch that does not stay is silent")
W.Hide()
Tick(300)
assert(GillMates.AddCatch(CAT, 1, "Darkshore", 1) and #db.fish == 1)
assert(Shows(ns.species[CAT].name .. " +1"), "no answer while the window is closed")
Tick(200)
assert(not Shows(ns.species[CAT].name .. " +1"), "the small line stays for ever")
db.opts.ticker = false
GillMates.AddCatch(CAT, 1, "Darkshore", 1)
assert(not Shows(ns.species[CAT].name .. " +1"))
db.opts.ticker = true

-- A beaten record and a trophy arrive grown; a lucky ordinary one is young; an old log keeps its rule
db.seen[CAT].Darkshore[1] = 5 -- beating the weight counts as a record after a few of the species
assert(GillMates.AddCatch(CAT, 1, "Darkshore", 3))
assert(#db.fish == 2 and db.fish[2].lv == 6, "a record should be large")
assert(Lucky().lv == 1, "an ordinary catch should be young")
local trophy
for id, s in pairs(ns.species) do if s.trophy and s.water ~= "S" and (not trophy or id < trophy) then trophy = id end end
GillMates.AddCatch(trophy, 1, "Darkshore")
assert(ns.Stage(db.fish[#db.fish]) >= 3, "a trophy should be large")

-- Messages wait while the window is closed
for _, s in ipairs(ns.SIGHTS) do ns.Saw(s[1]) end
db.chest = { day = date("%Y%m%d"), rolls = 60, pearls = 3 } -- a chest may say something too
W.Show("big"); Tick(1500) -- hear what is already waiting
W.Hide()
ns.Say("one thing"); ns.Say("another thing")
Tick(2000)
W.Show("big")
assert(Shows("one thing") and not Shows("another thing"))
Tick(200)
assert(Shows("another thing"), "the second message was lost")

-- Full fish cost no food, hungry fish do
db.view = "F"; ns.Fire("size"); S.Select(nil)
for _, f in ipairs(db.fish) do f.fd = 100 end
db.food = 10
Said()
S.Feed()
assert(db.food == 10 and Said() ~= "", "full fish still cost food")
for _, f in ipairs(db.fish) do f.fd = 40 end
S.Feed()
assert(db.food == 9)
Tick(400)

-- A double-click keeps the card open, and a later click closes it
local list, body = S.Debug()
local f = list[1]
local function ClickFish() local q = body[f] or body[f.u]; Click(q.x, q.y) end
if body[f] or body[f.u] then
    S.Select(nil); Tick(20)
    ClickFish()
    if W.card then
        local at = W.card
        ClickFish()
        assert(W.card == at, "the second half of a double-click closed the card")
    end
end

-- A full aquarium offers to swap, and never gives up a favourite or a named fish
S.Select(nil)
local size = ns.Size("F").fish
while ns.CountIn("F") < size do
    local e = {}
    for k, v in pairs(db.fish[3]) do e[k] = v end
    e.u, e.tank, e.lv, e.sk, e.w, e.name, e.favorite = db.nextFish, "F", 2, "nat", nil, nil, nil
    db.nextFish = db.nextFish + 1
    db.fish[#db.fish + 1] = e
end
local waiting = Lucky()
assert(not waiting.tank, "the aquarium is not full")
local out = assert(ns.SwapFor("F"))
assert(not out.name and not out.favorite)
S.Select(waiting.u); W.Show("big"); Tick(5)
assert(ns.Swap(waiting, "F") and waiting.tank == "F" and not out.tank and ns.CountIn("F") == size)
local kept = {}
for _, e in ipairs(ns.InTank("F")) do kept[e] = e.favorite; e.favorite = true end
assert(not ns.SwapFor("F") and not ns.Swap(out, "F"))
for e, was in pairs(kept) do e.favorite = was end

-- The pearls the crab takes count for the daily job
local job
ns.On("did", function(kind) if kind == "pearl" then job = true end end)
local source = assert(io.open("GillMates/Regler.lua", "rb")):read("*a")
assert(source:find('ns%.Did%("pearl", 1%)%s+ns%.Fire%("crab"'))

-- Reading is not interrupted by the line going in
db.opts.fishing = true
W.Show("big"); db.opts.panel = true; S.Select(nil)
W.OpenTab("felt")
assert(W.Reading())
ns.Fire("fishing", true); Event("UNIT_SPELLCAST_CHANNEL_START", "player", "x", 7620); Tick(20)
assert(W.mode == "big", "the guide closed while fishing")
Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "x", 7620); Tick(200)
W.OpenTab("fisk"); S.Select(nil)
assert(not W.Reading())
W.OpenTab("album"); assert(W.Reading())

-- Skins explain their odds and the guarantee
assert(ns.OddsText():find("55", 1, true) and ns.OddsText():find(LANG == "da" and "0,8" or "0.8", 1, true))
db.dry = 0; assert(ns.SureIn() == 41)
db.dry = 40; assert(ns.SureIn() == 1)
db.dry = 900; assert(ns.SureIn() == 1)
-- Trophies stand by themselves in the album
local species, trophies = 0, 0
for _, s in pairs(ns.species) do if s.trophy then trophies = trophies + 1 else species = species + 1 end end
local heading
for _, row in ipairs(ns.pages.album()) do if row.head == L("Trofæer, %d af %d", "Trophies, %d of %d"):format(1, trophies) then heading = true end end
assert(heading and species + trophies == 83, "trophies are not counted apart")

-- Visits: who is online, a name box and a switch
local empty = #ns.visit.Online()
assert(empty == 0)
C_FriendList = { GetNumFriends = function() return 3 end, GetFriendInfoByIndex = function(i)
    return ({ { name = "Awake", connected = true }, { name = "Asleep", connected = false }, { name = UnitName("player"), connected = true } })[i] end }
assert(#ns.visit.Online() == 1 and ns.visit.Online()[1][1] == "Awake")
W.OpenTab("besoeg"); Tick(3)
assert(Shows("Awake") and not Shows("Asleep"))
local asked
local ask = ns.visit.Ask
ns.visit.Ask = function(name) asked = name end
assert(PressPrecisely(L("Skriv et navn", "Type a name")))
for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() and o.parent.no then o:SetText("Somebody"); o.scr.OnEnterPressed(o) end end
assert(asked == "Somebody", "typing a name does not ask for a visit")
ns.visit.Ask = ask
-- and the same box still names fish
ns.Fire("rename", first); Tick(2)
for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() and o.parent.no then o:SetText("Finley"); o.scr.OnEnterPressed(o) end end
assert(first.name == "Finley")

-- A visit survives a fish, a skin and a decoration this version does not know, and friends stay friends
db.view = "F"
db.opts.visitNames = true
local pack = ns.visit.Pack("F")
local whole = assert(ns.visit.Unpack(pack, "Friend"))
assert(whole.hidden == 0)
local newer, n = pack:gsub("(F:?)" .. CAT, "%1" .. "999999", 1)
if n == 0 then newer, n = pack:gsub(tostring(CAT), "999999", 1) end
assert(n == 1, pack)
local part = assert(ns.visit.Unpack(newer, "Friend"), "one unknown fish turned the whole visit away")
assert(part.hidden == 1 and #part.fish == #whole.fish - 1)
local names = {}
for _, e in ipairs(whole.fish) do if e.name then names[e.name] = e.id end end
for _, e in ipairs(part.fish) do assert(not e.name or names[e.name] == e.id, "a name moved to another fish") end
assert(not ns.visit.Unpack("nonsense", "Friend"))

-- The weighed trophies stand with the species they are drawn as in Megaquarium
for id, s in pairs(ns.species) do
    if s.trophy and s.name:find("Pound") then
        local drawn = tonumber(ns.looks["n" .. id].kin:match("%d+"))
        assert(ns.species[drawn] and not ns.species[drawn].trophy, s.name)
    end
end

-- The new pages, the numbers on top and the toolbar fit in every language
for _, code in ipairs({ "da", "en", "cn", "de", "es", "fr", "it", "jz", "ko", "nb", "pt", "ru", "sv", "tw" }) do
    db.opts.lang = code
    ns.Fire("size")
    for _, tab in ipairs({ "besoeg", "album", "guide", "felt", "valg" }) do
        if ns.pages[tab] then W.OpenTab(tab); Tick(2) end
    end
    local l, _, w = rect(GillMatesWindow)
    for _, o in ipairs(objs) do
        if rawget(o, "Set") and type(o.text) == "table" and o:IsVisible() then
            local x, _, wide = rect(o)
            assert(x >= l - 1 and x + wide <= l + w + 1, code .. ": button outside the window: " .. tostring(o.text.text))
        end
    end
end
show(("OK: %s welcome, young first fish, clickable card, answers to catches, waiting messages, food, swap, reading while fishing, odds, trophies, visits and 14 languages."):format(LANG))
