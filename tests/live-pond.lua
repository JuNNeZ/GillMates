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
assert(room:IsShown() and not ns.window.IsShown())
if saved then
    assert(room:GetLeft() == 70 and room:GetTop() == 650)
    assert(room.backdrop.file == "Bag_t_i.tga" and room.lantern:IsShown() and db.store.lygte == 1)
    assert(room.count:GetText() == ns.L("Fanget på turen: 9", "Trip catches: 9"))
    assert(db.livePond.trip.recent[1].id == 6291)
    print("OK: a saved 1.1 pond restores its catches, location, lantern and window position.")
    return
end
assert(room.count:GetText() == ns.L("Fanget på turen: 0", "Trip catches: 0"))
assert(not room.lantern:IsShown())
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
assert(entry < 0 and room.count:GetText() == ns.L("Fanget på turen: 1", "Trip catches: 1"))
Tick(24)
assert(first.drawX > entry and room.location:GetText() == "Elwynn Forest")
local originalCatch = first.catch
local swimmingAge = first.age
Catch(6309, 2)
assert(first.catch == originalCatch and first.age == swimmingAge)
assert(room.count:GetText() == ns.L("Fanget på turen: 3", "Trip catches: 3"))
assert(not room.lantern:IsShown() and (db.store.lygte or 0) == priorLanterns)
Catch(6291, 1)
assert(not room.lantern:IsShown())
Catch(6289, 1)
assert(db.livePond.unlocked and room.lantern:IsShown() and db.store.lygte == priorLanterns + 1)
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
assert(room.lantern:IsShown() and db.store.lygte == priorLanterns + 1)
local swimming = assert(FishInPond()[1])
Catch(6291, 1, "Darkshore")
assert(room.backdrop.file == "Bag_t_i.tga" and room.decor[2].art == "d_anker")
assert(room.location:GetText() == "Darkshore" and FishInPond()[1] == swimming)
Catch(6291, 1, "Arathi Highlands")
assert(room.backdrop.file == "Bag_t_d.tga" and room.decor[2].art == "d_s_d")
assert(room.location:GetText() == "Arathi Highlands")
Catch(6291, 1, "?")
assert(room.backdrop.file == "Bag_t_d.tga")
Catch(6291, 1, "The Barrens")
assert(room.backdrop.file == "Bag_t_a.tga" and room.location:GetText() == "The Barrens")
assert(db.livePond.trip.count == 5 and room.lantern:IsShown() and db.store.lygte == priorLanterns + 1)

room:ClearAllPoints()
room:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 670)
for _, object in ipairs(room.kids) do
    if object.scr.OnDragStop then object.scr.OnDragStop(object) end
end
assert(db.livePondPosition.x == 100 and db.livePondPosition.y == 670)

command("")
Press("Live Pond")
assert(not room:IsShown())
Press("Live Pond")
assert(room:IsShown() and ns.window.IsShown())
print(("OK: Live Pond (%s), live catch entry, trip and lantern, scene switches with fallback, and saved position."):format(LANG))
