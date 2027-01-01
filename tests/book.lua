-- The Book of Fishes: every species has its two spreads in every language, nothing written on top of anything else, and the pages open as you catch.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
LANG = arg[1] or "en"
SW, SH = tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, c) return c >= 0x2E80 and 1 or 0.62 end })
Start()
local db, W, Book, lore, L = ns.db, ns.window, ns.book, ns.lore, ns.L
db.intro = 0
W.Show("big"); Tick(5)
local MEDIA = "GillMates/Media/"
local function Exists(name) local f = io.open(MEDIA .. name, "rb"); if f then f:close() end return f ~= nil end
assert(Exists("Bog_side.tga") and Exists("Bog_segl.tga"))

---------------------------------------------------------------- what is on the page
local mine, looked = {}, 0 -- everything that belongs to the page, found once
local function Shown(kind)
    local out = {}
    for i = looked + 1, #objs do
        local up = objs[i].parent
        while up and up ~= Book.frame.ink do up = up.parent end
        if up then mine[#mine + 1] = objs[i] end
    end
    looked = #objs
    for _, o in ipairs(mine) do
        if o:IsVisible() then
            if (kind == "text" and o._kind == "fs" and o.text ~= "" or kind == "file" and type(o.file) == "string") then out[#out + 1] = o end
        end
    end
    return out
end
local function Find(text)
    for _, o in ipairs(Shown("text")) do if o.text:find(text, 1, true) then return o end end
    for _, n in ipairs(Book.written) do if n[1]:find(text, 1, true) then return n end end
end
-- How many of the loose coloured notes stand on the page
local function Loose(id)
    local n = 0
    for _, e in ipairs(lore.Loose(id)) do if Find(e[1]) then n = n + 1 end end
    return n
end
local function Follow(text)
    local b
    for _, o in ipairs(Shown("text")) do if o.parent.click and (o.text == text or not b and o.text:find(text, 1, true)) then b = o.parent; if o.text == text then break end end end
    assert(b, "no link: " .. text)
    assert(b.click, text); b.click()
end
local worst = 1
local function Tidy(what)
    local fl, ft, fw, fh = rect(Book.frame)
    local k = fw / 1200
    local boxes = {}
    for _, n in ipairs(Book.written) do -- a handwritten note is looked at as a whole
        assert(n[2] >= 62 and n[2] + n[4] <= 1174 and n[3] >= 50 and n[3] + n[5] <= 768, ("%s: off the paper at %d,%d %dx%d: %s"):format(what, n[2], n[3], n[4], n[5], n[1]))
        assert(not (n[2] < 575 and n[2] + n[4] > 625), what .. " crosses the fold: " .. n[1])
        boxes[#boxes + 1] = { n[2], n[3], n[4], n[5], n[1] }
    end
    for _, o in ipairs(Shown("text")) do if not o.hand then
        local x, y, w, h = rect(o)
        local wide = math.min(w, o:GetStringWidth() * k)
        local side = o.just
        local b = { (x - fl) / k + (side == "CENTER" and (w - wide) / 2 / k or 0), (y - ft) / k, wide / k, h / k, o.text }
        assert(b[1] >= 60 and b[1] + b[3] <= 1140 and b[2] >= 50 and b[2] + b[4] <= 768, ("%s: off the paper at %d,%d %dx%d: %s"):format(what, b[1], b[2], b[3], b[4], b[5]))
        assert(not (b[1] < 560 and b[1] + b[3] > 630), what .. " crosses the fold: " .. b[5])
        boxes[#boxes + 1] = b
    end end
    for i, a in ipairs(boxes) do
        for j = i + 1, #boxes do
            local b = boxes[j]
            local over = math.min(a[2] + a[4], b[2] + b[4]) - math.max(a[2], b[2])
            local aside = math.min(a[1] + a[3], b[1] + b[3]) - math.max(a[1], b[1])
            assert(over < 2 or aside < 2, ("%s: %d high on top of each other: %s | %s"):format(what, over, a[5], b[5]))
        end
    end
end

---------------------------------------------------------------- an empty book
local all, order = 0, {}
for id, f in pairs(lore.facts) do
    all = all + 1; order[#order + 1] = id
    assert(ns.species[id] and (ns.species[id].kin or id) == id and f.latin ~= "", id)
    if f.art then assert(Exists("Bog_" .. id .. ".tga"), "no engraving of " .. id) end
    local page = lore.Page(id)
    assert(page.kin and page.home and page.way and page.odd and lore.facts[page.like[1]] and page.like[1] ~= id and page.like[2], id)
    assert(#page.marks >= 3 and #page.marks <= 4, id)
    for _, m in ipairs(page.marks) do assert(m[1] >= 0 and m[1] <= 1 and m[2] >= 0 and m[2] <= 1 and #m[3] > 3, id) end
    for _, layer in ipairs(lore.LAYERS) do
        local marks = lore.Marks(id, layer, page)
        assert(lore.HasLayer(id, layer) == (#marks > 0) and (lore.HasLayer(id, layer) or id == 6358 and layer == "organs"), id .. layer)
        for _, m in ipairs(marks) do assert(m[1] >= 0 and m[1] <= 1 and m[2] >= 0 and m[2] <= 1 and #m[3] > 1 and (layer == "fish" or #m[4] > 10), id .. layer) end
        if #marks > 0 then assert(#marks >= 3 and #marks <= 6 and #lore.Scribble(id, layer) > 10, id .. layer .. #marks) end
    end
    local lab, who = lore.Lab(id)
    assert(who and #lab > 20 and #lore.Bite(id) > 20 and Exists("Bog_" .. id .. "_t.tga") and Exists("Skitse_" .. lore.Under(id).sketch .. ".tga"), id)
end
table.sort(order)
for id in pairs(ns.species) do assert(Book.PageOf(id), "no page for " .. id) end
assert(Book.Open()); assert(Book.IsShown() and Book.At() == nil)
local got, of = Book.Count(); assert(got == 0 and of == all and all == 42)
Tidy("contents, empty")
for _, id in ipairs(order) do
    assert(Book.Open(id)); Tidy("not caught " .. id)
    assert(Find(L("Fang den første, så bliver siden tegnet færdig.", "Catch the first one and the page will be finished.")) and not Find(lore.Page(id).odd), id)
    Follow(L("Nytte og feltnoter", "Uses and field notes")); Tidy("not caught " .. id .. ", uses")
    assert(Find(L("Ingen fanget endnu.", "None caught yet.")))
end

---------------------------------------------------------------- the page grows with 1, 10 and 50 catches
local fish = 6291
local page = lore.Page(fish)
db.album[fish] = db.album[fish] or 1
local function Have(n) db.seen[fish] = { Darkshore = { n, 0.4 } }; Book.Open(fish) end
Have(1); assert(Find(page.way) and not Find(page.like[2]) and not Find(page.odd))
Have(9); assert(not Find(page.like[2]))
Have(10); assert(Find(page.like[2]) and not Find(page.odd) and Find(L("Øvet", "Skilled")))
Have(50); assert(Find(page.odd) and Find(L("Kender", "Expert")) and not Find(L("Øvet", "Skilled")))

---------------------------------------------------------------- a full book: everything there can be on a page at once
local zones = { "Stranglethorn Vale", "Hillsbrad Foothills", "Dustwallow Marsh", "Swamp of Sorrows", "Darkshore" }
db.fieldBook = db.fieldBook or { passes = {}, fish = {}, places = {}, exhibit = { fish = {} } }
db.fieldBook.calendar = db.fieldBook.calendar or {}
db.fieldBook.calendar.days = db.fieldBook.calendar.days or {}
local day = {}
for id, s in pairs(ns.species) do
    db.album[id] = 1
    db.seen[id] = {}
    for i, z in ipairs(zones) do db.seen[id][z] = { 1200 + i, s.max } end
    day[id] = { ["Stranglethorn Vale"] = { n = 9, hours = { 1, 2, 3, 3 }, passes = { calm = 9 }, best = 0.5 } }
end
db.fieldBook.calendar.days[20816] = day
db.bookNotes = {}
for _, id in ipairs(order) do db.bookNotes[id] = ("A long note of one hundred and sixty letters. "):rep(4):sub(1, 160) end
Book.Open(nil, true); Tidy("contents, full")
assert(Book.Count() == all)
for _, id in ipairs(order) do
    Book.Open(id); Tidy("full " .. id)
    local loose = Loose(id)
    assert(loose > 0 and #lore.Loose(id) == 3 and Find(lore.Bite(id)) and Find(lore.Under(id).joke[3]), id)
    local printed = LANG == "ru" or LANG == "ko" or LANG == "cn" or LANG == "tw" -- the hands only have the letters of the west
    assert((Find(lore.Bite(id))[6] == "Skrift_blyant.ttf") == not printed, id .. " is written by hand")
    Follow(L("Skjul pile", "Hide arrows")); assert(not Find(lore.Under(id).joke[3]) and Find(lore.Bite(id)), id)
    Follow(L("Vis pile", "Show arrows")); assert(Find(lore.Under(id).joke[3]) and db.bookPlain == nil, id)
    for _, e in ipairs({ { "organs", L("Organer", "Organs"), "_o" }, { "bones", L("Knogler", "Bones"), "_b" } }) do
        Follow(e[2])
        if lore.HasLayer(id, e[1]) then
            assert(select(3, Book.At()) == e[1]); Tidy("full " .. id .. e[1])
            local seen
            for _, o in ipairs(Shown("file")) do if o.file:find("Bog_" .. id .. e[3] .. ".tga", 1, true) then seen = true end end
            assert(seen and Find(lore.Scribble(id, e[1])) and not Find(lore.Bite(id)), id)
        else assert(select(3, Book.At()) == "fish", id) end
    end
    if select(3, Book.At()) ~= "fish" then Follow(L("Fisken", "The fish")) end
    local art
    for _, o in ipairs(Shown("file")) do if o.file:find("Bog_" .. id .. ".tga", 1, true) then art = true end end
    assert((art == true) == (lore.facts[id].art ~= nil), id)
    Follow(L("Nytte og feltnoter", "Uses and field notes")); Tidy("full " .. id .. ", uses")
    assert(loose + Loose(id) == 3, id .. ": a note is missing")
    assert(select(2, Book.At()) == 2)
end

---------------------------------------------------------------- turning, links and your own note
Book.Open(nil, true)
local wheel = Book.frame.scr.OnMouseWheel
local turns = 0
while turns < 200 do
    local a, b = Book.At(); wheel(Book.frame, -1)
    local c, d = Book.At(); if a == c and b == d then break end
    turns = turns + 1
end
assert(turns == all * 2, turns)
for _ = 1, turns do wheel(Book.frame, 1) end
assert(Book.At() == nil); wheel(Book.frame, 1); assert(Book.At() == nil)
Book.Open(fish); Follow(L("Gør til målfisk", "Set as target fish")); assert(db.fishingTarget == fish)
Follow(L("Fjern målfisk", "Clear target fish")); assert(not db.fishingTarget)
Follow(L("Nytte og feltnoter", "Uses and field notes"))
local asked
local edit = ns.extras.EditText
ns.extras.EditText = function(_, text, most, done) asked = { text, most, done } end
Follow(L("Ret noten", "Edit the note")); assert(asked[1] == db.bookNotes[fish] and asked[2] == 160)
asked[3]("Bites at dusk"); assert(Find("Bites at dusk"))
asked[3](nil); assert(not Find("Bites at dusk") and Find(L("Skriv en note", "Write a note")))
db.bookNotes = nil; ns.extras.EditText = edit
Follow(L("Indhold", "Contents")); assert(Book.At() == nil)
-- A prize specimen opens the page of its kind, and its catches count there
for id, s in pairs(ns.species) do if s.kin and s.kin ~= id then Book.Open(id); assert(Book.At() == s.kin); break end end
-- A zone in the notes opens the field guide and shuts the book
Book.Open(13754); Follow(L("Nytte og feltnoter", "Uses and field notes")); Follow(ns.ZoneLabel("Azshara"))
assert(not Book.IsShown() and W.tab == "felt")

---------------------------------------------------------------- the keys, fights and the full-screen views
Book.Open(); assert(Book.frame.keyboard)
Book.frame.scr.OnKeyDown(Book.frame, "ESCAPE"); assert(not Book.IsShown() and W.IsShown(), "Escape closes the book and nothing behind it")
Book.Open()
COMBAT = true; Event("PLAYER_REGEN_DISABLED"); assert(not Book.frame.keyboard, "an open book holds the keys in a fight")
COMBAT = false; Event("PLAYER_REGEN_ENABLED"); if Book.IsShown() then assert(Book.frame.keyboard); Book.Hide() end
local function Special() for _, n in ipairs(UISpecialFrames) do if n == "GillMatesBook" then return true end end return false end
local was = db.opts.combat
db.opts.combat = false
Book.Open(); assert(not Special())
COMBAT = true; Event("PLAYER_REGEN_DISABLED"); assert(Book.IsShown() and Special(), "Escape shuts the book in a fight too")
COMBAT = false; Event("PLAYER_REGEN_ENABLED"); assert(Book.IsShown() and not Special() and Book.frame.keyboard)
db.opts.combat = true
Book.Open(6358); local page = Book.At()
ns.extras.EditText("A note", "", 160, function(t) written = t end)
local field
for _, o in ipairs(objs) do if rawget(o, "edit") and rawget(o, "job") then field = o end end
field.edit:SetText("half a thought")
COMBAT = true; Event("PLAYER_REGEN_DISABLED"); assert(not Book.IsShown() and not field:IsShown())
COMBAT = false; Event("PLAYER_REGEN_ENABLED")
assert(Book.IsShown() and Book.At() == page, "the book comes back after the fight")
assert(field:IsShown() and field.edit:GetText() == "half a thought", "and so does the note")
ns.extras.HideEditor(); Event("PLAYER_REGEN_DISABLED"); Event("PLAYER_REGEN_ENABLED"); assert(not field:IsShown(), "a closed note stays closed")
db.opts.combat = was
-- it lies where it was put, also in a window of another scale
Book.Hide(); db.opts.bookAt = { 0.4, 0.6 }; Book.Open()
local cx, cy = Book.frame:GetCenter()
assert(math.abs(cx / UIParent:GetWidth() - 0.4) < 0.01 and math.abs(cy / UIParent:GetHeight() - 0.6) < 0.01, cx .. " " .. cy)
Book.frame.scr.OnDragStop(Book.frame); assert(math.abs(db.opts.bookAt[1] - 0.4) < 0.01 and math.abs(db.opts.bookAt[2] - 0.6) < 0.01)
db.opts.bookAt = nil; Book.Hide()
assert(not Book.frame.keyboard)
SlashCmdList.GILLMATES("book"); assert(Book.IsShown()); SlashCmdList.GILLMATES("bog"); assert(not Book.IsShown())
W.photo = true; assert(Book.Open(fish) == false and not Book.IsShown()); W.photo = nil

---------------------------------------------------------------- word of the book: once that it is there, and when a page gets new text
do
    local toast, said = ns.Toast, {}
    ns.Toast = function(e) said[#said + 1] = e end
    local casts, toasts = db.casts, db.opts.toast
    db.casts, db.opts.toast = 1, true
    db.bookOffer = nil; Book.Offer(); Book.Offer(); assert(#said == 1 and said[1].click)
    said[1].click(); assert(Book.IsShown()); Book.Hide()
    db.opts.calm = nil
    local notes = Book.Notes
    for _, c in ipairs({ { 9, 1, 0 }, { 10, 1, 1 }, { 11, 1, 0 }, { 11, 2, 1 }, { 50, 1, 1 }, { 51, 1, 0 } }) do
        said = {}
        Book.Notes = function() return c[1] end
        Book.Caught(6358, c[2])
        assert(#said == c[3], c[1] .. ": " .. #said)
    end
    said = {}; Book.Notes = function() return 10 end
    Book.Caught(6358, 1); said[1].click(); assert(Book.IsShown() and Book.At() == 6358); Book.Hide()
    Book.Notes, ns.Toast = notes, toast
    db.casts, db.opts.toast = casts, toasts
end

---------------------------------------------------------------- every language, on the fullest and the emptiest pages
if not arg[1] then
    for _, code in ipairs({ "da", "de", "es", "fr", "it", "jz", "ko", "nb", "pt", "ru", "sv", "cn", "tw" }) do
        db.opts.lang = code
        Book.Open(nil, true); Tidy(code .. " contents")
        for _, id in ipairs(order) do
            Book.Open(id); Tidy(code .. " " .. id)
            local loose = Loose(id)
            for _, e in ipairs({ L("Organer", "Organs"), L("Knogler", "Bones"), L("Fisken", "The fish") }) do if lore.HasLayer(id, "organs") or e ~= L("Organer", "Organs") then local _, _, now = Book.At(); if not Find("•  " .. e) then Follow(e) end; Tidy(code .. " " .. id .. " " .. e) end end
            wheel(Book.frame, -1); Tidy(code .. " " .. id .. ", uses")
            assert(loose + Loose(id) == 3, code .. " " .. id .. ": a note is missing")
        end
    end
end
print(("OK: The Book of Fishes (%s, %dx%d): %d species, steps, notes, links, keys and every language."):format(LANG, SW, SH, all))
