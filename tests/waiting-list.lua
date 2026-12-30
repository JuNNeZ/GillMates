-- Undoing "set free", the water of the month, larger text, and the Megaquarium's names and new arrivals.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
LANG = arg[1] or "en"
SW, SH = tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, c) return c >= 0x2E80 and 1 or nil end })
Start()
local db, W, L = ns.db, ns.window, ns.L
db.intro = 0

---------------------------------------------------------------- set free and back again
local function Fish(id, sk, tank) local f = { u = 90000 + #db.fish, id = id, sk = sk, lv = 3, xp = 0, fd = 90, pa = 0, tank = tank, tr = 1 }; db.fish[#db.fish + 1] = f; return f end
db.fish = {}
local a, b = Fish(6291, "nat", "F"), Fish(6289, "nat")
local pearls, points = db.pearls, db.free[6291]
ns.SetFree({ a, b })
assert(#db.fish == 0 and db.pearls > pearls and ns.Freed() == 2)
assert(ns.UndoFree() and #db.fish == 2 and db.pearls == pearls and db.free[6291] == points and ns.Freed() == 0)
assert(ns.FishBy(a.u) == a and a.tank == "F" and not ns.UndoFree(), "only once")
ns.SetFree({ a }); db.pearls = 0
assert(not ns.UndoFree() and #db.fish == 1, "pearls that are spent cannot be given back")
db.pearls = 500
assert(ns.UndoFree())
ns.SetFree({ a }); local start = ns.db.pearls
local now = GetTime; local shift = 301
GetTime = function() return now() + shift end
assert(ns.Freed() == 0 and not ns.UndoFree() and db.pearls == start, "five minutes, no more")
GetTime = now

---------------------------------------------------------------- the water of the month
db.month, db.seen = nil, {}
assert(ns.Month() == nil, "nothing to choose from yet")
assert(GillMates.AddCatch(6291, 1, "Elwynn Forest", 0.3))
local m = assert(ns.Month())
local zone = ns.themeBy[m.k].zone
assert(m.n == 1, "the first catch chooses the water and counts")
local before = db.pearls
ns.MonthCatch(5, "Tanaris"); assert(m.n == 1, "another water does not count")
ns.MonthCatch(500, zone); assert(m.done and m.n == ns.MONTH_CATCH and db.pearls == before + ns.MONTH_PEARLS)
ns.MonthCatch(500, zone); assert(db.pearls == before + ns.MONTH_PEARLS, "paid once")
local realDate = date
date = function(f, ...) return f == "%Y%m" and "209901" or realDate(f, ...) end
assert(ns.Month() ~= m and ns.Month().n == 0, "a new month")
date = realDate

---------------------------------------------------------------- every page in all three sizes
local pages = {}
for key in pairs(ns.pages) do pages[#pages + 1] = key end
table.sort(pages)
for size = 1, 3 do
    db.opts.text = size > 1 and size or nil
    W.Hide()
    W.Start()
    assert(ns.unit >= math.max(1, SH / 1080) and (ns.unit <= SH / 760 or ns.unit == math.max(1, SH / 1080)))
end
assert(SH < 1080 or ns.unit > SH / 1080 * 1.3, "the largest is larger")
db.opts.text = nil
W.Start()

do -- choosing a size offers to reload; a small screen has no choice
    W.Show("big"); W.OpenTab("valg"); Tick(2)
    local function Row() for _, r in ipairs(ns.pages.valg()) do for _, b in ipairs(r.buttons or {}) do if b[1] == L("Størst", "Largest") then return r.buttons end end end end
    local row = Row()
    assert((row ~= nil) == (SH >= 900), "larger text is offered where there is room")
    if row then
        assert(#row == 3); row[3][2](); row = Row()
        assert(db.opts.text == 3 and #row == 4); row[4][2](); assert(RELOADED)
        row[1][2](); assert(db.opts.text == nil and #Row() == 3)
    end
    W.Hide()
end

---------------------------------------------------------------- the Megaquarium
for i = 1, 30 do Fish(i % 2 == 0 and 6289 or 6358, "nat", nil) end
for i, f in ipairs(db.fish) do f.u = 70000 + i end
ns.mega.Show()
Tick(20)
local mega = GillMatesMegaAquarium
assert(mega:IsShown())
local function Under(sprite) local l, t, w, h = rect(sprite); return l + w / 2, t + h / 2 end
local sprites = {}
for _, o in ipairs(objs) do if rawget(o, "Dress") and o:IsVisible() and rawget(o, "shape") and o.parent == mega.tag.parent then sprites[#sprites + 1] = o end end
assert(#sprites == #db.fish, #sprites .. " of " .. #db.fish)
print("OK: undo, the water of the month and larger text (" .. LANG .. "); " .. #sprites .. " fish in the Megaquarium.")
local was = {}
for _, o in ipairs(sprites) do local x, y = Under(o); was[o] = { x, y } end
local n = #db.fish
for _ = 1, 40 do if #db.fish == n then GillMates.AddCatch(6358, 1, "Darkshore", 60 + _) end end
assert(#db.fish > n, "a record always lives")
Go(0.2)
local far, seen = 0, 0
for _, o in ipairs(objs) do
    if rawget(o, "Dress") and o:IsVisible() and o.parent == mega.tag.parent then
        seen = seen + 1
        if was[o] then local x, y = Under(o); far = math.max(far, math.abs(x - was[o][1]) + math.abs(y - was[o][2])) end
    end
end
assert(seen == #db.fish, "the new one is there at once")
assert(far < 60, "the others stay where they are: " .. far)
-- the name under the pointer
local named = 0
for i = 1, 12 do
    local x, y = Under(sprites[i]); Mouse = Mouse
    local ox, oy = GetCursorPosition()
    GetCursorPosition = function() return x * mega:GetEffectiveScale(), (SH - y) * mega:GetEffectiveScale() end
    Tick(12)
    if mega.tag:IsShown() then named = named + 1; assert(#mega.tag.text.text > 2) end
end
assert(named > 0, "no name was shown")
ns.mega.Close()
print("OK: names under the pointer and new catches in the Megaquarium.")
