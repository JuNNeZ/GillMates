local load = dofile
function dofile(path)
    if path == 'demo.lua' or path == 'stub.lua' or path == 'bredder.lua' then return load('tests/' .. path) end
    return load(path)
end
LANG, SW, SH = "da", tonumber(arg[1]) or 1920, tonumber(arg[2]) or 1080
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

local function Search(name)
    frame.search:SetText(name)
    frame.search.scr.OnTextChanged(frame.search)
    frame.search.scr.OnEnterPressed(frame.search)
end

local function Card()
    for _, o in ipairs(frame.kids) do
        if o.facts and o:IsShown() then return o end
    end
end

db.seen = log
ns.mega.Population(true, 1, 500)
Search(ns.species[6309].name)
local result = assert(Card())
assert(result.name:GetText() == ns.species[6308].name)
assert(result.facts:GetText():find("Her: 0 fisk · 1,0 % af loggen", 1, true))
assert(not result.follow:IsShown())
assert(Counts() == 10 and db.megaPopulation.percent == 1 and db.fish[1] == live)

ns.mega.Population(true, 100, 500)
Search(ns.species[6309].name)
result = assert(Card())
assert(result.follow:IsShown())
assert(result.facts:GetText():find("Her: 5 fisk", 1, true))

db.fish = {}
db.megaWeek = { { positions = {}, dark = 0, count = 1, day = 20261228,
    fish = { { id = 6309, sk = "nat", stage = 3, x = 0.5, y = 0.5, dir = 1, level = 4 } } } }
ns.mega.Weekly(1)
assert(not Card())
Search(ns.species[6291].name)
assert(not Card() and frame.matches:GetText() == "Ingen fundet")
Search(ns.species[6309].name)
result = assert(Card())
assert(result.name:GetText() == ns.species[6308].name)
assert(result.facts:GetText():find("Fanget i alt: 10", 1, true))
assert(not result.follow:IsShown())
print("OK: species search opens visible and zero-slot catches and reads historical totals for saved views.")

local function ClickOverviewRow(name, text)
    for _, row in ipairs(frame.speciesPanel.list.rows) do
        if row:IsShown() and row.item.title == name then
            assert(row.item.sub:find(text, 1, true))
            row.scr.OnClick(row)
            return
        end
    end
    error("Missing overview row: " .. name)
end

db.fish = { live }
ns.mega.Population(true, 1, 500)
Press("Artsoversigt")
ClickOverviewRow(ns.species[6308].name, "10 fanget · 1,0 % af loggen · 0 her")
assert(Card().name:GetText() == ns.species[6308].name and not Card().follow:IsShown())
ns.mega.Population(true, 100, 500)
ClickOverviewRow(ns.species[6308].name, "10 fanget · 1,0 % af loggen · 5 her")
local highlighted = 0
for _, entry in ipairs(Up("individuals")) do
    local q = Up("swimmers")[entry.index]
    if q.match and q.match:IsShown() then
        assert(entry.group.id == 6308)
        highlighted = highlighted + 1
    end
end
assert(highlighted == 5)
local waterCursor
for i = 1, 20 do
    local key, value = debug.getupvalue(tank.scr.OnClick, i)
    if key == "WaterCursor" then waterCursor = value end
