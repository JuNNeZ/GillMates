local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then
        return originalDofile("tests/" .. path)
    end
    return originalDofile(path)
end
LANG = arg[1] or "en"
dofile("demo.lua")
local saved = arg[2] == "saved"
if saved then
    GillMatesDB = ns.NewDB()
    GillMatesDB.livePondPosition = { x = 70, y = 650 }
    GillMatesDB.livePond = { species = { [6291] = true, [6289] = true, [6308] = true }, unlocked = true,
        trip = { character = ns.catch.CharKey(), started = GetServerTime(), count = 9, zone = "Darkshore",
            recent = { { id = 6291, sk = "nat", stage = 3 } } } }
    GillMatesDB.store.lygte = 1
end
Start()

local db = ns.db
local command = assert(SlashCmdList.GILLMATES)
command("pond")
local room = assert(GillMatesLivePond)
local function TripText(count)
    return ns.L("Fanget på turen: %s", "Trip catches: %s"):format(ns.Num(count))
end
assert(room:IsShown() and not ns.window.IsShown())
if saved then
    assert(room:GetLeft() == 70 and room:GetTop() == 650)
    assert(room.backdrop.file == "Bag_t_i.tga" and not room.rewardArt:IsShown() and db.store.lygte == 1)
    assert(room.count:GetText() == TripText(9))
    assert(db.livePond.trip.recent[1].id == 6291)
    assert(GillMates.AddCatch(6291, 1, "Elwynn Forest", 0.3))
    assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_lygte" and db.store.lygte == 1)
    print("OK: a saved 1.1 pond restores its catches and position, and keeps its Elwynn lantern without awarding it again.")
    return
end
assert(room.count:GetText() == TripText(0))
assert(not room.rewardArt:IsShown())
local priorLanterns = db.store.lygte or 0

local function Catch(id, count, place)
    assert(GillMates.AddCatch(id, count, place or "Elwynn Forest", 0.3))
end

