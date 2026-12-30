-- Junk, clams, plants and chests on the hook: what counts, what does not, what it gives and how the album shows it.
-- Third argument "tfl": The Fishing Log reports the catches. Otherwise the aquarium watches the loot itself.
LANG, SW, SH = arg[1] or "en", 1280, 720
local mode = arg[2] or "own"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, code) return code >= 0x2E80 and 1 or nil end })
local ITEMS = { -- quality, class, subclass
    [4873] = { 0, 15, 0 }, [5569] = { 0, 15, 0 }, [5523] = { 1, 7, 11 }, [3820] = { 1, 7, 9 }, [21113] = { 1, 15, 0 }, [6307] = { 1, 15, 0 }, [118] = { 1, 0, 1 },
}
C_Item.GetItemInfoInstant = function(id) local i = ITEMS[id]; if i then return id, "", "", "", 134400 + id, i[2], i[3] end end
C_Item.GetItemQualityByID = function(id) return ITEMS[id] and ITEMS[id][1] end
local tell
if mode == "tfl" then
    TheFishingLog = { On = function(_, _, callback) tell = callback end }
    TheFishingLogChar = { profile = { finds = { [21113] = { count = 7 }, [6307] = { count = "x" }, [118] = { count = 3 }, bad = 4 } } }