end
CX, CY = frame.speciesPanel:GetCenter()
assert(not assert(waterCursor)())
ns.mega.Weekly(1)
assert(#frame.speciesPanel.list.items == 1)
ClickOverviewRow(ns.species[6308].name, "10 fanget · 1,0 % af loggen · 1 her")
print("OK: overview rows include rare catches, select the right species, highlight its fish and block water input.")

Press("Visning og ugeblik")
local controls = frame.controls
local function Save(name)
    controls.viewInput:SetText(name)
    Press("Gem nuværende")
end
ns.mega.Population(true, 60, 300)
Press("Kun naturfarver")
Save("  |Natur|  ")
ns.mega.Population(false, 32, 99)
Press("Kun naturfarver")
Save("Levende")
assert(#db.megaViews == 2 and db.megaViews[1].name == "Natur")
-- Round-trip the persisted view records as plain SavedVariables data.
local saved = {}
for i, view in ipairs(db.megaViews) do
    local fields = {}
    for _, key in ipairs({ "name", "archive", "percent", "limit", "naturals" }) do
        local value = view[key]
        fields[#fields + 1] = key .. "=" .. (type(value) == "string" and string.format("%q", value) or tostring(value))
    end
    saved[i] = "{" .. table.concat(fields, ",") .. "}"
end
ns.mega.Close(false)
db.megaViews = assert(loadstring("return {" .. table.concat(saved, ",") .. "}"))()
ns.mega.Show()
Press("Visning og ugeblik")
Press("<")
Press("Indlæs")
assert(db.megaPopulation.archive and db.megaPopulation.percent == 60 and db.megaPopulation.limit == 300)
assert(db.opts.naturals and Counts() == 300 and db.seen == log and db.fish[1] == live)
ns.mega.Population(true, 60, 250)
Save("natur")
assert(#db.megaViews == 2 and db.megaViews[1].limit == 250)
assert(db.megaViews[2].name == "Levende")
Press(">")
Press("Indlæs")
assert(not db.megaPopulation.archive and not db.opts.naturals and Counts() == 1)
print("OK: saved views round-trip, apply all four settings and update by name without changing catches or fish.")

ns.mega.Population(true, 100, 500)
local function CheckEffects(enabled)
    assert((db.megaLightEffects == true) == enabled)
    local drawWater = Up("DrawWater")
    for i = 1, 30 do
        local key, pool = debug.getupvalue(drawWater, i)
        if key == "bubbles" then
            assert(#pool == 14 and pool[1]:IsShown() == not enabled)
            return
        end
    end
    error("Missing bubble pool")
end
CheckEffects(false)
Press("Lette effekter")
CheckEffects(true)
Press("Visning og ugeblik")
local function ClickEmptyWater()
    for y = 55, tank:GetHeight() - 90, 30 do
        for x = 20, tank:GetWidth() - 20, 30 do
            CX, CY = tank:GetLeft() + x, tank:GetTop() - y
            if waterCursor() then
                local clear = true
                local fish = Up("swimmers")
                for i = 1, Counts() do
                    local q = fish[i]
                    local dx, dy = (x - q.x) / q.hitX, (y - q.y - q.hitOffset) / q.hitY
                    if dx * dx + dy * dy <= 1 then clear = false; break end
                end
                if clear then tank.scr.OnClick(tank); return end
            end
        end
    end
    error("No open water found for feeding.")
end
ClickEmptyWater()
assert(Up("food"))
local swimmer = Up("swimmers")[1]
local x, y = swimmer.x, swimmer.y
for _ = 1, 12 do tank.scr.OnUpdate(tank, 0.1) end
assert(Counts() == 500 and (swimmer.x ~= x or swimmer.y ~= y))
ns.mega.Close(false)
ns.mega.Show()
CheckEffects(true)
Press("Visning og ugeblik")
Press("Lette effekter")
CheckEffects(false)
print("OK: light effects persist, restore bubbles and retain swimming and feeding at 500 fish.")

Press("Visning og ugeblik")
ns.mega.Population(true, 100, 20)
local function VisibleFood()
    local count = 0
    for _, texture in ipairs(tank.kids) do
        if texture.art == "foder" and texture:IsShown() then count = count + 1 end
    end
    return count
end
ClickEmptyWater()
assert(VisibleFood() == 8)
for _ = 1, 125 do tank.scr.OnUpdate(tank, 0.1) end
assert(not Up("food") and VisibleFood() == 0)
local digger = Up("swimmers")[1]
digger.way, digger.school, digger.pair = "bund", nil, nil
digger.seed = (19 - Up("clock") % 19) % 19
digger.y, digger.digging = Up("bottom") - digger.ry, false
tank.scr.OnUpdate(tank, 0.1)
assert(digger.digging and VisibleFood() == 0, "A bottom fish created food after the player's pellets disappeared.")
ClickEmptyWater()
assert(VisibleFood() == 8)
print("OK: food expires, digging cannot spawn new food, and the next click starts a fresh feed.")

local date
ns.Today = function() return date end
db.megaWeek = {}
ns.mega.Population(true, 100, 500)
local function AdvanceDay(day)
    date = { year = 2027, month = 1, day = day, hour = 8 }
    for _ = 1, 25 do tank.scr.OnUpdate(tank, 0.1) end
end
AdvanceDay(1)
AdvanceDay(2)
assert(#db.megaWeek == 1 and db.megaWeek[1].day == 20270102, "one week has more than one view")
local older = assert(db.megaWeek[1])
assert(older.count == 500 and #older.fish == 350 and older.stats[6308].shown == 5)
local observed = 6289
ns.Catch(observed, 2, "Loch Modan", 3)
ns.Catch(6309, 3, "Loch Modan", 4)
ns.mega.Refresh()
AdvanceDay(4) -- a Monday
assert(#db.megaWeek == 2 and older.stats[6308].caught == 10)
assert(db.megaWeek[1].stats[6308].caught == 13 and db.megaWeek[2] == older)
local function OpenWeekComparison()
    if not controls:IsShown() then Press("Visning og ugeblik") end
    Press("Sammenlign ugeblik")
    return frame.speciesPanel.list.items
end
local function FindRow(rows, text)
    for _, row in ipairs(rows) do
        if (row.title or row.head or row.text or ""):find(text, 1, true) then return row end
    end
end
local comparison = OpenWeekComparison()
local catfish = assert(FindRow(comparison, ns.species[6308].name))
assert(catfish.sub:find("+3 fanget", 1, true) and catfish.sub:find("Ny rekord", 1, true))
assert(FindRow(comparison, ns.species[observed].name).sub:find("Ny art i fangstloggen", 1, true))
older.stats = nil
comparison = OpenWeekComparison()
assert(FindRow(comparison, "Et ældre ugeblik gemte kun et udsnit"))
assert(FindRow(comparison, "Fangsttal og rekorder kan først sammenlignes"))
assert(not FindRow(comparison, ns.species[6308].name))
older.count, older.fish = 1, { { id = 6309 } }
comparison = OpenWeekComparison()
assert(FindRow(comparison, ns.species[6308].name).sub:find("I visningen: 1 til ", 1, true))
assert(not FindRow(comparison, ns.species[6308].name).sub:find("Ny rekord", 1, true))
print("OK: weekly comparison uses exact full-tank counts and dated catch totals, with a legacy sample fallback.")

ns.mega.Close(false)
date.day = 3
local calendar = db.fieldBook.calendar
assert(calendar.days[20270102][6308]["Loch Modan"].n == 3)
assert(calendar.days[20270102][6308]["Loch Modan"].hours[2] == 3)
date.hour = 20
ns.Catch(observed, 4, "The Barrens", 2)
ns.Import({ { 6291, "The Barrens", 10, 0, 0 } })
assert(not calendar.days[20270103][6291])
assert(calendar.days[20270103][observed]["The Barrens"].hours[4] == 4)
assert(ns.window.OpenTab("kalender"))
local calendarRows = ns.pages.kalender
local rows = calendarRows()
assert(FindRow(rows, "01.2027").sub:find("9 fanget", 1, true))
assert(FindRow(rows, "06:00–11:59"))
FindRow(rows, "03.01.2027").click()
assert(FindRow(calendarRows(), ns.species[observed].name .. " · The Barrens"))
FindRow(rows, "01.2027").buttons[3][2]()
for _, o in ipairs(objs) do
    if o.edit and o.ok and o:IsVisible() then
        o.edit:SetText(ns.species[6309].name)
        o.ok.click()
        break
    end
end
rows = calendarRows()
assert(FindRow(rows, "01.2027").sub:find("3 fanget", 1, true))
assert(not FindRow(rows, "03.01.2027"))
date = { year = 2028, month = 1, day = 1, hour = 4 }
ns.Catch(observed, 1, nil, 0)
assert(not calendar.days[20270102] and calendar.days[20280101][observed]["?"].n == 1)
print("OK: calendar records live catches by local day, location, and time; filters variants and excludes historical imports.")
