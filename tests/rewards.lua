-- Pearls, prizes, skins for sale, the target fish, headings and the daily line.
LANG = arg[1] or "en"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
local chat, show = {}, print
function print(...) chat[#chat + 1] = table.concat({ ... }, " ") end
Start(true) -- with an old log
local db, W, L = ns.db, ns.window, ns.L
db.opts.fanfare = "soft"

-- An old log: a gift once, prizes for what is already collected, and one line in chat a day
assert(db.gift and db.gift >= 60 and db.gift <= 200)
assert(db.prizes.species > 3 and db.prizes.skins > 0 and db.pearls > 40 + db.gift)
local function Lines() local n = 0; for _, t in ipairs(chat) do if t:find(L("Dagens opgaver: ", "Daily jobs: "), 1, true) then n = n + 1 end end return n end
assert(Lines() == 1, "no daily line")
local pearls = db.pearls
assert(ns.CheckPrizes() == 0 and db.pearls == pearls, "a prize was given twice")
Event("PLAYER_LOGIN"); Tick(150)
assert(Lines() == 1 and db.pearls == pearls, "the second login of the day is not quiet")
print = show

-- Every fifth catch brings one pearl, also when they come many at a time
db.netted, db.opts.toast, db.prizes = 0, true, { species = 10, skins = 6, masters = 6, animals = 2 }
local known
for _, f in ipairs(db.fish) do if not ns.species[f.id].trophy then known = f.id end end
pearls = db.pearls
for _, jobs in ipairs({ ns.Jobs() }) do for i = 1, 3 do jobs[i].done = true end jobs.bonus = true end
for _ = 1, 4 do ns.Catch(known, 1, "Darkshore") end
assert(db.pearls == pearls)
ns.Catch(known, 1, "Darkshore")
assert(db.pearls == pearls + 1)
ns.Catch(known, 12, "Darkshore")
assert(db.pearls == pearls + 3 and db.netted == 2)

-- A found skin can be worn for pearls. The fish keeps its own skin, its rank and its place
local fish
for _, f in ipairs(db.fish) do if f.tank and not ns.species[f.id].trophy and not f.sp then fish = fish or f end end
fish.sk, fish.look = "nat", nil
db.skins.fro, db.skins.stj = 1, nil
local price, rank = ns.SkinPrice(fish, "fro"), ns.FishRank(fish)
db.pearls = price - 1
assert(not ns.Dress(fish, "fro") and not fish.wear)
db.pearls = price
assert(not ns.Dress(fish, "stj"), "an unknown skin was sold")
assert(not ns.Dress(fish, "jz"), "a secret skin was sold")
assert(ns.Dress(fish, "fro") and db.pearls == 0)
assert(ns.FishStyle(fish) == ns.Style(fish.id, "fro") and fish.sk == "nat" and ns.FishRank(fish) == rank)
local pack = ns.visit.Pack(fish.tank)
assert(pack:find("F," .. fish.id .. ",fro,", 1, true), "a visitor sees another skin")
assert(ns.Dress(fish, "nat") and not fish.wear and db.pearls == 0, "its own skin is not free")
-- on the card: show, try, pay
db.pearls = price
local function Button(text)
    for _, row in ipairs(ns.Card(fish)) do for _, b in ipairs(row.buttons or {}) do if b[1]:find(text, 1, true) == 1 then return b end end end
end
Button(L("Skins", "Skins"))[2]()
Button(ns.SkinName("fro") .. " · ")[2]()
assert(ns.Card(fish)[2].fish[2] == ns.Style(fish.id, "fro") and db.pearls == price and not fish.wear, "trying costs pearls")
Button(L("Tag %s på for %d perler", "Wear %s for %d pearls"):format(ns.SkinName("fro"), price))[2]()
assert(fish.wear == "fro" and db.pearls == 0)
GillMatesDB = ns.Upgrade(GillMatesDB)
assert(fish.wear == "fro")

-- Headings: target, trophy, new skin and record, each with a sound of its own
local toasts, sounds = {}, {}
ns.Toast = function(e) toasts[#toasts + 1] = e end
ns.On("sound", function(name) sounds[#sounds + 1] = name end)
local function Hear(...) toasts, sounds = {}, {}; ns.Fire("catch", known, 1, "Darkshore", 1, ...); return toasts[1] and toasts[1].top, sounds[1] end
local top, sound = Hear(fish, true, { record = true })
assert(top == L("Ny rekord!", "New record!") and sound == "record")
top, sound = Hear(fish, true, { record = true, skin = true })
assert(top == L("Nyt skin fundet!", "New skin found!") and sound == "skin")
top, sound = Hear(fish, false, { trophy = true, skin = true })
assert(top == L("Et trofæ!", "A trophy!") and sound == "trophy")
ns.SetFishingTarget(known)
toasts = {}
for _ = 1, 3 do ns.Catch(known, 1, "Darkshore") end
local cheers = 0
for _, e in ipairs(toasts) do if e.top == L("Målfisk fanget!", "Target fish caught!") then cheers = cheers + 1 end end
assert(cheers == 1, "the target fish is cheered " .. cheers .. " times")
for _, name in ipairs({ "rekord", "skin", "trofae" }) do for _, kind in ipairs({ "b", "k" }) do for i = 1, 3 do
    assert(io.open("GillMates/Media/Lyd/" .. name .. "_" .. kind .. i .. ".ogg", "rb")):close()
end end end

-- The first look comes early, and a prize is always within sight in the album
assert(ns.Goals(known)[1] == 25)
db.prizes = { species = 0, skins = 0 }
local rows = 0
for _, row in ipairs(ns.pages.album()) do if row.title and row.title:find(tostring(ns.PRIZES.species[1][2]), 1, true) and row.bar then rows = rows + 1 end end
assert(rows >= 1)
local all = 0
for id, s in pairs(ns.species) do if not s.trophy and not s.mystery then all = all + 1 end end
assert(ns.PRIZES.species[#ns.PRIZES.species][1] <= all, "the last prize cannot be reached")
print(("OK: %s old logs, prizes, pearls for catches, skins for pearls, headings, sounds, target fish and the daily line."):format(LANG))
