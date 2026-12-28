local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then
        return originalDofile("tests/" .. path)
    end
    return originalDofile(path)
end
LANG = arg[1] or "en"
dofile("demo.lua")
Start()

local db = ns.db
local command = assert(SlashCmdList.GILLMATES)
command("pond")
local room = assert(GillMatesLivePond)
assert(room:IsShown() and not ns.window.IsShown())
assert(room.count:GetText() == ns.L("Fanget på turen: 0", "Trip catches: 0"))
assert(not room.lantern:IsShown())
local priorLanterns = db.store.lygte or 0

local function Catch(id, count)
    assert(GillMates.AddCatch(id, count, "Elwynn Forest", 0.3))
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

command("")
Press("Live Pond")
assert(not room:IsShown())
Press("Live Pond")
assert(room:IsShown() and ns.window.IsShown())
print(("OK: Live Pond (%s), real catch entry animation, trip counter and reset, import exclusion, capped sprites and one-time lantern."):format(LANG))
