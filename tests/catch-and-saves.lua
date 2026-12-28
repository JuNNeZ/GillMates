local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then
        return originalDofile("tests/" .. path)
    end
    return originalDofile(path)
end
dofile("demo.lua")

local function LoadSave(path)
    local env = {}
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)()
    return assert(env.GillMatesDB or env.AkvarietDB)
end

local function Copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for k, v in pairs(value) do result[k] = Copy(v) end
    return result
end

local function Equal(actual, expected, key)
    assert(type(actual) == type(expected), key)
    if type(expected) ~= "table" then assert(actual == expected, key); return end
    for k, v in pairs(expected) do Equal(actual[k], v, key .. "." .. tostring(k)) end
    for k in pairs(actual) do assert(expected[k] ~= nil, key .. "." .. tostring(k)) end
end

local function CheckSave(before, after)
    for _, key in ipairs({ "fish", "seen", "album", "skins", "free", "tanks", "pearls", "credit",
        "casts", "xp", "level", "gear", "store", "souvenirs", "fieldBook", "megaViews", "megaWeek",
        "megaDecor", "megaPopulation", "livePond", "livePondPosition" }) do
        Equal(after[key], before[key], key)
    end
    for key, value in pairs(before.opts or {}) do Equal(after.opts[key], value, "opts." .. key) end
end

