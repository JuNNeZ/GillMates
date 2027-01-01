-- Undo while arranging, sand in layouts and visits, shells, search and order, the new daily jobs, and a copy of the collection.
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
db.intro, db.view = 0, "F"
db.sights = {}
for _, s in ipairs(ns.SIGHTS) do db.sights[s[1]] = 1 end
local said
ns.On("say", function(text) said = text end)
local tank = ns.Tank("F")
tank.size, tank.bed = 5, nil
tank.decor = { { k = "sten", x = 90, y = 165 }, { k = "kiste", x = 170, y = 165 }, { k = "tang", x = 230, y = 165 } }
W.Show("big"); ns.Fire("size"); ns.Fire("decor"); Tick(30)
local function Dig(x) for _ = 1, 40 do G.Shape(x, 175, x + 14, 175, 1.5) end Tick(200) end
local function Row(rows, want) for i, r in ipairs(rows) do for _, b in ipairs(r.buttons or {}) do if b[1] == want then return r, b, i end end end end
local function Drops() local n = {}; for k, v in pairs(db.store) do n[#n + 1] = k .. v end table.sort(n); return table.concat(n, ",") end

---------------------------------------------------------------- one step back
S.edit = true
assert(G.Steps() == 0 and not G.Undo())
local store = Drops()
G.Remember(); local d = tank.decor[1]; d.x = 60; ns.Fire("decor")
G.Remember(); ns.StoreDecor("F", 2); assert(#tank.decor == 2 and Drops() ~= store)
G.Remember(); Dig(120); G.Keep(); assert(tank.bed)
assert(G.Steps() == 3)
assert(G.Undo() and tank.bed == nil and not G.Shaped() and G.Shift(120) == 0, "the sand is back")
assert(G.Undo() and #tank.decor == 3 and tank.decor[2].k == "kiste" and Drops() == store, "the chest is back")
assert(G.Undo() and tank.decor[1].x == 90 and G.Steps() == 0)
G.Remember(); db.pearls, db.store.lygte = 5000, nil; db.level = math.max(db.level, 50)
assert(ns.PlaceDecor("lygte", "F")); assert(G.Steps() == 0 and not G.Undo() and #tank.decor == 4, "nothing that was bought can disappear")
for _ = 1, 30 do G.Remember() end assert(G.Steps() == 20)
while G.Steps() > 0 do G.Undo() end
Tick(60); S.edit = false

local salt = ns.Tank("S")
local existingStones = db.store.sten
db.store.sten = 1
G.Remember()
tank.decor[1].f = true
db.view = "S"; ns.Fire("size")
assert(ns.PlaceDecor("sten", "S") and not db.store.sten)
db.view = "F"; ns.Fire("size")
assert(G.Undo() and not tank.decor[1].f and not db.store.sten and salt.decor[#salt.decor].k == "sten",
    "undoing a flip leaves the other tank's stone in place")

G.Remember()
ns.StoreDecor("F", 1)
db.view = "S"; ns.Fire("size")
assert(ns.PlaceDecor("sten", "S") and not db.store.sten)
db.view = "F"; ns.Fire("size")
assert(G.Steps() == 0 and not G.Undo() and #tank.decor == 3 and not db.store.sten,
    "undo waits while the required stone is in the other tank")
ns.StoreDecor("S", #salt.decor)
assert(G.Undo() and tank.decor[1].k == "sten" and not db.store.sten,
    "undo works once the required stone is back in storage")
ns.StoreDecor("S", #salt.decor)
db.store.sten = existingStones

---------------------------------------------------------------- layouts and visits keep the sand
Dig(120); G.Keep()
tank.decor[1].a, tank.decor[1].up, tank.decor[1].o = -5, 4, "f"
tank.flow = 3
local bed, V, M = tank.bed, ns.visit, ns.layouts
db.layouts = nil
assert(bed and ns.IsBed(bed) and M.Save("F", 1))
local guest = assert(V.Unpack(V.Pack("F"), "Anna"))
assert(ns.IsBed(guest.tank.bed) and #guest.tank.decor == #tank.decor)
for i = 1, 159, 2 do assert(guest.tank.bed:byte(i) == bed:byte(i)) end
local g = guest.tank.decor[1]
assert(g.a == -5 and g.up == 4 and g.o == "f" and not guest.tank.decor[2].o)
for _, bad in ipairs({ "W", "W,abc", "W," .. ("z"):rep(80), "W," .. ("%"):rep(80), "A", "A,99,1,1,f,0", "A,1,x,x,x,x", "A,1,999,-4,q,7" }) do
    local v = assert(V.Unpack("T,1,F,1,soe;D,sten,60,160,0;" .. bad, "Anna"))
    local a = v.tank.decor[1].a
    assert(v.tank.bed == nil and (a == nil or a <= 24) and v.tank.decor[1].up == nil and v.tank.decor[1].o == nil, bad)
end
ns.guest = guest; db.view = "F"; ns.Fire("size"); Tick(60)
assert(G.Shaped() and not (function() G.Remember(); return G.Steps() > 0 end)(), "a guest changes nothing")
assert(g.up == 4 and g.a == -5, "the visit keeps the decoration's support and tilt")
ns.guest = nil; ns.Fire("size"); Tick(5)
assert(tank.bed == bed, "a visit leaves the sand at home alone")
S.edit = true; G.Smooth(); S.edit = false; assert(tank.bed == nil)
assert(M.Rename("F", 1, "Havehaven") and M.Name(db.layouts.F.slots[1], 1):find("Havehaven", 1, true) == 1)
assert(M.Apply("F", 1) and tank.bed == bed and tank.flow == 3 and tank.decor[1].a == -5)
Tick(30); G.Keep(); assert(tank.bed ~= nil, "the sand stays after it was put in")
assert(tank.decor[1].up == 4 and tank.decor[1].a == -5, "the layout keeps the decoration's support and tilt")
db.layouts.F.slots[1].bed = nil -- saved by an older version
local now = tank.bed; assert(M.Apply("F", 1) and tank.bed == now)
W.OpenTab("butik"); Tick(3)

---------------------------------------------------------------- shells
db.shells, db.shellPrize, tank.finds = {}, nil, nil
local pearls = db.pearls
for day = 1, 4000 do
    if G.ShellCount() == #G.SHELLS then break end
    tank.finds = nil; tank.bed = nil; G.Reload(tank); G.Layout(); Tick(8)
    local f = assert(tank.finds)
    for _, i in ipairs({ 1, 3 }) do
        assert(ns.art["skal_" .. f[i].s])
        for _ = 1, 30 do G.Push(f[i].x, f[i].x + 14, 1.5) end
        for y = 130, 180, 4 do if G.Take(f[i].x, y) then break end end
        assert(f[i].got, "a find that cannot be reached")
    end
    db.food = 0
end
assert(G.ShellCount() == #G.SHELLS and db.shellPrize and db.pearls >= pearls + G.SHELL_PEARLS)
db.shells = { kam = 2 }; W.OpenTab("album"); Tick(3)

---------------------------------------------------------------- the daily jobs
local dig, kinds
for i, j in ipairs(ns.JOBS) do if j[1] == "dig" then dig = i elseif j[1] == "kinds" then kinds = i end end
local today = ns.Jobs()
today[1], today[2], today[3], today.bonus, today.kinds = { k = "dig", j = dig, n = 0 }, { k = "kinds", j = kinds, n = 0 }, { k = "catch", j = 1, n = 0 }, nil, nil
ns.Did("dig", 1); assert(today[1].n == 1 and not today[1].done); ns.Did("dig", 1); assert(today[1].done)
for _ = 1, 3 do ns.Catch(6291, 1, "Elwynn Forest", 0.3) end
assert(today[2].n == 1, "the same species counts once")
ns.Catch(6289, 1, "Elwynn Forest", 0.3); ns.Catch(6308, 1, "Elwynn Forest", 0.3); assert(today[2].done)
W.OpenTab("log"); Tick(3)

---------------------------------------------------------------- search and order
db.fish = {}
for i = 1, 14 do db.fish[i] = { u = 500 + i, id = i % 2 == 0 and 6289 or 6291, sk = "nat", lv = i % 10 + 1, xp = 0, fd = i * 6, pa = 0, tank = i < 9 and "F" or nil, tr = 1, name = i == 5 and "Bølle" or i == 6 and "Alma" or nil } end
ns.Fire("fish"); W.OpenTab("fisk"); Tick(3)
local function Titles() local t = {}; for _, r in ipairs(ns.pages.fisk()) do if r.fish and r.click and r.buttons then t[#t + 1] = r.title end end return t end
local all = #Titles()
local order = L("Sjældenhed", "Rarity")
for _, word in ipairs({ L("Navn", "Name"), L("Nyeste", "Newest"), L("Niveau", "Level"), L("Humør", "Mood"), L("Sjældenhed", "Rarity") }) do
    Press(order); assert(ns.MenuShown()); Press(word); Tick(2); order = word
    assert(#Titles() == all, word)
    if word == L("Navn", "Name") then assert(Titles()[1] == "Alma", Titles()[1]) end
end
local field = W.list.Field()
Type("BØLLE"); assert(#Titles() == 1 and Titles()[1] == "Bølle" and field:IsVisible(), "the field stays while you type")
local removed = {}
while #db.fish > 8 do removed[#removed + 1] = table.remove(db.fish) end
ns.Fire("page"); assert(field:IsVisible(), "a search can be cleared after the collection shrinks")
for i = #removed, 1, -1 do db.fish[#db.fish + 1] = removed[i] end
field.clear.scr.OnClick(field.clear); assert(#Titles() == all and field.edit:GetText() == "")
Type("zzz"); assert(#Titles() == 0); field.edit.scr.OnEscapePressed(field.edit); assert(#Titles() == all)
W.OpenTab("log"); Tick(2); assert(not field:IsShown())

---------------------------------------------------------------- many free: asked for apart from the filters, and only then a button
db.fish[9].tank, db.fish[11].tank = nil, nil
W.OpenTab("fisk"); Tick(2)
local dup = #ns.Duplicates()
assert(dup > 0)
local free = dup == 1 and L("Sæt 1 dublet fri", "Set 1 duplicate free") or L("Sæt %d dubletter fri", "Set %d duplicates free"):format(dup)
assert(not Row(ns.pages.fisk(), free))
local before = #db.fish
Press(dup == 1 and L("1 dublet …", "1 duplicate …") or L("%d dubletter …", "%d duplicates …"):format(dup)); assert(#db.fish == before)
Press(L("Fortryd", "Cancel")); assert(not Row(ns.pages.fisk(), free))
Press(dup == 1 and L("1 dublet …", "1 duplicate …") or L("%d dubletter …", "%d duplicates …"):format(dup)); Press(free); assert(#db.fish == before - dup)

---------------------------------------------------------------- Escape closes a menu before anything else, and a click beside it does too
Press(L("Vis som", "View as")); assert(ns.MenuShown() and GillMatesWindow.keyboard)
GillMatesWindow.scr.OnKeyDown(GillMatesWindow, "ESCAPE"); assert(not ns.MenuShown() and W.IsShown())
Press(L("Vis som", "View as")); W.Hide(); assert(not ns.MenuShown()); W.Show("big"); Tick(2); assert(not ns.MenuShown())
W.OpenTab("log"); Tick(2)

---------------------------------------------------------------- a copy
local K = ns.copy
db.time = GetServerTime()
db.auditLargeNumber = 2500000000
local text = assert(K.Text())
local again = assert(K.Load(text))
local function Same(a, b, path)
    assert(type(a) == type(b), path)
    if type(a) ~= "table" then assert(a == b, path) return end
    for k, v in pairs(a) do Same(v, b[k], path .. "." .. tostring(k)) end
    for k in pairs(b) do assert(a[k] ~= nil, path .. "." .. tostring(k)) end
end
Same(db, again, "db")
assert(again.auditLargeNumber == 2500000000)
assert(K.Load("  " .. text:sub(1, 200) .. "\n" .. text:sub(201) .. " "), "line breaks do not matter")
for _, bad in ipairs({ "", "GM1", "GM1::", text:sub(1, -3), text:gsub("7", "8", 1), "hello", (text:gsub("^GM1", "GM9")) }) do assert(not K.Load(bad)) end
local function Forge(data) -- a text that is whole, but does not hold a collection
    local body, a, b = C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(data)), 1, 0
    for i = 1, #body do a = (a + body:byte(i)) % 65521; b = (b + a) % 65521 end
    return ("GM1:%04x%04x:%s"):format(b, a, body)
end
for _, bad in ipairs({ "{}", "{", "n1;", "{s4:fishn1;}", "s99:a", ("{n1;"):rep(200), "{{}n1;}", "}", "q" }) do assert(not K.Load(Forge(bad)), bad) end
local raw = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(text:match("^GM1:%x+:(.+)$")))
local corrupt, changes = raw:gsub("s1:jn%d+;", "s1:jn0;", 1)
assert(changes == 1 and K.Load(Forge(corrupt)) == nil, "a complete copy with an invalid daily job is rejected")
assert(K.Load(Forge("{s1:kn1;s1:kn2;}")) == nil, "duplicate keys are rejected")
for i = 1, 160 do
    local at = math.floor(#text * i / 161) + 1
    local changed = text:sub(at, at) == "a" and "b" or "a"
    assert(not K.Load(text:sub(1, at - 1) .. changed .. text:sub(at + 1)), "changed copy text is rejected")
end
db.before = nil; RELOADED = nil
local oldJob = again.jobs[2]
again.jobs[2] = nil
assert(not K.Replace(again) and not RELOADED and GillMatesDB == db and db.before == nil)
again.jobs[2] = oldJob
local substituted = {
    { key = "prizes", value = {} },
    { key = "fieldBook", value = {} },
    { key = "albumPlus", value = { catches = { [6291] = { zones = 42 } }, milestones = {} } },
    { key = "lost", value = { fish = { { u = 99, id = 6291 } } } },
}
for _, sample in ipairs(substituted) do
    local previous = again[sample.key]
    again[sample.key] = sample.value
    assert(not K.Replace(again) and not RELOADED and GillMatesDB == db, sample.key)
    again[sample.key] = previous
end
assert(K.Replace(again))
assert(RELOADED and GillMatesDB == again and again.before.db == db and db.before == nil)
ns.db = ns.Upgrade(GillMatesDB); K.Tidy(); assert(ns.db.before and #ns.db.fish == #db.fish)
assert(not K.Text():find("before", 1, true) and ns.db.before, "the old one is not copied along")
W.OpenTab("valg"); Tick(2)
local _, old = Row(ns.pages.valg(), L("Fortryd kopien", "Undo the copy")); old[2](); _, old = Row(ns.pages.valg(), L("Sikker? Hent den gamle", "Sure? Bring back the old one")); old[2]()
assert(GillMatesDB == db and db.before.db == again)
ns.db = db
local _, expired = Row(ns.pages.valg(), L("Fortryd kopien", "Undo the copy"))
db.before.at = GetServerTime() - 14 * 86400 - 1
RELOADED = nil
expired[2]()
assert(not RELOADED and db.before == nil and not Row(ns.pages.valg(), L("Fortryd kopien", "Undo the copy")),
    "an open menu cannot restore a copy after it expires")
for _, word in ipairs({ L("Lav en kopi", "Make a copy"), L("Brug en kopi", "Use a copy") }) do local _, b = Row(ns.pages.valg(), word); b[2](); Tick(2) end
K.Hide()
local util = C_EncodingUtil; C_EncodingUtil = nil; assert(#K.Rows() == 0); C_EncodingUtil = util

---------------------------------------------------------------- a damaged save
local broken = ns.NewDB()
broken.tanks.F.bed, broken.tanks.F.flow = "abc", "x"
broken.tanks.F.decor = { { k = "sten", x = "q", y = 9999, a = 0 / 0, up = -3 } }
local keep = ns.db
local fixed = ns.Upgrade(broken).tanks.F; ns.db = keep
assert(fixed.bed == nil and fixed.flow == 1 and fixed.decor[1].x == 160 and fixed.decor[1].y == 178 and fixed.decor[1].a == nil and fixed.decor[1].up == nil)
print(("OK: Arranging, layouts, visits, shells, jobs, search and copy (%s, %dx%d)."):format(LANG, SW, SH))