local function FishInPond()
    local shown = {}
    for _, fish in ipairs(room.water.kids) do
        if fish:IsShown() and fish.shape then shown[#shown + 1] = fish end
    end
    return shown
end

ns.Import({ { 6358, "Darkshore", 4, 0, 0 } })
assert(not db.livePond and #FishInPond() == 0)
Catch(6308, 1)
local first = assert(FishInPond()[1])
local entry = first.drawX
assert(entry < 0 and room.count:GetText() == TripText(1))
Tick(24)
assert(first.drawX > entry and room.location:GetText() == "Elwynn Forest")
local originalCatch = first.catch
local swimmingAge = first.age
Catch(6309, 2)
assert(first.catch == originalCatch and first.age == swimmingAge)
assert(room.count:GetText() == TripText(3))
assert(not room.rewardArt:IsShown() and (db.store.lygte or 0) == priorLanterns)
Catch(6291, 1)
assert(not room.rewardArt:IsShown())
Catch(6289, 1)
assert(db.livePond.unlocked and room.rewardArt:IsShown() and db.store.lygte == priorLanterns + 1)
Catch(6289, 1)
assert(db.store.lygte == priorLanterns + 1)

command("pond")
assert(not room:IsShown())
Catch(6291, 24)
assert(db.livePond.trip.count == 30 and #db.livePond.trip.recent == 16)
command("pond")
assert(#FishInPond() == 16)
Catch(6291, 2)
Tick(10)
assert(#FishInPond() == 16 and db.livePond.trip.count == 32)
local poolSize = 0
for _, fish in ipairs(room.water.kids) do if fish.tex then poolSize = poolSize + 1 end end
assert(poolSize == 16)

NOW = NOW + 901
Catch(6291, 1)
assert(db.livePond.trip.count == 1 and #FishInPond() == 1)
assert(room.rewardArt:IsShown() and db.store.lygte == priorLanterns + 1)
local swimming = assert(FishInPond()[1])
Catch(6291, 1, "Darkshore")
assert(room.backdrop.file == "Bag_t_i.tga" and room.decor[2].art == "d_anker")
assert(room.location:GetText() == "Darkshore" and FishInPond()[1] == swimming)
Catch(6291, 1, "Arathi Highlands")
assert(room.backdrop.file == "Bag_t_d.tga" and room.decor[2].art == "d_sten")
assert(room.location:GetText() == "Arathi Highlands")
Catch(6291, 1, "?")
assert(room.backdrop.file == "Bag_t_d.tga")
Catch(6291, 1, "Unmapped Water")
assert(room.backdrop.file == "Bag_t_a.tga" and room.location:GetText() == "Unmapped Water")
assert(db.livePond.trip.count == 5 and room.rewardArt:IsShown() and db.store.lygte == priorLanterns + 1)

local spot
function GetSubZoneText() return spot end
ZONE, spot = "Darkshore", "Test Inlet"
Catch(6308, 1, "Darkshore")
assert(room.spotArt:IsShown() and room.location:GetText() == "Darkshore · Test Inlet")
local inletArt, inletX = room.spotArt.art, room.spotArt:GetLeft()
assert(not room.rewardArt:IsShown() and not db.store.s_i)
spot = "Test Shore"
Catch(6309, 1, "Darkshore")
assert(room.spotArt.art ~= inletArt or room.spotArt:GetLeft() ~= inletX)
assert(room.location:GetText() == "Darkshore · Test Shore" and not db.store.s_i)
Catch(6289, 1, "Darkshore")
assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_s_i" and db.store.s_i == 1)
Catch(6289, 1, "Darkshore")
assert(db.store.s_i == 1)

ZONE, spot = "Wetlands", "Test Reeds"
Catch(6289, 1, "Darkshore")
assert(not room.spotArt:IsShown() and room.location:GetText() == "Darkshore")
Catch(6308, 1, "Wetlands")
assert(room.spotArt:IsShown() and room.location:GetText() == "Wetlands · Test Reeds" and not db.store.s_d)
Catch(6289, 1, "Wetlands")
assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_s_d" and db.store.s_d == 1)
assert(db.store.lygte == priorLanterns + 1 and not db.souvenirs.s_i and not db.souvenirs.s_d)

ZONE, spot = "Loch Modan", "Stonewrought Dam"
Catch(6291, 1, ZONE)
assert(room.backdrop.file == "Bag_t_c.tga" and room.spotArt.art == "d_sten" and room.spotExtra.art == "d_kiste")
assert(room.spotExtra:IsShown() and not room.rewardArt:IsShown())
spot = "The Loch"
Catch(6289, 1, ZONE)
assert(room.spotArt.art == "p_tangLav" and room.spotExtra.art == "d_vrag" and not db.store.s_c)
spot = "Another Shore"
Catch(6308, 1, ZONE)
assert(room.spotArt:IsShown() and not room.spotExtra:IsShown())
assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_s_c" and db.store.s_c == 1)
Catch(6309, 1, ZONE)
assert(db.store.s_c == 1 and not db.store.s_f)

ZONE, spot = "Stranglethorn Vale", "Booty Bay"
Catch(6358, 1, ZONE)
assert(room.backdrop.file == "Bag_t_f.tga" and room.location:GetText() == "Stranglethorn Vale · Booty Bay")
assert(room.spotArt.art == "d_anker" and room.spotExtra.art == "d_kiste" and not room.rewardArt:IsShown())
spot = "Lake Nazferiti"
Catch(6291, 1, ZONE)
assert(room.spotArt.art == "p_rodLav" and room.spotExtra.art == "d_vrag" and not db.store.s_f)
spot = ""
Catch(6308, 1, ZONE)
assert(not room.spotArt:IsShown() and not room.spotExtra:IsShown())
assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_s_f" and db.store.s_f == 1)
Catch(6308, 1, ZONE)
assert(db.store.s_f == 1 and db.store.s_c == 1 and db.store.s_i == 1 and db.store.s_d == 1)

local priorChests = db.store.kiste or 0
ZONE, spot = "Feralas", "Verdantis River"
Catch(16967, 1, ZONE)
assert(room.backdrop.file == "Bag_t_g.tga" and room.spotArt.art == "p_tang" and room.spotExtra.art == "d_sten")
assert(room.spotExtra:IsShown() and not room.rewardArt:IsShown())
spot = "The Forgotten Coast"
Catch(6358, 1, ZONE)
assert(room.spotArt.art == "d_koral" and room.spotExtra.art == "d_vrag" and not db.store.s_g)

ZONE, spot = "Tanaris", "Steamwheedle Port"
Catch(6358, 1, ZONE)
assert(room.backdrop.file == "Bag_t_o.tga" and room.location:GetText() == "Tanaris · Steamwheedle Port")
assert(room.spotArt.art == "d_anker" and room.spotExtra.art == "d_vrag" and not room.rewardArt:IsShown())
spot = "Wavestrider Beach"
Catch(13422, 1, ZONE)
assert(room.spotArt.art == "d_koral" and room.spotExtra.art == "d_sten" and (db.store.kiste or 0) == priorChests)

ZONE, spot = "Feralas", "Verdantis River"
Catch(6289, 1, ZONE)
assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_s_g" and db.store.s_g == 1)
Catch(6291, 1, ZONE)
assert(db.store.s_g == 1 and (db.store.kiste or 0) == priorChests)
ZONE, spot = "Tanaris", "Wavestrider Beach"
Catch(6289, 1, ZONE)
assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_kiste" and db.store.kiste == priorChests + 1)
Catch(6291, 1, ZONE)
assert(db.store.s_g == 1 and db.store.kiste == priorChests + 1 and db.store.s_f == 1)

local newScenes = {
    { "The Barrens", "Lushwater Oasis", "t_b", "s_b", "d_sten" },
    { "Desolace", "Shadowprey Village", "t_e", "s_e", "d_vrag" },
    { "Winterspring", "Lake Kel'Theril", "t_h", "s_h", "d_sten" },
    { "Swamp of Sorrows", "Pool of Tears", "t_j", "s_j", "d_sten" },
    { "Dun Morogh", "Iceflow Lake", "t_k", "jul", "d_s_c" },
    { "Redridge Mountains", "Lakeshire", "t_l", "murloc", "d_kiste" },
    { "Teldrassil", "Wellspring Lake", "t_m", "tang", "d_sten" },
    { "Westfall", "Westfall Lighthouse", "t_n", "anker", "d_sten" },
    { "Duskwood", "The Darkened Bank", "t_p", "slot", "d_lygte" },
    { "Riverglades", "Powderfuse Port", "sump", "vrag", "d_kiste" },
    { "Zephras Isle", "Windsong Lake", "lag", "koral", "d_s_a" },
    { "Shen’dralas", "Outcast Hideaway", "soe", "rod", "d_murloc" },
    { "Mount Hyjal", "Summit of Eternity", "vin", "sten", "p_tang" },
}
local knownBackdrops = {
    ["Elwynn Forest"] = "t_a", ["Darkshore"] = "t_i", ["Wetlands"] = "t_d",
    ["Loch Modan"] = "t_c", ["Stranglethorn Vale"] = "t_f", ["Feralas"] = "t_g", ["Tanaris"] = "t_o",
}
for _, spec in ipairs(newScenes) do
    local zone, namedSpot, bag, reward, detail = unpack(spec)
    local previous = db.store[reward] or 0
    ZONE, spot = zone, namedSpot
    Catch(6291, 1, ZONE)
    assert(room.backdrop.file == ("Bag_%s.tga"):format(bag), zone)
    assert(room.spotExtra:IsShown() and room.spotExtra.art == detail and not room.rewardArt:IsShown(), zone)
    assert(room.location:GetText() == zone .. " · " .. namedSpot, zone)
    Catch(6289, 1, ZONE)
    assert((db.store[reward] or 0) == previous, zone)
    Catch(6308, 1, ZONE)
    local icon = (ns.decorBy[reward].plant and "p_" or "d_") .. reward
    assert(room.rewardArt:IsShown() and room.rewardArt.art == icon and db.store[reward] == previous + 1, zone)
    Catch(6309, 1, ZONE)
    assert(db.store[reward] == previous + 1, zone)
    knownBackdrops[zone] = bag
end
local function CheckNamedSpots()
    for name, props in pairs(room.scene.spots or {}) do
        spot = name
        Catch(6291, 1, ZONE)
        assert(room.spotArt:IsShown() and room.spotArt.art == props[1][1], name)
        assert(room.spotExtra:IsShown() and room.spotExtra.art == props[2][1], name)
    end
end
for _, spec in ipairs(newScenes) do
    ZONE, spot = spec[1], ""
    Catch(6291, 1, ZONE)
    CheckNamedSpots()
end
for _, place in ipairs(ns.PLACES) do
    ZONE, spot = place[2], ""
    Catch(6291, 1, ZONE)
    assert(room.backdrop.file == ("Bag_%s.tga"):format(assert(knownBackdrops[place[3]])), place[2])
    assert(not room.spotArt:IsShown() and not room.spotExtra:IsShown(), place[2])
    if place[2] == place[3] then CheckNamedSpots() end
end
ZONE, spot = "Western Plaguelands", "Darrowmere Lake"
Catch(6291, 1, ZONE)
assert(room.backdrop.file == "Bag_t_p.tga" and room.spotExtra.art == "p_rodLav")
assert(room.rewardArt:IsShown() and room.rewardArt.art == "d_slot" and db.store.slot == 1)

local mapID, instanceName
function GetInstanceInfo() return instanceName, "party", 1, "", 5, false, 0, mapID end

local castles = db.store.slot
ZONE, mapID, instanceName, spot = "Alterac Mountains", 2959, "Cité de Dalaran", "The Eventide Fountain"
Catch(6289, 1, ZONE)
assert(room.location:GetText() == "City of Dalaran · The Eventide")
assert(room.backdrop.color[3] == 1 and room.backdrop.color[1] < 1 and room.spotArt.art == "d_lygte")
ZONE, spot = "Dalaran", "The Violet Hold"
Catch(6291, 1, "Alterac Mountains")
assert(room.spotArt.art == "d_slot" and not room.rewardArt:IsShown())
spot = "The Sewers"
Catch(8365, 1, "Dalaran")
assert(room.location:GetText() == "City of Dalaran · The Underbelly" and room.spotArt.art == "p_tangLav")
assert(room.rewardArt:IsShown() and db.store.slot == castles + 1)
Catch(6289, 1, "Dalaran")
assert(db.store.slot == castles + 1)
Catch(6291, 1, "Arathi Highlands")
assert(room.location:GetText() == "Arathi Highlands" and room.backdrop.color[1] == 1 and not room.spotArt:IsShown())

local instances = {
    { 48, "Blackfathom Deeps" }, { 36, "The Deadmines" }, { 43, "Wailing Caverns" },
    { 189, "Scarlet Monastery", 2 }, { 349, "Maraudon" }, { 109, "Temple of Atal'Hakkar" },
    { 289, "Scholomance", 1 }, { 329, "Stratholme" }, { 309, "Zul'Gurub" },
    { 30, "Alterac Valley" }, { 529, "Arathi Basin" }, { 2970, "The Drowned City" },
    { 2998, "Excavation Site: Wetlands", 2 }, { 3065, "The Hall of Thanes", 1 },
    { 2974, "Blackmaw Hold", 1 }, { 2981, "Hyjal Summit" }, { 3052, "The Barrow Deeps", 1 },
    { 209, "Zul'Farrak" },
}
local samples = { 6291, 6289, 6308 }
for _, instance in ipairs(instances) do
    mapID, instanceName, spot = instance[1], instance[2], ""
    local prior = {}
    for key, amount in pairs(db.store) do prior[key] = amount end
    local goal = instance[3] or 3
    for i = 1, goal do
        Catch(samples[i], 1, ZONE)
        assert(room.location:GetText() == instanceName and room.rewardArt:IsShown() == (i == goal), instanceName)
    end
    local reward = room.scene.reward
    local previous = prior[reward] or 0
    assert(room.rewardArt:IsShown() and db.store[reward] == previous + 1, instanceName)
    Catch(samples[1], 1, ZONE)
    assert(db.store[reward] == previous + 1, instanceName)
end
ZONE, spot, mapID = "Alterac Mountains", "", nil
Catch(6291, 1, ZONE)
assert(room.location:GetText() == ZONE and room.backdrop.file == "Bag_t_k.tga")

local rewardsInShop = {}
for _, row in ipairs(ns.pages.butik()) do
    if row.art then rewardsInShop[row.art] = true end
end
assert(rewardsInShop.d_s_i and rewardsInShop.d_s_d and rewardsInShop.d_s_c and rewardsInShop.d_s_f)
assert(rewardsInShop.d_s_g and rewardsInShop.d_kiste)
assert(rewardsInShop.p_tangLav and rewardsInShop.p_rodLav and rewardsInShop.d_slot)

room:ClearAllPoints()
room:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 670)
for _, object in ipairs(room.kids) do
    if object.scr.OnDragStop then object.scr.OnDragStop(object) end
end
assert(db.livePondPosition.x == 100 and db.livePondPosition.y == 670)

command("")
Choose(ns.L("Vis som", "View as"), "Live Pond")
assert(not room:IsShown())
Choose(ns.L("Vis som", "View as"), "Live Pond")
assert(room:IsShown() and ns.window.IsShown())
print(("OK: Live Pond (%s), live catches, distinct scene rewards, shop stock, subzone layouts, saved position and fallback."):format(LANG))