local mode = arg[1] or "own"
if mode == "saved" then
    local save = LoadSave(assert(arg[2], "SavedVariables file required"))
    local before = Copy(save)
    GillMatesDB = save
    Event("ADDON_LOADED", "GillMates")
    assert(ns.db == save)
    CheckSave(before, ns.db)
    local upgraded = Copy(ns.db)
    ns.Upgrade(ns.db)
    Equal(ns.db, upgraded, "second upgrade")
    print(("OK: saved data loaded without changes to %d living fish, catch history, tanks or progress."):format(#ns.db.fish))
    return
end

if mode == "legacy" then
    local save = ns.NewDB()
    save.fish = { { u = 43, id = 6308, sk = "nat", name = "Test fish", tank = "F", lv = 6, fd = 80 } }
    save.lost = { fish = { { u = 90, id = 999999, sk = "nat" } } }
    save.nextFish = nil
    save.seen[6308] = { Loch = { 7, 3.5 } }
    save.credit["Fisker-Test"] = { [6308] = 7 }
    save.pearls, save.level, save.xp = 96, 4, 41
    save.tanks.F.pearls = { { x = 1, y = 2 } }
    save.megaViews = { { name = "Natural", archive = true, percent = 80, limit = 300, naturals = true } }
    save.megaPopulation = { archive = true, percent = 80, limit = 300 }
    save.megaDecor = { positions = { [1] = 0.4 } }
    save.megaWeek = { { day = 20261228, count = 0, fish = {} } }
    AkvarietDB = save
    local before = Copy(save)
    Event("ADDON_LOADED", "GillMates")
    assert(GillMatesDB == save and ns.db == save)
    CheckSave(before, save)
    assert(save.nextFish == 91 and save.lost.fish[1].u == 90)
    local upgraded = Copy(save)
    ns.Upgrade(save)
    Equal(save, upgraded, "repeated legacy upgrade")
    print("OK: legacy data keeps fish and progress. New fish IDs stay above living and parked IDs.")
    return
end

local tflCatch
if mode == "tfl" then
    TheFishingLog = { On = function(self, event, callback) assert(event == "TFL_CATCH"); tflCatch = callback end }
else
    assert(mode == "own")
end
Start()
local catch = ns.catch
local id, link = 6308, "|Hitem:6308:0|h[Bristle Whisker Catfish]|h"
local real, source, loot = false, nil, {}
function IsFishingLoot() return real end
function GetNumLootItems() return #loot end
function GetLootSourceInfo() return source end
function GetLootSlotInfo(i) return nil, nil, loot[i] end
function GetLootSlotLink() return link end
LOOT_ITEM_SELF_MULTIPLE = "%2$d Fisch: %1$s."
LOOT_ITEM_SELF = "Ein Fisch: %1$s."

local function Chat(text, lineID, guid)
    Event("CHAT_MSG_LOOT", text, "", "", "", "", "", 0, 0, "", "", lineID, guid or UnitGUID("player"))
    Tick(1)
end

local function ShowLoot(...)
    loot = { ... }
    Event("LOOT_READY")
    Event("LOOT_OPENED")
end

local function Counts(total)
    local db = ns.db
    assert(ns.Caught(id) == total, ("expected %d logged; got %d"):format(total, ns.Caught(id)))
    assert((db.credit[catch.CharKey()] or {})[id] == total)
    local days, dated = db.fieldBook.calendar.days, 0
    for _, catches in pairs(days) do
        for _, entry in pairs(catches[id] or {}) do dated = dated + entry.n end
    end
    assert(dated == total)
end

if mode == "tfl" then
    assert(catch.mode == "tfl" and tflCatch)
    real = true
    ShowLoot(2)
    Chat("2 Fisch: " .. link .. ".", 1)
    assert(not catch.AddCatch(id, 2, "Darkshore", 4))
    assert(ns.Caught(id) == 0)
    tflCatch(TheFishingLog, { itemID = id, test = true, weight = 99 })
    tflCatch(TheFishingLog, { itemID = id, junk = true, weight = 99 })
    tflCatch(TheFishingLog, { itemID = id, zone = "Darkshore", weight = 2 })
    tflCatch(TheFishingLog, { itemID = id, zone = "Darkshore", weight = 3 })
    Counts(2)
    assert(ns.Best(id) == 3)
    print("OK: The Fishing Log owns live catches, two real events count, and test, loot and chat copies do not.")
    return
end

Event("UNIT_SPELLCAST_CHANNEL_START", "player", "first", 7620)
Chat("Ein Fisch: " .. link .. ".", 1)
assert(ns.Caught(id) == 0)
Tick(1, 3)
Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "first", 7620)
source = "Creature-0-0-0"
ShowLoot(1)
Chat("Ein Fisch: " .. link .. ".", 2)
assert(ns.Caught(id) == 0)
Event("LOOT_CLOSED")
Tick(1, 6)

assert(catch.AddCatch(id, 2, "Darkshore", 4))
real, source = true, nil
ShowLoot(2)
Chat("2 Fisch: " .. link .. ".", 3)
Counts(2)
assert(ns.Best(id) == 4)
Event("LOOT_CLOSED")
Tick(1, 6)

Event("UNIT_SPELLCAST_CHANNEL_START", "player", "second", 7620)
Tick(1, 3)
Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "second", 7620)
ShowLoot(1, 1)
assert(catch.AddCatch(id, 2, "Darkshore", 4))
Chat("3 Fisch: " .. link .. ".", 4, "Player-Other")
Chat("3 Fisch: " .. link .. ".", 5)
Chat("3 Fisch: " .. link .. ".", 5)
Counts(5)
Chat("Ein Fisch: " .. link .. ".", 6)
Counts(6)

Event("LOOT_CLOSED")
Tick(1, 6)
source = "Creature-0-0-0"
ShowLoot(1)
Chat("Ein Fisch: " .. link .. ".", 7)
Counts(6)

TheFishingLogChar = { caughtIn = { [id] = { Darkshore = { c = 6, b = 8 } } } }
SBFData = { db = { stats = { items = { [id] = { n = 6 } } } } }
assert(catch.Sync() == 0 and ns.Best(id) == 8)
assert(catch.Sync() == 0)
Counts(6)
print("OK: cast, repeated loot events, localized stacks, duplicate chat lines and addon reports count only their catch.")
print("OK: syncing overlapping logs leaves counts alone and imports an improved weight record.")
