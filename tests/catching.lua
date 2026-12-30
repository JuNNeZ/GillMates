-- The first fish and what follows: cards by importance, messages that stay, jobs that can be done, a full sand and a full
-- aquarium, records, old logs, rewards on a card and catches seen over the large views.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
LANG = arg[1] or "en"
SW, SH = tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, c) return c >= 0x2E80 and 1 or nil end })
local create, cards = CreateFrame, {}
function CreateFrame(kind, name, parent, ...)
    local f = create(kind, name, parent, ...)
    if kind == "EditBox" then function f:ClearFocus() end end
    if not name and parent == UIParent then cards[#cards + 1] = f end
    return f
end
local chat, show = {}, print
function print(...) chat[#chat + 1] = table.concat({ ... }, " ") end
Start()
local db, W, S, L = ns.db, ns.window, ns.scene, ns.L
for _, s in ipairs(ns.SIGHTS) do ns.Saw(s[1]) end
db.chest = { day = date("%Y%m%d"), rolls = 60, pearls = 3 } -- and nothing else has anything to say
local function Card() for _, c in ipairs(cards) do if c.top and c:IsShown() then return c end end end
local function Small() for _, c in ipairs(cards) do if c.text and c.box and c:IsShown() and not c.top then return c end end end
local function Shows(text) for _, o in ipairs(objs) do if type(o.text) == "string" and o.text:find(text, 1, true) and o:IsVisible() then return o end end end
local function Close() for _ = 1, 20 do local c = Card(); if not c then return end c.left = 0; Tick(2) end error("the cards never end") end
local explained = 0
ns.On("say", function(text) if text:find(L("Tryk Byt ind på fiskens kort.", "Press Swap in on the fish card."), 1, true) then explained = explained + 1 end end)
local sounds = {}
ns.On("sound", function(name) sounds[#sounds + 1] = name end)

---------------------------------------------------------------- the first catch comes first, the tip after it
local CAT = 6308
Event("UNIT_SPELLCAST_CHANNEL_START", "player", "x", 7620); Tick(3)
assert(not Card() and not db.pondOffer, "a tip before the first fish")
Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "x", 7620)
local said = #chat
GillMates.AddCatch(CAT, 1, "Darkshore", 2); Tick(3)
local card = assert(Card())
assert(card.about == db.fish[1] and card.life >= 15, "the first fish gets a long look")
assert(#chat == said + 1 and chat[#chat]:find(ns.species[CAT].name, 1, true), "and a line in chat")
assert(sounds[#sounds] == "level", "a new species sounds like any other catch")
Event("UNIT_SPELLCAST_CHANNEL_START", "player", "x", 7620); Tick(3)
assert(db.pondOffer and Card().about == db.fish[1], "the tip pushed the first fish out")
Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "x", 7620)
Close()

---------------------------------------------------------------- a full queue never drops the important card
local function Plain(word, prio) ns.Toast({ f = { id = CAT, sk = "nat" }, top = word, prio = prio }) end
Plain("tip", 0); Tick(3)
Plain("a"); Tick(3)
assert(Card().top:GetText() == "a", "a catch comes before a tip")
for _, w in ipairs({ "b", "c", "d", "e", "f" }) do Plain(w) end
Plain("big", 2)
local seen = {}
while Card() do seen[#seen + 1] = Card().top:GetText(); Card().left = 0; Tick(2) end
assert(seen[1] == "a" and seen[2] == "big", table.concat(seen, " "))
for i = 1, 8 do Plain("x" .. i, 2) end
local n = 0
while Card() do n = n + 1; Card().left = 0; Tick(2) end
assert(n == 8, "an important card was dropped")

---------------------------------------------------------------- an important message is not talked over
W.Show("big"); Tick(600)
ns.Say("job done", true)
ns.Say("catch line")
ns.Say("prize", true)
assert(Shows("job done") and not Shows("catch line") and not Shows("prize"))
Tick(190); assert(Shows("prize"), "the second important message")
Tick(190); assert(Shows("catch line"), "what waited is shown after")
Tick(600)
W.Hide(); ns.Say("one", true); ns.Say("two", true); W.Show("big")
assert(Shows("one")); Tick(190); assert(Shows("two"), "unseen messages can all be read")
W.Hide()

---------------------------------------------------------------- jobs that can be done with what there is
local function Draw(day)
    local real = date
    date = function(f, ...) if f == "%Y%m%d" then return day end return real(f, ...) end
    local jobs = ns.Jobs()
    date = real
    return jobs, function() date = function(f, ...) if f == "%Y%m%d" then return day end return real(f, ...) end end, function() date = real end
end
local kept = db.fish
for _, count in ipairs({ 0, 1, 3 }) do
    db.fish = {}
    for i = 1, count do db.fish[i] = { u = 500 + i, id = CAT, sk = "nat", lv = 3, xp = 0, fd = 80, pa = 0, tank = "F" } end
    for day = 1, 40 do
        db.jobs = nil
        local jobs = Draw("3000" .. day)
        for i = 1, 3 do
            local job = assert(jobs[i])
            local goal = job.goal or ns.JOBS[job.j][2]
            if job.k == "feed" then assert(count > 0 and goal <= count * 2) end
            if job.k == "look" then assert(count > 0 and goal == math.min(5, count)) end
            if job.k == "pearl" then assert(goal <= 6 and goal >= 2 and count > 1) end
            if job.k == "scrub" then assert(goal >= 5 and goal <= 15) end
        end
    end
end
-- looking at the same fish twice counts once, and an old job keeps its fixed goal
local look; for i, j in ipairs(ns.JOBS) do if j[1] == "look" then look = i end end
db.jobs = { day = date("%Y%m%d"), { k = "look", j = look, n = 0, goal = 3 }, { k = "feed", j = 2, n = 3 }, { k = "catch", j = 1, n = 0 } }
assert(select(3, ns.JobText(db.jobs[2])) == 12)
for _ = 1, 4 do S.Select(501) end
assert(db.jobs[1].n == 1)
S.Select(502); S.Select(503)
assert(db.jobs[1].done)
S.Select(nil)
db.fish = kept

---------------------------------------------------------------- a full sand is told once for each filling
local told = 0
ns.On("say", function(text) if text:find("15", 1, true) then told = told + 1 end end)
local tank = ns.Tank("F")
tank.pearls = {}
for i = 1, ns.MAX_SAND do tank.pearls[i] = { x = 100, y = 120, g = 160 } end
ns.Pass(1); ns.Pass(1)
assert(told == 1 and tank.full and #tank.pearls == ns.MAX_SAND, told)
tank.pearls = {}; ns.Pass(0.25); assert(not tank.full)

---------------------------------------------------------------- the crab's last step is worth more than the one before
local function Crab(step)
    db.gear.krebs, tank.crab = step, 0
    tank.pearls = {}
    for i = 1, 15 do tank.pearls[i] = { x = 100, y = 120, g = 160 } end
    local before = #tank.pearls
    ns.Pass(0.25)
    return before - #tank.pearls
end
assert(Crab(5) >= 10 and Crab(4) >= 4 and Crab(5) > Crab(4) and Crab(1) <= 1)
db.gear.krebs = nil

---------------------------------------------------------------- records, food that is full, the reserve
db.album, db.seen, db.fish, db.casts = {}, {}, {}, 0
local ODD = 6291
for i = 1, 5 do GillMates.AddCatch(ODD, 1, "Darkshore", i) end
assert(db.seen[ODD].Darkshore[2] == 5, "the log keeps the record")
local grown = 0
for _, f in ipairs(db.fish) do if f.lv >= 6 then grown = grown + 1 end end
assert(grown <= 1, "early records fill the aquarium with grown fish")
local many = #db.fish
GillMates.AddCatch(ODD, 1, "Darkshore", 50)
assert(#db.fish == many + 1 and db.fish[#db.fish].lv == 6, "a record later on still counts")
Close(); W.Show("big"); ns.db.view = "F"; ns.Fire("size"); Tick(600)
db.food = ns.MAX_FOOD
local function Catch(id) sounds = {}; GillMates.AddCatch(id, 1, "Darkshore") end
local more = L(" · +%d foder", " · +%d food"):format(1)
for i = 1, ns.Size("F").fish + 2 do db.fish[#db.fish + 1] = { u = 700 + i, id = ODD, sk = "nat", lv = 3, xp = 0, fd = 80, pa = 0, tank = ns.Room("F") > 0 and "F" or nil } end
while ns.Room("S") > 0 do db.fish[#db.fish + 1] = { u = db.nextFish + 900, id = ODD, sk = "nat", lv = 3, xp = 0, fd = 80, pa = 0, tank = "S" }; db.nextFish = db.nextFish + 1 end
local quiet
for _, k in ipairs(ns.skins) do db.skins[k.key] = 1 end
for _ = 1, 300 do
    local n = #db.fish
    local before = explained
    Catch(ODD)
    assert(not Shows(more), "food that was not added")
    local f = db.fish[#db.fish]
    if before > 0 and #db.fish > n and not f.tank and ns.FishRank(f) < 3 then
        assert(#sounds == 0 and not Card() and explained == before, "an ordinary fish for the reserve has a card or a fanfare")
        quiet = true
        break
    end
    Close()
end
assert(quiet, "a full aquarium is not explained")
Tick(600); db.food = 5; Catch(ODD); Tick(2)
assert(Shows(ns.species[ODD].name .. " +1") and Shows(more), "food that was added is not told")

---------------------------------------------------------------- catches are seen over the large views
W.Immerse(true); Tick(2)
db.album[CAT], db.seen[CAT] = nil, nil
GillMates.AddCatch(CAT, 1, "Darkshore", 1); Tick(2)
local line = assert(Small(), "nothing is told in the immersive view")
assert(line.text:GetText():find(ns.species[CAT].name, 1, true) and not Card())
W.Immerse(false); Tick(300)
ns.mega.Show(); Tick(2)
GillMates.AddCatch(CAT, 1, "Darkshore", 1); Tick(2)
assert(Small(), "nothing is told in the Megaquarium")
ns.mega.Close(false); Tick(300); Close()

---------------------------------------------------------------- a reward is used from its card
local th
for _, t in ipairs(ns.themes) do if t.zone and not db.ownThemes[t.key] then th = t; break end end
db.themeGoals[th.key] = nil
local was = ns.Tank("F").theme
for i = 1, 3 do db.fish[i].z, db.fish[i].tank = th.zone, "F" end
ns.CheckThemes(); Tick(3)
assert(db.ownThemes[th.key] and ns.Tank("F").theme == was)
Card().scr.OnClick(Card())
assert(ns.Tank("F").theme == th.key, "the card does not use the background")
Close()
db.store.tang = 1
local decor, pearls = #ns.Tank(db.view).decor, db.pearls
ns.Fire("reward", "decor", "tang", nil, CAT); Tick(3)
local c = Card()
c.scr.OnClick(c)
assert(#ns.Tank(db.view).decor == decor + 1 and db.pearls == pearls)
Close()
ns.Fire("reward", "decor", "tang", nil, CAT); Tick(3)
Card().scr.OnClick(Card())
assert(#ns.Tank(db.view).decor == decor + 1 and db.pearls == pearls, "a second click buys one")
Close()

---------------------------------------------------------------- an old log gives a fair start, and only the first time
local function Fresh() ns.db = ns.Upgrade(ns.NewDB()); return ns.db end
local ids = {}
for id, s in pairs(ns.species) do if not s.trophy then ids[#ids + 1] = id end end
table.sort(ids)
local rows = {}
for i = 1, 30 do rows[i] = { ids[i], "Darkshore", 100, 0, 0 } end
local old = Fresh()
ns.Import(rows)
assert(old.level > 3 and old.level <= 8 and old.pearls == 40, old.level)
local level, xp = old.level, old.xp
ns.Import(rows)
assert(old.level == level and old.xp == xp, "the level was given twice")
local played = Fresh()
played.casts = 10
ns.Import(rows)
assert(played.level == 1 and played.xp == 0, "an existing collection was touched")

print = show
print(("OK: %s first fish, card ranks, messages, jobs, sand, crab, records, food, reserve, large views, rewards and old logs (%dx%d)."):format(LANG, SW, SH))
