-- The game in German: zones and waters must find the same Live Pond as in English.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
LANG = "de"
local maps = { [1429] = "Wald von Elwynn", [1422] = "Westliche Pestländer", [1434] = "Schlingendorntal",
    [2548] = "Flusslichtung", [2521] = "Zephrasinsel", [2665] = "Zephrasinsel", [2652] = "Shen'dralas", [2482] = "Berg Hyjal" }
local areas = { [35] = "Beutebucht", [2297] = "Darromersee", [2299] = "Darromersee", [18] = "Kristallsee" }
local spot
dofile("demo.lua")
C_Map.GetMapInfo = function(id) return maps[id] and { name = maps[id] } end
C_Map.GetAreaInfo = function(id) return areas[id] end
function GetSubZoneText() return spot end
Start()
SlashCmdList.GILLMATES("pond")
local room = assert(GillMatesLivePond)
local function Check(zone, place, bag, art, shown)
    ZONE, spot = zone, place
    assert(GillMates.AddCatch(6291, 1, zone, 0.3))
    assert(room.backdrop.file == "Bag_" .. bag .. ".tga", zone .. " got " .. tostring(room.backdrop.file))
    assert(room.location:GetText() == zone .. " · " .. place, room.location:GetText())
    if art then assert(room.spotArt.art == art and room.spotExtra:IsShown(), place) end
end
Check("Schlingendorntal", "Beutebucht", "t_f", "d_anker")
Check("Westliche Pestländer", "Darromersee", "t_p", "d_sten")
Check("Flusslichtung", "Hafen", "sump")
Check("Zephrasinsel", "Valanaar", "lag", "d_lygte")
Check("Berg Hyjal", "Gipfel", "vin")
assert(select(2, ns.Zone("Flusslichtung")) == 2548 and ns.Zone("Berg Hyjal") == "Mount Hyjal")
print("OK: Live Pond recognises zones and known waters when the game is not in English.")
