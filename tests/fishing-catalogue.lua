local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then
        return originalDofile("tests/" .. path)
    end
    return originalDofile(path)
end
LANG = arg[1] or "en"
dofile("demo.lua")
local spot, instance
function GetSubZoneText() return spot end
function GetInstanceInfo() return nil, nil, nil, nil, nil, nil, nil, instance end
function C_Map.GetAreaInfo(id) if id == 18 then return "Kristallsee" end end
Start()

local function Row(title)
    for _, row in ipairs(ns.pages.felt()) do if row.title == title then return row end end
end

local function OpenWater(place, name)
    assert(ns.extras.OpenZone(place))
    assert(Row(name), name).click()
    assert(Row(place .. " · " .. name), name)
end

local function Catch(id, count, place)
    assert(GillMates.AddCatch(id, count, place or ZONE, 0.3))
end

assert(ns.extras.OpenZone())
assert(Row("City of Dalaran") and Row("Darkspear Islands") and Row("Arathi Basin"))
OpenWater("City of Dalaran", "The Eventide")
local fish = ns.species[6308].name
assert(Row(fish) and not Row(ns.species[8365].name))
assert(Row(fish).sub == ns.L("Dokumenterede fangster", "Recorded catches"))

ns.Import({ { 6308, "City of Dalaran", 4, 0, 0 } })
assert(not ns.db.fieldBook.waterCatches)
assert(Row(fish).sub == ns.L("Dokumenterede fangster", "Recorded catches"))

ZONE, spot, instance = "Dalaran", "The Eventide Fountain", 2959
Catch(6308, 2, "Alterac Mountains")
Catch(6309, 1, "Alterac Mountains")
local own = ns.db.fieldBook.waterCatches["City of Dalaran"]
assert(own["The Eventide"].fish[6308] == 3 and own["The Eventide"].total == 3)
assert(Row(fish).sub:find(ns.Num(3), 1, true))
spot = "The Sewers"
Catch(8365, 1, "Alterac Mountains")
assert(own["The Underbelly"].fish[8365] == 1 and own["The Eventide"].total == 3)
OpenWater("City of Dalaran", "The Underbelly")
assert(Row(ns.species[8365].name).sub:find(ns.Num(1), 1, true))

ZONE, spot, instance = "Elwynn Forest", "Kristallsee", nil
Catch(6291, 2)
local elwynn = ns.db.fieldBook.waterCatches[ZONE]
assert(elwynn["Crystal Lake"].fish[6291] == 2)
spot = "An Uncharted Stream"
Catch(6289, 1)
OpenWater(ZONE, spot)
assert(Row(ns.species[6289].name).sub == ns.L("Dine fangster: %s", "Your catches: %s"):format(ns.Num(1)))
assert(elwynn["an uncharted stream"].total == 1)
Catch(6289, 1, "Darkshore")
assert(not ns.db.fieldBook.waterCatches.Darkshore)
spot = ""
Catch(6289, 1)
assert(elwynn["an uncharted stream"].total == 1)

assert(ns.extras.OpenZone("Darkspear Islands"))
assert(Row(ns.L("Zoneoversigt", "Zone reference")).sub == ns.L("Afventer bekræftelse", "Awaiting confirmation"))
for zoneName, sites in pairs(ns.fishingWaters) do
    if type(sites) == "table" then
        assert(ns.extras.OpenZone(zoneName))
        for _, site in ipairs(sites) do
            for _, item in ipairs(site.fish or {}) do
                assert(type(item) == "string" or ns.species[item], zoneName .. " · " .. site.name .. " · " .. item)
            end
        end
    end
end
print("OK: catalogue navigation, per-water references, live catch counts, trophy groups, locale aliases and zone-only imports.")