end
Start()
local db, W, H, L = ns.db, ns.window, ns.hook, ns.L
db.intro = 0
local told = {}
ns.On("hook", function(text) told[#told + 1] = text end)

if mode == "tfl" then
    ns.catch.Sync(); ns.catch.Sync()
    assert(db.hook[21113] == 7 and not db.hook[6307] and not db.hook[118], "old chests")
    local pearls, casts = db.pearls, db.casts
    tell(nil, { itemID = 4873, test = true, junk = true }); Tick(20); assert(not db.hook[4873])
    tell(nil, { itemID = 4873, junk = true }); Tick(20)
    assert(db.hook[4873] == 1 and db.pearls >= pearls + 2 and db.casts == casts and #told == 1, "junk from The Fishing Log")
    TheFishingLogChar.profile.finds[21113].count = 8 -- it counts the same chest itself
    tell(nil, { itemID = 21113, junk = true }); Tick(20); ns.catch.Sync()
    assert(db.hook[21113] == 8, "a chest was counted twice")
    print(("OK: %s hook finds from The Fishing Log, the old chests too, each once."):format(LANG))
    return
end

---------------------------------------------------------------- what counts
local real, source, loot = true, nil, {}
function IsFishingLoot() return real end
function GetNumLootItems() return #loot end
function GetLootSourceInfo() return source end
function GetLootSlotInfo(i) return nil, nil, loot[i][2] end
function GetLootSlotLink(i) return loot[i][1] and "|Hitem:" .. loot[i][1] .. ":0|h[Thing]|h" or nil end
LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_SELF = "You receive loot: %sx%d.", "You receive loot: %s."
local line = 0
local function Chat(id, n)
    line = line + 1
    Event("CHAT_MSG_LOOT", ("You receive loot: |Hitem:%d:0|h[Thing]|hx%d."):format(id, n), "", "", "", "", "", 0, 0, "", "", line, UnitGUID("player"))
    Tick(1)
end
local function Cast(...)
    Event("UNIT_SPELLCAST_CHANNEL_START", "player", "a", 7620); Tick(1, 3)
    Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "a", 7620)
    loot = { ... }
    Event("LOOT_READY"); Event("LOOT_OPENED")
end
local casts = db.casts
Cast({ 4873, 1 }, { false, 25 }, { 118, 3 })
Chat(4873, 1); Chat(118, 3); Tick(20)
assert(db.hook[4873] == 1 and db.hook[118] == 3 and db.casts == casts, "one catch, once")
-- the clam is opened, or a herb is picked, right after: not from the hook
Event("LOOT_CLOSED"); real = false
loot = { { 5523, 1 } }; Event("LOOT_READY"); Event("LOOT_OPENED"); Chat(5523, 1)
Event("LOOT_CLOSED"); Tick(1, 1); Chat(3820, 2); Tick(20)
assert(not db.hook[5523] and not db.hook[3820], "loot from the bag or the ground counts")
real, source = true, "Creature-0-0-0"; Cast({ 5523, 1 }); Chat(5523, 1); Tick(20); assert(not db.hook[5523], "loot from a creature counts")
source = nil; Event("LOOT_CLOSED"); Tick(1, 6)

---------------------------------------------------------------- what it is and what it gives
for id, kind in pairs({ [4873] = "junk", [5569] = "plant", [5523] = "clam", [3820] = "plant", [21113] = "chest", [118] = "other", [999999] = "other" }) do assert(H.Kind(id) == kind, id) end
db.hook, told = {}, {}
local dice = math.random
for _, id in ipairs({ 4873, 21113 }) do
    local sums = {}
    for i = 1, 120 do
        db.hookDry = nil
        local before = db.pearls
        H.Catch(id, 1)
        local got = db.pearls - before
        for k, mark in ipairs(H.MARKS) do if i == mark then sums[k] = got; assert(got >= (id == 21113 and 5 or 2), "nothing at number " .. i) end end
    end
end
db.hook = { [118] = 5 }; local before = db.pearls; H.Catch(118, 100); assert(db.pearls >= before + 4 + 8 + 12, "a stack jumps over a mark")
db.food = ns.MAX_FOOD; for _ = 1, 200 do H.Catch(3820, 1) end; assert(db.food == ns.MAX_FOOD)
local stored = 0; for _, k in ipairs({ "tang", "rod" }) do stored = stored + (db.store[k] or 0) end; assert(stored > 0, "never a plant")

-- The balance: luck alone is below the pearl for every fifth fish, and nobody waits for ever
local function Measure(id)
    db.hook, db.hookDry = { [id] = 1000 }, nil
    local p, f, longest, dry = 0, 0, 0, 0
    for _ = 1, 20000 do
        db.food = 0
        local a, b, c = H.Catch(id, 1)
        p, f = p + a, f + b
        if a + b > 0 or c then dry = 0 else dry = dry + 1; longest = math.max(longest, dry) end
    end
    return p / 20000, f / 20000, longest
end
local out = {}
for _, id in ipairs({ 4873, 118, 5523, 3820, 21113 }) do local p, f, dry = Measure(id); out[id] = p; print(("%-6s %.2f pearls %.2f food, longest wait %d"):format(H.Kind(id), p, f, dry)); assert(dry < 50) end
local fish = 1 / ns.CATCH_PEARL
assert(out[4873] < fish and out[4873] > 0.1 and out[118] < fish and out[5523] < 1.5 and out[21113] >= 5 and out[21113] <= 10.5, "the balance")

---------------------------------------------------------------- the album, the message and the copy
db.hook = { [4873] = 9, [21113] = 250, [999999] = 2 }
W.Show("big"); W.OpenTab("album"); Tick(3)
local rows = H.Rows()
assert(#rows[3].cells == 3 and rows[3].cells[1].note == "250" and rows[3].cells[2].tip2:find("10") and rows[1].head:find("261"))
local drawn = false
for _, o in ipairs(objs) do
    if o.scr and o.scr.OnMouseWheel and o:IsVisible() and o ~= ns.scene.water then
        for _ = 1, 60 do
            o.scr.OnMouseWheel(o, -1)
            for _, t in ipairs(objs) do if t.file == "icon139273" and t:IsVisible() then drawn = true end end
        end
    end
end
assert(drawn, "the album never draws the finds")
db.hook = nil; assert(#H.Rows() == 2); db.hook = { [4873] = 9 }
told = {}; H.Catch(4873, 1); assert(#told == 1 and told[1]:find("10") and told[1]:find("+", 1, true))
assert(ns.copy.Load(ns.copy.Text()).hook[4873] == 10, "the copy forgets the hook")
W.Hide(); H.Catch(21113, 1); Tick(30)
print(("OK: %s junk, clams, plants and chests on the hook, each once, with their prizes."):format(LANG))
