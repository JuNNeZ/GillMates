local load = dofile
function dofile(path)
    if path == 'demo.lua' or path == 'stub.lua' or path == 'bredder.lua' then return load('tests/' .. path) end
    return load(path)
end
LANG, SW, SH = "da", 1920, 1080
dofile("demo.lua")
local create = CreateFrame
function CreateFrame(kind, name, ...)
    local f = create(kind, name, ...)
    if kind == "EditBox" then function f:ClearFocus() end end
    if name == "GillMatesMegaAquarium" then function f:EnableKeyboard() end end
    return f
end
Start()
local db = ns.db
local live = { u = 104, id = 6308, sk = "nat", lv = 6, fd = 80 }
db.fish = { live }
db.seen = {
    [6291] = { Loch = { 990, 0 } },
    [6308] = { Loch = { 5, 0 } },
    [6309] = { Loch = { 3, 0 } },
    [6310] = { Loch = { 2, 0 } },
}
local log = db.seen
ns.mega.Show()
local frame = GillMatesMegaAquarium
local tank
for _, o in ipairs(objs) do
    if o.parent == frame.viewport and o.scr.OnClick and o.scr.OnUpdate then tank = o end
end
local function Up(name)
    for i = 1, 60 do
        local k, v = debug.getupvalue(tank.scr.OnUpdate, i)
        if k == name then return v end
    end
    error(name)
end
local function Counts(kind)
    local total, byId = 0, {}
    for _, e in ipairs(Up("individuals")) do
        local id = kind and e.group.id or e.id
        byId[id] = (byId[id] or 0) + 1
        total = total + 1
    end
    return total, byId
end

ns.mega.Population(true, 100, 500)
local n, bySpecies = Counts(true)
assert(n == 500 and bySpecies[6308] == 5 and bySpecies[6291] == 495)
local _, byVariant = Counts()
assert(byVariant[6308] == 3 and byVariant[6309] == 1 and byVariant[6310] == 1)
local entries = Up("individuals")
local found
for _, e in ipairs(entries) do
    if e.fish == live then found = e end
end
assert(found and not found.archived and found.group.shown == 5)
local choose = Up("swimmers")[found.index]
CX,CY = choose.sprite:GetCenter()
tank.scr.OnClick(tank)
local card
for _, o in ipairs(frame.kids) do
    if o.facts and o:IsShown() then card = o.facts:GetText() end
end
assert(card and card:find("Her: 5 fisk", 1, true) and card:find("1,0 % af loggen", 1, true))
print("OK: 1% of catch history becomes exactly five of 500, variants included.")

ns.mega.Population(true, 20, 500)
n, bySpecies = Counts(true)
assert(n == 200 and bySpecies[6308] == 2 and bySpecies[6291] == 198)
ns.mega.Population(true, 1, 500)
n, bySpecies = Counts(true)
assert(n == 10 and (bySpecies[6308] or 0) == 0)
ns.mega.Population(true, 100, 500)
n, bySpecies = Counts(true)
assert(n == 500 and bySpecies[6308] == 5 and db.seen == log and db.fish[1] == live)

db.seen = { [6291] = { Loch = { 1, 0 } }, [6309] = { Loch = { 2, 0 } } }
ns.mega.Population(true, 100, 500)
n, byVariant = Counts()
assert(n == 3 and byVariant[6291] == 1 and byVariant[6309] == 2)
db.seen = {}
ns.mega.Population(true, 100, 500)
n = Counts()
assert(n == 0)
ns.mega.Population(false)
n, bySpecies = Counts(true)
assert(n == 1 and bySpecies[6308] == 1)
print("OK: configured percentage, rare species rounding, undersized history, empty history and living mode.")
