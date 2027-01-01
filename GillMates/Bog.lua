-- The nature book: a window of its own with an engraving and a page of text for every species you catch.
-- Everything is measured on a spread of 1200 x 800; the frame's scale fits it to the screen.
local _, ns = ...
local L, lore = ns.L, ns.lore
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local Book = {}
ns.book = Book

local WIDE, HIGH = 1200, 800
local INK = { title = { 0.27, 0.13, 0.06 }, head = { 0.54, 0.22, 0.10 }, text = { 0.23, 0.14, 0.08 }, faint = { 0.36, 0.25, 0.16 }, link = { 0.04, 0.33, 0.37 }, line = { 0.54, 0.23, 0.11 }, blue = { 0.12, 0.24, 0.52 }, pencil = { 0.26, 0.24, 0.24 }, pale = { 0.98, 0.93, 0.80 }, pale2 = { 0.55, 0.45, 0.33 } }
local SILHOUETTE = { 0.44, 0.33, 0.21 }
-- What is written on the page as you catch more: the page itself, the likenesses, and the story
Book.STEPS = { 1, 10, 50 }
local CHAPTERS = { { "F", "Ferskvand", "Fresh water" }, { "B", "Fersk- og saltvand", "Fresh and salt water" }, { "S", "Saltvand", "Salt water" } }
L("Ferskvand", "Fresh water"); L("Saltvand", "Salt water"); L("Fersk- og saltvand", "Fresh and salt water")

local frame, order
local shown, leaf = nil, 1 -- the species whose pages lie open (nil: the contents), and which of its two spreads
local layer = "fish" -- the drawing that lies on top: the fish, its organs or its bones
local place -- where a pool of parts has got to
local pools

---------------------------------------------------------------- what the book knows
local function Order()
    if order then return order end
    order = {}
    for _, c in ipairs(CHAPTERS) do
        local ids = {}
        for id in pairs(lore.facts) do if ns.species[id] and ns.species[id].water == c[1] then ids[#ids + 1] = id end end
        table.sort(ids, function(a, b) return ns.species[a].name < ns.species[b].name end)
        order[c[1]] = ids
        for _, id in ipairs(ids) do order[#order + 1] = id end
    end
    return order
end
-- The species whose page a fish belongs to: trophies and bloated ones lie under their own kind
function Book.PageOf(id)
    local s = ns.species[id]
    if not s then return end
    if lore.facts[id] then return id end
    return s.kin and lore.facts[s.kin] and s.kin or nil
end
local function Variants(id)
    local out = {}
    for v, s in pairs(ns.species) do if s.kin == id and v ~= id then out[#out + 1] = v end end
    table.sort(out, function(a, b) local x, y = ns.species[a], ns.species[b]; if x.min ~= y.min then return x.min < y.min end return a < b end)
    return out
end
-- All catches of a kind, its trophies too: how many, the heaviest, and how many in every zone
function Book.Notes(id)
    local total, best, zones = 0, 0, {}
    local ids = Variants(id); ids[#ids + 1] = id
    for _, v in ipairs(ids) do
        for zone, e in pairs(ns.db.seen[v] or {}) do
            total, best = total + e[1], max(best, e[2] or 0)
            zones[zone] = (zones[zone] or 0) + e[1]
        end
    end
    local list = {}
    for zone, n in pairs(zones) do if n > 0 then list[#list + 1] = { zone, n } end end
    table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    return total, best, list
end
-- When on the day it was caught, in four parts of six hours
function Book.Hours(id)
    local hours, n = { 0, 0, 0, 0 }, 0
    local calendar = ns.db.fieldBook and ns.db.fieldBook.calendar
    for _, catches in pairs(calendar and calendar.days or {}) do
        for _, e in pairs(catches[id] or {}) do
            for slot, count in pairs(e.hours or {}) do if hours[slot] then hours[slot] = hours[slot] + count; n = n + count end end
        end
    end
    return hours, n
end
-- How many waters and zones the field guide knows for it
local waters
function Book.Waters(id)
    if not waters then
        waters = {}
        for zone, sites in pairs(ns.fishingWaters or {}) do
            for _, site in ipairs(type(sites) == "table" and sites or {}) do
                for _, fish in ipairs(site.fish or {}) do
                    local page = Book.PageOf(fish)
                    if page then
                        local w = waters[page] or { n = 0, zones = {}, sites = {} }
                        waters[page] = w
                        if w.sites[site] == nil then w.sites[site] = true; w.n = w.n + 1; w.zones[zone] = (w.zones[zone] or 0) + 1 end
                    end
                end
            end
        end
    end
    local w = waters[id]
    if not w then return 0, 0, {} end
    local list = {}
    for zone, n in pairs(w.zones) do list[#list + 1] = { zone, n } end
    table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    return w.n, #list, list
end
-- A prize specimen counts as its kind
function Book.Has(id) return ns.db.album[id] ~= nil or (Book.Notes(id)) > 0 end
function Book.Count()
    local n = 0
    for _, id in ipairs(Order()) do if Book.Has(id) then n = n + 1 end end
    return n, #Order()
end
local function ItemName(id, name) return C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or name end
local function ItemIcon(id) return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) end

---------------------------------------------------------------- parts, kept and used again
local function Take(kind, make)
    local pool = pools[kind]
    place[kind] = (place[kind] or 0) + 1
    local o = pool[place[kind]]
    if not o then o = make(); pool[place[kind]] = o end
    o:SetAlpha(1)
    o:Show()
    return o
end
-- What is already on the page: left, top, right, bottom. The loose notes look for room between it
local busy = {}
local function Busy(x, y, w, h) busy[#busy + 1] = { x, y, x + w, y + h } end
-- Writes a text and returns how high it became
local function Write(x, y, w, size, color, text, side)
    local fs = Take("text", function() return ns.Text(frame.ink, size, color, nil, true) end)
    if fs.SetRotation then fs:SetRotation(0) end
    ns.SetFont(fs, size, true)
    fs:SetShadowColor(0, 0, 0, 0)
    fs:SetSpacing(2)
    fs:SetJustifyH(side or "LEFT")
    fs:SetTextColor(color[1], color[2], color[3])
    fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", x, -y); fs:SetWidth(w)
    fs:SetText(text)
    local high = ceil(fs:GetStringHeight())
    local wide = min(w, fs:GetStringWidth() + 4)
    Busy(side == "CENTER" and x + (w - wide) / 2 or x, y, wide, high)
    return high, fs
end
-- A line that should stand on one line gets smaller letters until it does. It is the text written last, at y
local function OneLine(fs, y, size)
    while fs:GetStringHeight() > 20 and size >= 10 do
        ns.SetFont(fs, size, true); busy[#busy][4] = y + ceil(fs:GetStringHeight())
        size = size - 1
    end
end
-- A name under a small picture: one or two lines, broken here and not by the game, which cuts a long name short with dots.
-- The text has room to spare on both sides, and a name still too wide for its place gets smaller letters
local function Label(x, y, w, size, color, text)
    local _, fs = Write(x - 80, y, w + 160, size, color, text, "CENTER")
    fs:SetSpacing(0)
    if fs:GetStringWidth() > w then
        local best, wide = text, fs:GetStringWidth()
        for at in text:gmatch("() ") do
            local try = text:sub(1, at - 1) .. "\n" .. text:sub(at + 1)
            fs:SetText(try)
            if fs:GetStringWidth() < wide then best, wide = try, fs:GetStringWidth() end
        end
        fs:SetText(best)
        while wide > w and size > 8 do
            size = size - 1
            ns.SetFont(fs, size, true)
            wide = fs:GetStringWidth()
        end
    end
    wide = fs:GetStringWidth() + 4
    busy[#busy] = { x + (w - wide) / 2, y, x + (w + wide) / 2, y + ceil(fs:GetStringHeight()) }
    return fs
end
-- Handwriting. Five people have written in the book, each with a hand and an ink of their own. Every word is set down by itself,
-- a little up or down and never quite straight, as in the notebooks of the old naturalists. Only the letters of the west
-- (up to ÿ, œ and the long dashes) have these hands; a text with others is printed
local PENS = {
    pencil = { file = "Skrift_blyant.ttf", color = { 0.27, 0.25, 0.25 }, size = 1.36 },
    a = { file = "Skrift_alkymist.ttf", color = { 0.09, 0.17, 0.44 }, size = 1.44 },
    m = { file = "Skrift_magiker.ttf", color = { 0.20, 0.17, 0.54 }, size = 1.30 },
    k = { file = "Skrift_kok.ttf", color = { 0.52, 0.09, 0.20 }, size = 1.26 },
    f = { file = "Skrift_biolog.ttf", color = { 0.13, 0.33, 0.16 }, size = 1.24 },
}
-- How large a loop round a note must be: it is round at the ends, so a long note needs more room to keep its corners inside
local function Loop(w, h) return 62 + w * 1.15, 30 + h * 1.1 end
local written = {} -- what stands on the page by hand: text, left, top, width, height
Book.written = written
local cos, sin, abs = math.cos, math.sin, math.abs
local function Western(text) return not text:gsub("\197[\146\147]", ""):find("[\196-\225\227-\255]") end
-- The same note always looks the same
local function Dice(text)
    local seed = #text
    for i = 1, #text do seed = (seed * 31 + text:byte(i)) % 2147483 end
    local function Roll() seed = (seed * 16807 + 11) % 2147483; return seed / 2147483 end
    for _ = 1, 4 do Roll() end -- texts that are nearly alike begin far apart
    return Roll
end
-- A drawn mark round (cx, cy), turned. Its corners are moved one by one, so it can stand at any angle
local function Mark(file, cx, cy, w, h, turn, color, alpha)
    local t = Take("mark", function() return frame.ink:CreateTexture(nil, "ARTWORK", nil, 5) end)
    t:SetTexture(ns.MEDIA .. file)
    t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", cx - 0.5, -(cy - 0.5)); t:SetSize(1, 1)
    for i, e in ipairs({ { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }) do
        local u, v = e[1] * w / 2, e[2] * h / 2
        t:SetVertexOffset(i, u * cos(turn) + v * sin(turn) - e[1] / 2, -(-u * sin(turn) + v * cos(turn) - e[2] / 2))
    end
    return t
end
-- Writes a note with the pen: words in lines no longer than w. Returns the note, still without a place
local function Note(text, size, pen, w, plain)
    local dice, n = Dice(text), { text = text, pen = pen, size = size * pen.size, words = {}, w = 0, h = 0, from = place.word or 0 }
    local high = n.size * 1.06
    local x, line, longest = 0, 1, nil
    local function Put(word, struck)
        local fs = Take("word", function() local fs = ns.Text(frame.ink, 14, INK.blue, nil, true); fs:SetShadowColor(0, 0, 0, 0); return fs end)
        local own = floor(n.size * (0.97 + dice() * 0.08) + 0.5)
        ns.SetFont(fs, own, true)
        if fs:SetFont(ns.MEDIA .. pen.file, own, "") == false then ns.SetFont(fs, size, true) end
        fs:SetJustifyH("LEFT"); fs:SetWidth(0); fs:SetText(word)
        fs:SetTextColor(pen.color[1], pen.color[2], pen.color[3], 0.82 + dice() * 0.18)
        local wide = fs:GetStringWidth()
        if x > 0 and x + wide > w then x, line = 0, line + 1 end
        local e = { fs = fs, x = x, w = wide, line = line, off = (dice() - 0.5) * n.size * 0.16, lean = (dice() - 0.5) * 0.07, struck = struck, word = word }
        n.words[#n.words + 1] = e
        n.w = max(n.w, x + wide)
        x = x + wide + n.size * (0.31 + dice() * 0.08)
        return e
    end
    local _, count = text:gsub("%S+", "")
    local at, slip = 0, not plain and dice() < 0.2 and floor(dice() * count) + 1
    for word in text:gmatch("%S+") do
        at = at + 1
        if at == slip and #word > 5 then -- the pen slipped: half a word, struck out and begun again
            local half, most = "", #word / 2
            for letter in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do if #half < most then half = half .. letter end end
            Put(half, true)
        end
        local e = Put(word)
        if not longest or e.w > longest.w or word:find("[!?]") and not longest.word:find("[!?]") then longest = e end
    end
    if longest and not plain then longest.stress = true end
    n.high, n.h, n.lines, n.dice = high, high * line, line, dice
    return n
end
local function Forget(n) -- take the words of the latest note back
    for i = n.from + 1, place.word or 0 do pools.word[i]:Hide() end
    place.word = n.from
end
-- Sets the note down with its middle at (cx, cy), turned against the clock. side: "CENTER" for lines in the middle; loop: drawn round. Returns its parts
local function Lay(n, cx, cy, turn, side, loop)
    local parts, c, s = {}, cos(turn), sin(turn)
    local ends = {}
    for _, e in ipairs(n.words) do ends[e.line] = e.x + e.w end
    local drift = {}
    for i = 1, n.lines do drift[i] = (n.dice() - 0.6) * 0.03 end
    local function At(u, v) return cx + u * c + v * s, cy - u * s + v * c end
    for _, e in ipairs(n.words) do
        local u = e.x + e.w / 2 - (side == "CENTER" and ends[e.line] or n.w) / 2
        local v = (e.line - 0.5) * n.high - n.h / 2 + e.off - u * drift[e.line]
        local x, y = At(u, v)
        e.fs:ClearAllPoints(); e.fs:SetPoint("CENTER", frame.ink, "TOPLEFT", x, -y)
        if e.fs.SetRotation then e.fs:SetRotation(turn + e.lean) end
        parts[#parts + 1] = e.fs
        if e.struck then parts[#parts + 1] = Mark("Haand_streget.tga", x, y, e.w + 6, n.size * 0.62, turn + e.lean, n.pen.color, 0.9) end
        if e.stress then
            local lx, ly = At(u, v + n.size * 0.44)
            parts[#parts + 1] = Mark(e.word:find("!") and "Haand_dobbelt.tga" or "Haand_streg.tga", lx, ly, e.w, n.size * 0.26, turn + e.lean, n.pen.color, 0.85)
        end
    end
    local w, h = n.w, n.h
    if loop then w, h = Loop(w, h); parts[#parts + 1] = Mark(loop, cx, cy, w, h, turn, n.pen.color, 0.8) end
    local wide, high = w * abs(c) + h * abs(s), w * abs(s) + h * abs(c)
    Busy(cx - wide / 2, cy - high / 2, wide, high)
    written[#written + 1] = { n.text, cx - wide / 2, cy - high / 2, wide, high, n.pen.file }
    return parts, wide, high
end
-- A note in the running text: its top left corner at (x, y). Returns how high it became
local function Scrawl(x, y, w, size, pen, text, turn, loop)
    if not Western(text) then return (Write(x, y, w, size, pen.color, text)) end
    turn = turn or 0
    local n = Note(text, size, pen, w / (1 + abs(turn) * 0.1) - (loop and 66 + w * 0.13 or 0))
    local lw, lh = n.w, n.h
    if loop then lw, lh = Loop(lw, lh) end
    local wide, high = lw * cos(turn) + lh * abs(sin(turn)), lw * abs(sin(turn)) + lh * cos(turn)
    Lay(n, x + wide / 2, y + high / 2, turn, nil, loop)
    return ceil(high)
end
-- What is painted on the paper itself, and the links at the bottom
local PAPER = { { 30, 30, 235, 190 }, { 985, 24, 1174, 168 }, { 1035, 510, 1174, 700 }, { 938, 655, 1174, 780 }, { 18, 540, 136, 760 }, { 120, 60, 570, 166 }, { 636, 706, 940, 768 }, { 140, 734, 575, 768 } }
local SIDES = { { 66, 52, 574, 734 }, { 634, 52, 1160, 734 } }
-- A free place for something so wide and high, anywhere on the spread. Returns its middle
local function Room(dice, wide, high, tries)
    for _ = 1, tries do
        local side = SIDES[dice() < 0.5 and 1 or 2]
        local rx, ry = side[3] - side[1] - wide, side[4] - side[2] - high
        if rx >= 0 and ry >= 0 then
            local x, y = side[1] + dice() * rx, side[2] + dice() * ry
            local free = true
            for _, list in ipairs({ PAPER, busy }) do
                for i = 1, #list do
                    local b = list[i]
                    if x < b[3] + 7 and x + wide > b[1] - 7 and y < b[4] + 5 and y + high > b[2] - 5 then free = false; break end
                end
                if not free then break end
            end
            if free then return x + wide / 2, y + high / 2 end
        end
    end
end
-- Sets a note down wherever there is room, as people do in a book that is not their own: in a corner, between two paragraphs or
-- up the margin, now with a loop round it and now without. The same note always finds the same place on the same page
local WIDTHS = { 130, 170, 215, 270, 340, 420 }
local function Drop(id, text, pen)
    local dice = Dice(id .. text)
    local west = Western(text)
    for size = west and 16 or 13, 9, -1 do
        local widths = { unpack(WIDTHS) }
        while #widths > 0 do
            local w = table.remove(widths, floor(dice() * #widths) + 1)
            if west then
                local loop = dice() < 0.4 and (dice() < 0.5 and "Haand_ring1.tga" or "Haand_ring2.tga") or nil
                if size < 12 then loop = nil end -- on a crowded page the words come first
                local n = Note(text, size, pen, w)
                local nw, nh = n.w, n.h
                if loop then nw, nh = Loop(nw, nh) end
                for _ = 1, 3 do
                    local turn = (dice() - 0.4) * 0.24
                    if dice() < 0.4 then turn = turn / 4 + (dice() < 0.7 and -1 or 1) * math.pi / 2 end
                    local c, s = abs(cos(turn)), abs(sin(turn))
                    local x, y = Room(dice, nw * c + nh * s, nw * s + nh * c, size > 11 and 40 or 150)
                    if x then Lay(n, x, y, turn, nil, loop); return true end
                end
                Forget(n)
            else
                local high, fs = Write(640, 200, w, size, pen.color, text)
                busy[#busy] = nil
                local x, y = Room(dice, w + 24, high, 150) -- printed letters keep further from the edge
                if x then
                    x = x - 12
                    fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", x - w / 2, -(y - high / 2)); Busy(x - w / 2, y - high / 2, w, high)
                    return true
                end
                fs:Hide(); place.text = place.text - 1
            end
        end
    end
end
-- A word one can press. Returns its width
local function Link(x, y, text, click, tip, size)
    local b = Take("link", function()
        local b = CreateFrame("Button", nil, frame.ink)
        b.text = ns.Text(b, 14, INK.link, nil, true)
        b.text:SetPoint("LEFT")
        b.under = ns.Fill(b, INK.link, "ARTWORK", 0, 0.85)
        b.under:SetPoint("BOTTOMLEFT"); b.under:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, 1)
        b:SetScript("OnEnter", function() b.text:SetTextColor(0.08, 0.50, 0.55); if b.tip then ns.Tip(b, b.tip) end end)
        b:SetScript("OnLeave", function() b.text:SetTextColor(b.ink[1], b.ink[2], b.ink[3]); ns.Tip() end)
        b:SetScript("OnClick", function() ns.Fire("sound", "click"); b.click() end)
        return b
    end)
    ns.SetFont(b.text, size or 14, true)
    b.text:SetShadowColor(0, 0, 0, 0)
    b.text:SetText(text)
    b.ink = INK.link
    b.text:SetTextColor(b.ink[1], b.ink[2], b.ink[3])
    b.under:Show()
    b.click, b.tip = click, tip
    local w = ceil(b.text:GetStringWidth())
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, -y); b:SetSize(w, (size or 14) + 5)
    Busy(x, y, w, (size or 14) + 5)
    return w, b
end
local LEVEL = { rule = 1, halo = 2, stroke = 3, tip = 4 } -- textures on the same layer have no fixed order in the game
local function Rule(x, y, w, h, color, alpha, kind)
    kind = kind or "rule"
    local t = Take(kind, function() return frame.ink:CreateTexture(nil, "ARTWORK", nil, LEVEL[kind]) end)
    t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
    for i = 1, 4 do t:SetVertexOffset(i, 0, 0) end
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", x, -y); t:SetSize(w, h)
    return t
end
-- A line from one point to another further down: an upright bar whose lower end is moved sideways
local function Stroke(x1, y1, x2, y2, color, alpha, thick, kind)
    if y2 < y1 then x1, y1, x2, y2 = x2, y2, x1, y1 end
    local high = max(1, y2 - y1)
    local wide = min(12, thick * math.sqrt(1 + ((x2 - x1) / high) ^ 2)) -- a slanting bar would look thinner
    local t = Rule(x1 - wide / 2, y1, wide, high, color, alpha, kind)
    t:SetVertexOffset(2, x2 - x1, 0); t:SetVertexOffset(4, x2 - x1, 0)
    return t
end
-- An arrow whose point stops just short of what it shows, with a pale edge so it can be seen on a dark fish. Returns its parts
local GAP, HEAD, HALF = 4, 9, 3.6
local function Arrow(x1, y1, x2, y2, color)
    local far = max(1, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2))
    local dx, dy = (x2 - x1) / far, (y2 - y1) / far
    local px, py = x2 - dx * GAP, y2 - dy * GAP
    local function Point(size, half, color, kind)
        local bx, by = px - dx * size, py - dy * size
        local lx, ly, rx, ry = bx - math.abs(dy) * half, by + dx * half * (dy < 0 and -1 or 1), bx + math.abs(dy) * half, by - dx * half * (dy < 0 and -1 or 1)
        local t = Rule(px, py, 1, 1, color, 1, kind)
        -- the corners are top left, bottom left, top right and bottom right, each moved from where the small square has it
        local c = dy >= 0 and { { lx, ly }, { px, py }, { rx, ry }, { px, py } } or { { px, py }, { lx, ly }, { px, py }, { rx, ry } }
        local at = { { px, py }, { px, py + 1 }, { px + 1, py }, { px + 1, py + 1 } }
        for i = 1, 4 do t:SetVertexOffset(i, c[i][1] - at[i][1], at[i][2] - c[i][2]) end
        return t
    end
    local ex, ey = px - dx * HEAD * 0.8, py - dy * HEAD * 0.8
    return { Stroke(x1, y1, ex, ey, INK.pale, 0.55, 3.2, "halo"), Stroke(x1, y1, ex, ey, color, 0.9, 1.3, "stroke"), Point(HEAD, HALF, color, "tip") }
end
-- A wide invisible field over the text of a mark. With the mouse on it the other marks step back
local function Spot(x, y, w, h, enter, leave)
    local b = Take("spot", function()
        local b = CreateFrame("Frame", nil, frame.ink)
        b:EnableMouse(true)
        b:SetScript("OnEnter", function() b.enter() end)
        b:SetScript("OnLeave", function() b.leave() end)
        return b
    end)
    b.enter, b.leave = enter, leave
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, -y); b:SetSize(w, h)
end
local function Picture(x, y, w, h, file, color, alpha)
    local t = Take("picture", function() return frame.ink:CreateTexture(nil, "BORDER", nil, 1) end)
    t:SetTexture(ns.MEDIA .. file)
    t:SetTexCoord(0, 1, 0, 1)
    t:SetVertexColor(color and color[1] or 1, color and color[2] or 1, color and color[3] or 1, alpha or 1)
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", x, -y); t:SetSize(w, h)
    Busy(x, y, w, h)
end
local function Icon(x, y, size, icon)
    if not icon then return false end
    local t = Take("icon", function() local t = frame.ink:CreateTexture(nil, "BORDER", nil, 2); t:SetTexCoord(0.08, 0.92, 0.08, 0.92); return t end)
    t:SetTexture(icon)
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", x, -y); t:SetSize(size, size)
    return true
end
-- The fish as it looks in the aquarium
local function Sprite(x, y, w, h, id, stage, dark, click, tip, tip2, most)
    local p = Take("sprite", function()
        local p = CreateFrame("Button", nil, frame.ink)
        p:SetClipsChildren(true)
        p.fish = ns.NewFish(p)
        p.over = ns.Fill(p, INK.head, "BACKGROUND", 1, 0.12); p.over:SetAllPoints(); p.over:Hide()
        p:SetScript("OnEnter", function() p.over:SetShown(p.click ~= nil); if p.tip then ns.Tip(p, p.tip, p.tip2) end end)
        p:SetScript("OnLeave", function() p.over:Hide(); ns.Tip() end)
        p:SetScript("OnClick", function() if p.click then ns.Fire("sound", "click"); p.click() end end)
        return p
    end)
    p.click, p.tip, p.tip2 = click, tip, tip2
    p.over:Hide()
    p:EnableMouse(click ~= nil or tip ~= nil)
    p:ClearAllPoints(); p:SetPoint("TOPLEFT", x, -y); p:SetSize(w, h)
    Busy(x, y, w, h)
    local _, k = ns.Portrait(p.fish, id, ns.Style(id, "nat"), p, dark and SILHOUETTE or nil, most or 2, 0, stage)
    return p, k
end
local function Stamp(x, y, size, top, low, color)
    Picture(x, y, size, size, "Bog_segl.tga", color or INK.line, 0.85)
    local high = Write(x + 14, y, size - 28, 14, color or INK.line, top .. (low and "\n" .. low or ""), "CENTER")
    local fs = pools.text[place.text]
    fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", x + 14, -(y + floor((size - high) / 2)))
end
-- Tries smaller and smaller letters until the column fits. draw(size) returns where it ended
local function Fit(low, draw)
    local before = {}
    for k, v in pairs(place) do before[k] = v end
    local notes, held = #written, #busy
    for size = 17, 11, -1 do
        for k in pairs(pools) do
            for i = (before[k] or 0) + 1, place[k] or 0 do pools[k][i]:Hide() end
            place[k] = before[k]
        end
        for i = #written, notes + 1, -1 do written[i] = nil end
        for i = #busy, held + 1, -1 do busy[i] = nil end
        local y = draw(size)
        if y <= low or size == 11 then return y, size end
    end
end

---------------------------------------------------------------- the pages
local Draw
local function Turn(id, part) shown, leaf = id, part or 1; ns.Fire("sound", "click"); Draw() end

local function Contents()
    local got, all = Book.Count()
    Write(120, 66, 440, 30, INK.title, L("Fiskenes bog", "The Book of Fishes"), "CENTER")
    local h = Write(185, 104, 310, 14, INK.faint, L("%d af %d arter er beskrevet. Fang en art, så får den sin side.", "%d of %d species are described. Catch a species and it gets its page."):format(got, all), "CENTER")
    local function Cells(x0, y0, width, per, ids, cellH)
        local cw = floor(width / per)
        for i, id in ipairs(ids) do
            local id, has = id, Book.Has(id)
            local x, y = x0 + (i - 1) % per * cw, y0 + floor((i - 1) / per) * cellH
            local s = ns.species[id]
            Sprite(x + 2, y, cw - 4, cellH - 30, id, nil, not has, function() Turn(id) end, s.name, has and L("%s fanget", "%s caught"):format(ns.Num((Book.Notes(id)))) or L("Ikke fanget endnu", "Not caught yet"), 1)
            Label(x, y + cellH - 30, cw - 4, 11, has and INK.text or INK.faint, s.name)
        end
        return y0 + ceil(#ids / per) * cellH
    end
    local o = Order()
    local y = 118 + h
    Write(120, y, 440, 16, INK.head, L(CHAPTERS[1][2], CHAPTERS[1][3]), "CENTER")
    y = Cells(76, y + 22, 490, 5, o.F, 96)
    Write(120, y + 2, 440, 16, INK.head, L(CHAPTERS[2][2], CHAPTERS[2][3]), "CENTER")
    Cells(136, y + 24, 430, 4, o.B, 96)
    Write(640, 66, 330, 16, INK.head, L(CHAPTERS[3][2], CHAPTERS[3][3]))
    y = Cells(636, 90, 490, 5, { unpack(o.S, 1, 3) }, 100)
    y = Cells(636, y, 490, 5, { unpack(o.S, 4) }, 100)
    local _, foot = Write(640, y + 10, 290, 13, INK.faint, L("De latinske navne er bogens egne. Steder, opgaver og opskrifter kommer fra spillet. Særkender og slægtninge kommer fra rigtige dyr.",
        "The Latin names are the book's own. Places, quests and recipes come from the game. Peculiarities and relatives come from real animals.")
        .. "\n|cff1f3d85" .. L("Det farvede blæk er kommet til senere, fra flere hænder. Alt i det er ikke bevist. Blyantsnoterne passer.", "The coloured ink was added later, by more than one hand. Not all of it is proven. The notes in pencil are true.") .. "|r")
    for size = 12, 10, -1 do -- it ends above the way to the next page
        if y + 10 + foot:GetStringHeight() <= 734 then break end
        ns.SetFont(foot, size, true); busy[#busy][4] = y + 10 + ceil(foot:GetStringHeight())
    end
end

-- The marks of the drawing that lies on top, in two rows: what sits high on the fish is written above it, the rest below.
-- They are numbered from left to right, and the page on the right uses the same numbers
local function Marks(id, page)
    local by = lore.Marks(id, layer, page)
    table.sort(by, function(a, b) return a[2] < b[2] end)
    local rows, top, n = { {}, {} }, 0, 0
    for _, m in ipairs(by) do if m[2] < 0.5 then top = top + 1 end end
    top = ns.Clamp(top, #by - 3, 3)
    for i, m in ipairs(by) do table.insert(rows[i <= top and 1 or 2], m) end
    for _, row in ipairs(rows) do
        table.sort(row, function(a, b) return a[1] < b[1] end)
        for _, m in ipairs(row) do n = n + 1; m.n = n end
    end
    return rows
end
local AREA = { x = 74, y = 228, w = 490, h = 254 }
local FILE = { fish = "", organs = "_o", bones = "_b" }
local function Engraving(id, page, has)
    local art = lore.facts[id].art
    local w, h
    if art then
        local k = min(AREA.w / art[1], AREA.h / art[2])
        w, h = art[1] * k, art[2] * k
    else w, h = AREA.w * 0.8, AREA.h * 0.7 end
    local x, y = AREA.x + (AREA.w - w) / 2, AREA.y + (AREA.h - h) / 2
    if art then Picture(x, y, w, h, "Bog_" .. id .. (has and FILE[layer] or "") .. ".tga", not has and { 0.13, 0.08, 0.05 } or nil, not has and 0.8 or 1)
    else Sprite(AREA.x, AREA.y, AREA.w, AREA.h, id, 3, not has, nil, nil, nil, 6) end
    if not has or ns.db.bookPlain then return end
    Busy(AREA.x - 10, 170, AREA.w + 12, 366)
    local parts = {}
    for r, row in ipairs(Marks(id, page)) do
        -- every text is only as wide as it needs to be and stands as close to its mark as the others allow
        local most = #row > 3 and floor(AREA.w / #row) - 8 or #row == 3 and 136 or 180
        local at, right = {}, AREA.x + AREA.w
        for i, m in ipairs(row) do
            if m[5] and Western(m[3]) then
                m.pen = PENS[lore.WRITER.joke]
                for size = 13, 9, -1 do
                    m.note = Note(m.n .. ". " .. m[3], size, m.pen, most - 8, true)
                    if m.note.h <= 52 or size == 9 then break end
                    Forget(m.note)
                end
                m.wide = min(most, ceil(m.note.w) + 8)
            else
                local _, fs = Write(AREA.x, AREA.y, most, 13, INK.text, "|cff8a3a1c" .. m.n .. "|r  " .. m[3], "CENTER")
                m.fs, m.wide = fs, min(most, ceil(fs:GetStringWidth()) + 6)
            end
            at[i] = max(x + m[1] * w - m.wide / 2, i > 1 and at[i - 1] + row[i - 1].wide + 8 or AREA.x)
        end
        for i = #row, 1, -1 do at[i] = min(at[i], right - row[i].wide); right = at[i] - 8 end
        for i, m in ipairs(row) do
            local px, py, fs, wide, lx = x + m[1] * w, y + m[2] * h, m.fs, m.wide, at[i]
            local size, high = 13, m.note and ceil(m.note.h) + 2
            if fs then
                fs:SetWidth(wide)
                high = ceil(fs:GetStringHeight())
                while high > 50 and size > 9 do -- a long text in a narrow column
                    size = size - 1
                    ns.SetFont(fs, size, true)
                    high = ceil(fs:GetStringHeight())
                end
            end
            local ly = r == 1 and AREA.y - 8 - high or AREA.y + AREA.h + 12
            if fs then fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", lx, -ly) end
            local arrow = Arrow(ns.Clamp(px, lx + 8, lx + wide - 8), r == 1 and ly + high + 2 or ly - 2, px, py, m.pen and m.pen.color or m[5] and INK.blue or INK.line)
            if fs then arrow[#arrow + 1] = fs else for _, o in ipairs((Lay(m.note, lx + wide / 2, ly + high / 2, 0.025, "CENTER"))) do arrow[#arrow + 1] = o end end
            parts[#parts + 1] = arrow
            local function Fade(alpha)
                for _, other in ipairs(parts) do if other ~= arrow then for _, o in ipairs(other) do o:SetAlpha(alpha) end end end
            end
            Spot(lx, ly, wide, high, function() Fade(0.12) end, function() Fade(1) end)
        end
    end
end
-- Fish, organs or bones, and with or without the marks
local LAYER = { fish = function() return L("Fisken", "The fish") end, organs = function() return L("Organer", "Organs") end, bones = function() return L("Knogler", "Bones") end }
local function Choices(id)
    local row, wide, gap = {}, 0, 18
    local function Put(text, click, lit, tip, dead)
        local w, b = Link(0, 142, text, click, tip, 14)
        if lit or dead then -- where one is, or what cannot be had
            b.under:Hide(); b.ink = lit and INK.title or INK.pale2
            b.text:SetTextColor(b.ink[1], b.ink[2], b.ink[3])
        end
        row[#row + 1] = { b, w }; wide = wide + w + gap
    end
    for _, key in ipairs(lore.LAYERS) do
        local have = lore.HasLayer(id, key)
        Put((key == layer and "•  " or "") .. LAYER[key](), function() if have then layer = key; Draw() end end, key == layer, not have and L("Prøven bestod kun af olie.", "The sample was nothing but oil.") or nil, not have)
    end
    Put(ns.db.bookPlain and L("Vis pile", "Show arrows") or L("Skjul pile", "Hide arrows"), function() ns.db.bookPlain = not ns.db.bookPlain or nil; Draw() end, false, L("Pilene og teksterne på tegningen", "The arrows and texts on the drawing"))
    local x = floor(120 + (440 - wide + gap) / 2)
    for _, e in ipairs(row) do e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT", x, -142); x = x + e[2] + gap end
end

local function Head(id, page, has)
    local _, fs = Write(120, 64, 440, 30, INK.title, ns.species[id].name, "CENTER")
    if fs:GetStringWidth() > 290 then fs:SetPoint("TOPLEFT", 155, -64) end -- a long name keeps clear of the seaweed
    if fs:GetStringHeight() > 40 then ns.SetFont(fs, 23, true) end
    Write(120, 100, 440, 15, INK.faint, lore.facts[id].latin, "CENTER")
    if has and page.kin then
        local _, kin = Write(120, 121, 440, 13, INK.faint, L("Ligner i virkeligheden: %s", "Resembles in real life: %s"):format(page.kin), "CENTER")
        OneLine(kin, 121, 12)
    end
end

local function Locked(step) return L("Skrives, når du har fanget %d.", "Is written once you have caught %d."):format(step) end

-- The right page while the organs or the bones lie on top: what every mark is, and a scribble
local function Inside(id, page)
    local rows = Marks(id, page)
    Write(640, 64, 330, 24, INK.title, layer == "organs" and L("Under skinnet", "Under the skin") or L("Helt ind til benet", "Down to the bone"))
    Fit(690, function(size)
        local y = 108
        for _, row in ipairs(rows) do
            for _, m in ipairs(row) do
                y = y + Write(640, y, y < 170 and 330 or 440, size, INK.head, m.n .. "  " .. m[3]) + 2
                y = y + Write(660, y, y < 170 and 310 or 420, size, INK.text, m[4]) + 12
            end
        end
        return y
    end)
    return { { lore.Scribble(id, layer), lore.WRITER[layer] } }
end

local function PageOne(id, page, has, total)
    Head(id, page, has)
    if has then Choices(id) end
    Engraving(id, page, has)
    if has then
        -- all three at the same scale, so the adult is also the largest on the page
        local ages, low = {}, 2
        for st, b in ipairs({ { 150, 574, 90, 70 }, { 248, 568, 120, 76 }, { 376, 554, 180, 92 } }) do
            local k
            ages[st], k = Sprite(b[1], b[2], b[3], b[4], id, st)
            low = min(low, k)
        end
        for st, p in ipairs(ages) do ns.Portrait(p.fish, id, ns.Style(id, "nat"), p, nil, low, 0, st) end
        local _, line = Write(150, 652, 410, 13, INK.faint, L("Sådan ser den ud i dit akvarie: unge, halvvoksen og voksen.", "This is how it looks in your aquarium: young, half grown and adult."))
        OneLine(line, 652, 12)
    else
        Write(120, 560, 440, 15, INK.text, L("Fang den første, så bliver siden tegnet færdig.", "Catch the first one and the page will be finished."), "CENTER")
    end
    if has and layer ~= "fish" then return Inside(id, page) end
    local sites, zones = Book.Waters(id)
    local parts = { { L("Levested", "Habitat"), page.home .. (zones > 1 and " " .. L("Bogen kender %d fiskesteder i %d zoner.", "The book knows %d fishing spots in %d zones."):format(sites, zones) or "") } }
    if has then
        local other = ns.species[page.like[1]]
        parts[2] = { L("Opførsel", "Behaviour"), page.way }
        parts[3] = { L("Kan forveksles med", "Can be mistaken for"), total >= Book.STEPS[2] and page.like[2] or Locked(Book.STEPS[2]), total < Book.STEPS[2], other and page.like[1] }
        parts[4] = { L("Værd at vide", "Worth knowing"), total >= Book.STEPS[3] and page.odd or Locked(Book.STEPS[3]), total < Book.STEPS[3] }
    end
    -- what somebody taped in, and in pencil when and where it bites, stand under one of the first three texts and turn either way
    local dice = Dice("find" .. id)
    local under, right, lean = floor(dice() * 3) + 1, dice() < 0.5, (dice() - 0.4) * 0.12
    Fit(580, function(size)
        local y = 70
        for i, p in ipairs(parts) do
            y = y + Write(640, y, 330, size + 1, INK.head, p[1]) + 3
            local w = y < 170 and 330 or has and 440 or 480
            local pic = p[4] and not p[3]
            if pic then Sprite(640, y, 92, 54, p[4], nil, not Book.Has(p[4]), function() Turn(p[4]) end, ns.species[p[4]].name, L("Slå op", "Turn to its page"), 2) end
            local high = Write(pic and 742 or 640, y, pic and 338 or w, size, p[3] and INK.faint or INK.text, p[2])
            if i == 4 and has and not p[3] then -- somebody found this worth a mark
                Mark("Haand_klamme.tga", 628, y + high / 2, 16, high + 10, 0, PENS.pencil.color, 0.75)
            end
            y = y + max(high, pic and 54 or 0) + 14
            if i == under and has then
                local flip = right and y > 176
                Picture(flip and 1000 or 640, y - 4, 76, 76, "Bog_" .. id .. "_t.tga")
                local low = Scrawl(flip and 640 or 728, y - 6, 352, size, PENS.pencil, lore.Bite(id), lean)
                y = y + max(72, low) + 8
            end
        end
        return y
    end)
    local x = 660
    if total >= Book.STEPS[1] then Stamp(x, 600, 96, ns.Num(total), L("fanget", "caught")); x = x + 104 end
    if total >= Book.STEPS[3] then Stamp(x, 612, 96, L("Kender", "Expert"), nil, { 0.47, 0.30, 0.04 }); x = x + 104
    elseif total >= Book.STEPS[2] then Stamp(x, 612, 96, L("Øvet", "Skilled"), nil, { 0.36, 0.38, 0.40 }); x = x + 104 end
    local loose = lore.Loose(id)
    return has and { loose[1], id % 5 > 1 and loose[2] or nil }
end

local BONUS = {
    ap = function(n) return L("+%d angrebskraft i 15 minutter", "+%d Attack Power for 15 minutes"):format(n) end,
    sp = function(n) return L("+%d magiskade i 15 minutter", "+%d Spell Damage for 15 minutes"):format(n) end,
    fish = function(n) return L("+%d i fiskeri i 15 minutter", "+%d Fishing for 15 minutes"):format(n) end,
    crit = function(n) return L("+%d %% chance for kritisk træf i 15 minutter", "+%d%% critical strike chance for 15 minutes"):format(n) end,
    armor = function(n) return L("+%d rustning i 15 minutter", "+%d Armor for 15 minutes"):format(n) end,
}
local BAIT = { { 6529, "Shiny Bauble", 25 }, { 6530, "Nightcrawlers", 50 }, { 6532, "Bright Baubles", 75 }, { 6533, "Aquadynamic Fish Attractor", 100 } }

local function Names(list)
    local out = {}
    for i, e in ipairs(list) do out[i] = ItemName(e[1], e[2]) end
    return table.concat(out, ", ")
end

local function PageTwo(id, page, has, total, best, zones)
    local facts = lore.facts[id]
    Write(120, 64, 440, 24, INK.title, L("Nytte og agn", "Uses and bait"), "CENTER")
    Fit(690, function(size)
        local y = 144
        local function Entry(item, name, text)
            local wide = Icon(130, y + 2, 36, ItemIcon(item))
            local x = wide and 176 or 130
            local h = Write(x, y, 570 - x, size, INK.head, ItemName(item, name)) + 2
            h = h + Write(x, y + h, 570 - x, size - 1, INK.text, text)
            y = y + max(h, 40) + 12
        end
        local cook, oil = facts.cook, facts.oil
        if cook then
            local text = L("Madlavning %d.", "Cooking %d."):format(cook[1])
            if cook[4] then text = text .. " " .. BONUS[cook[4]](cook[5]) .. "." end
            if cook[6] then text = text .. " " .. L("Laves sammen med %s.", "Made with %s."):format(Names(cook[6])) end
            Entry(cook[2], cook[3], text)
        end
        if oil then
            Entry(oil[2], oil[3], L("Alkymi %d. Kræver %d fisk.", "Alchemy %d. Takes %d fish."):format(oil[1], oil[4]) .. " " .. L("Bruges i %s.", "Used in %s."):format(Names(facts.brews)))
        elseif facts.brews then Entry(facts.brews[1][1], facts.brews[1][2], L("Alkymi. Fisken bruges, som den er.", "Alchemy. The fish is used as it is.")) end
        if page.use then y = y + Write(130, y, 440, size, INK.text, page.use) + 14 end
        if not cook and not oil and not facts.brews and not page.use then y = y + Write(130, y, 440, size, INK.text, L("Der kendes ingen opskrift med den.", "No recipe with it is known.")) + 14 end
        y = y + Write(130, y, 440, size + 1, INK.head, L("Agn", "Bait")) + 3
        y = y + Write(130, y, 440, size, INK.text, L("Agn vælger ikke fisken. Det gør dig dygtigere, så færre slipper væk.", "Bait does not choose the fish. It makes you more skilled, so fewer get away.")) + 6
        for _, b in ipairs(BAIT) do
            local x = Icon(130, y, 18, ItemIcon(b[1])) and 156 or 130
            y = y + max(20, (Write(x, y + 1, 410, size - 1, INK.text, ItemName(b[1], b[2]) .. "  +" .. b[3]))) + 3
        end
        local kin = Variants(id)
        if #kin > 0 then
            y = y + 12
            y = y + Write(130, y, 440, size + 1, INK.head, L("Pragteksemplarer", "Prize specimens")) + 4
            local per, high = 5, 0
            for i, v in ipairs(kin) do
                local got = ns.db.album[v] ~= nil
                if i > 1 and (i - 1) % per == 0 then y, high = y + high, 0 end
                Sprite(130 + (i - 1) % per * 88, y, 84, 50, v, nil, not got, nil, ns.species[v].name, got and L("%s fanget", "%s caught"):format(ns.Num(ns.Caught(v))) or L("Ikke fanget endnu", "Not caught yet"), 1)
                high = max(high, 56 + Write(130 + (i - 1) % per * 88, y + 50, 84, 11, got and INK.text or INK.faint, ns.species[v].name, "CENTER"))
            end
            y = y + high
        end
        return y
    end)

    Write(640, 64, 330, 24, INK.title, L("Dine feltnoter", "Your field notes"))
    Fit(560, function(size)
        local y = 108
        local function Line(text, faint) y = y + Write(640, y, y < 170 and 330 or 480, size, faint and INK.faint or INK.text, text) + 5 end
        local function Title(text) y = y + 9; y = y + Write(640, y, 330, size + 1, INK.head, text) + 4 end
        if total == 0 then Line(L("Ingen fanget endnu.", "None caught yet."), true)
        else
            Line(L("%s fanget", "%s caught"):format(ns.Num(total)) .. (best > 0 and " · " .. L("tungeste %s", "heaviest %s"):format(ns.Weight(best)) or ""))
            local day, zone = nil, nil
            if ns.albumPlus then day, zone = ns.albumPlus.LastCatch(id) end
            if day then Line(L("Senest %s", "Latest %s"):format(ns.albumPlus.FormatDay(day)) .. (zone and zone ~= "?" and ", " .. ns.ZoneLabel(zone) or "")) end
            for i = 1, min(4, #zones) do Line("·  " .. (zones[i][1] == "?" and L("Ukendt sted", "Unknown location") or ns.ZoneLabel(zones[i][1])) .. ": " .. ns.Num(zones[i][2])) end
        end
        local hours, n = Book.Hours(id)
        if n > 0 then
            Title(L("Døgnet rundt", "Around the clock"))
            local most = max(unpack(hours))
            for i = 1, 4 do
                local x, high = 640 + (i - 1) * 92, floor(46 * hours[i] / most + 0.5)
                Rule(x, y + 46, 80, 1, INK.faint, 0.6)
                if high > 0 then Rule(x + 12, y + 46 - high, 56, high, i == 2 and { 0.80, 0.58, 0.22 } or i == 3 and { 0.74, 0.44, 0.16 } or { 0.33, 0.33, 0.44 }, 0.8) end
                Write(x, y + 50, 80, 11, INK.faint, ("%02d–%02d"):format((i - 1) * 6, i * 6), "CENTER")
            end
            y = y + 68
        end
        local _, _, known = Book.Waters(id)
        if #known > 0 then
            Title(L("Find den her", "Find it here"))
            local x = 640
            for i = 1, min(6, #known) do
                local zone = known[i][1]
                local w = Link(x, y, ns.ZoneLabel(zone), function() if ns.extras.OpenZone(zone) then Book.Hide() end end, L("Åbn i feltguiden", "Open in the field guide"), size - 1)
                x = x + w + 14
                if i < min(6, #known) and x > 960 then x, y = 640, y + size + 9 end
            end
            y = y + size + 9
        end
        Title(L("Din egen note", "Your own note"))
        local note = ns.db.bookNotes and ns.db.bookNotes[id]
        if note then
            local parts = note:gsub("%S+", function(word) -- a word longer than the line is written in parts
                local out, n = "", 0
                for letter in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
                    if n == 28 then out, n = out .. " ", 0 end
                    out, n = out .. letter, n + 1
                end
                return out
            end)
            y = y + Scrawl(640, y, 480, size, PENS.pencil, parts, 0.02) + 5
        end
        Link(640, y, note and L("Ret noten", "Edit the note") or L("Skriv en note", "Write a note"), function()
            ns.extras.EditText(ns.species[id].name, note, 160, function(value)
                ns.db.bookNotes = ns.db.bookNotes or {}
                ns.db.bookNotes[id] = value
                if not next(ns.db.bookNotes) then ns.db.bookNotes = nil end
                Draw()
            end)
        end, nil, size - 1)
        return y + 20
    end)
    local s = ns.species[id]
    if best > 0 and s.max and best >= s.max * 0.95 then Stamp(660, 606, 96, L("Nær rekord", "Near record")) end
    if not has then return end
    local x, y = Room(Dice("sketch" .. id), 188, 141, 40)
    Picture((x or 856) - 94, (y or 634) - 70, 188, 141, "Skitse_" .. lore.Under(id).sketch .. ".tga")
    local loose = lore.Loose(id)
    return { loose[3], id % 5 <= 1 and loose[2] or nil }
end

function Draw()
    if not frame or not frame:IsShown() then return end
    ns.CheckFont()
    for _, pool in pairs(pools) do for _, o in ipairs(pool) do o:Hide() end end
    place = {}
    for i = #written, 1, -1 do written[i] = nil end
    for i = #busy, 1, -1 do busy[i] = nil end
    ns.Tip()
    local page = shown and lore.Page(shown)
    if not page then shown = nil end
    if shown and not lore.HasLayer(shown, layer) then layer = "fish" end
    if page then
        local has = Book.Has(shown)
        local total, best, zones = Book.Notes(shown)
        local notes
        if leaf == 1 then notes = PageOne(shown, page, has, total) else notes = PageTwo(shown, page, has, total, best, zones) end
        for _, n in ipairs(notes or {}) do Drop(shown, n[1], PENS[n[2]]) end
        local dice = Dice("blot" .. shown .. layer .. leaf)
        if has and dice() < 0.3 then
            local size = 26 + dice() * 24
            local x, y = Room(dice, size, size, 20)
            if x then Mark("Haand_klat.tga", x, y, size, size, dice() * 6, PENS[({ "a", "m", "k", "f" })[floor(dice() * 4) + 1]].color, 0.7) end
        end
    else Contents() end
    local all, at = Order(), 0
    for i, id in ipairs(all) do if id == shown then at = i end end
    local before, after
    if shown then
        if leaf == 2 then before = { ns.species[shown].name, shown, 1 } elseif at > 1 then before = { ns.species[all[at - 1]].name, all[at - 1], 2 } end
        if leaf == 1 then after = { L("Nytte og feltnoter", "Uses and field notes"), shown, 2 } elseif at < #all then after = { ns.species[all[at + 1]].name, all[at + 1], 1 } end
    else after = { ns.species[all[1]].name, all[1], 1 } end
    if before then Link(150, 742, "«  " .. before[1], function() Turn(before[2], before[3]) end) end
    if after then
        local w = Link(0, 742, after[1] .. "  »", function() Turn(after[2], after[3]) end)
        local b = pools.link[place.link]
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 930 - w, -742)
    end
    if shown then
        local w = Link(0, 742, L("Indhold", "Contents"), function() Turn(nil) end)
        local b = pools.link[place.link]
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 566 - w, -742)
        if leaf == 1 and ns.SetFishingTarget then
            local on = ns.db.fishingTarget == shown
            Link(640, 714, on and L("Fjern målfisk", "Clear target fish") or L("Gør til målfisk", "Set as target fish"), function() ns.SetFishingTarget(not on and shown or nil); Draw() end)
        end
    end
end

---------------------------------------------------------------- the window
local function Fitting()
    local w, h = GetPhysicalScreenSize()
    return 768 / h * min(max(1, ns.unit), h * 0.96 / HIGH, w * 0.98 / WIDE)
end
-- Escape closes the book and nothing behind it. In a fight an addon must let go of the keys.
-- There the book stands on the game's own list of what Escape closes instead
local listed
function Book.Keys(fight)
    if not frame then return end
    local locked = fight or InCombatLockdown()
    if locked and frame:IsShown() and not listed then listed = true; tinsert(UISpecialFrames, "GillMatesBook")
    elseif not locked and listed then
        listed = nil
        for i = #UISpecialFrames, 1, -1 do if UISpecialFrames[i] == "GillMatesBook" then table.remove(UISpecialFrames, i) end end
    end
    ns.CatchEscape(frame, not fight and not InCombatLockdown() and frame:IsShown() and Book.Hide or nil)
end
-- The book lies where it was last put down: its middle as a part of the screen, so a new scale or screen does not lose it
local function Lie()
    local at = ns.db.opts.bookAt
    frame:ClearAllPoints()
    if not at then frame:SetPoint("CENTER") return end
    local k = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", at[1] * UIParent:GetWidth() * k, at[2] * UIParent:GetHeight() * k)
end
local function PutDown()
    frame:StopMovingOrSizing()
    local x, y = frame:GetCenter()
    if not x then return end
    local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    ns.db.opts.bookAt = { ns.Clamp(x * k / UIParent:GetWidth(), 0, 1), ns.Clamp(y * k / UIParent:GetHeight(), 0, 1) }
    Lie()
end

local function Build()
    frame = CreateFrame("Frame", "GillMatesBook", UIParent)
    Book.frame = frame
    frame:SetIgnoreParentScale(true)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetSize(WIDE, HIGH)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function() if not InCombatLockdown() then frame:StartMoving() end end)
    frame:SetScript("OnDragStop", PutDown)
    frame:Hide()
    local side = frame:CreateTexture(nil, "BACKGROUND")
    side:SetTexture(ns.MEDIA .. "Bog_side.tga")
    side:SetAllPoints()
    frame.ink = CreateFrame("Frame", nil, frame)
    frame.ink:SetAllPoints()
    pools, place = { text = {}, word = {}, mark = {}, link = {}, rule = {}, halo = {}, stroke = {}, tip = {}, spot = {}, picture = {}, icon = {}, sprite = {} }, {}
    frame.shut = ns.Button(frame, 15, true)
    frame.shut:SetFrameLevel(frame.ink:GetFrameLevel() + 20)
    frame.shut.Set("×", function() Book.Hide() end, { tip = L("Luk", "Close") })
    frame.shut:SetSize(28, 26); frame.shut:SetPoint("TOPRIGHT", -16, -14)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, d)
        local all, at = Order(), 0
        for i, id in ipairs(all) do if id == shown then at = i end end
        local step = (shown and (at - 1) * 2 + leaf or 0) - d
        if step < 0 or step > #all * 2 then return end
        if step == 0 then Turn(nil) else Turn(all[floor((step + 1) / 2)], (step - 1) % 2 + 1) end
    end)
    frame:SetScript("OnHide", function() Book.Keys(true); ns.Tip(); if ns.extras then ns.extras.HideEditor() end end)
end

function Book.IsShown() return frame ~= nil and frame:IsShown() end
function Book.Hide() if frame then frame:Hide() end end
-- Without a species the book opens where it was left
function Book.Open(id, contents)
    if ns.window.immersive or ns.window.resting or ns.window.photo then return false end
    if not frame then Build() end
    if id then
        local page = Book.PageOf(id)
        if not page then return false end
        shown, leaf = page, 1
    elseif contents then shown, leaf = nil, 1 end
    ns.db.bookOffer = 1 -- it is known now
    frame:SetScale(Fitting())
    Lie()
    frame:Show()
    Draw()
    Book.Keys()
    return true
end
function Book.Toggle() if Book.IsShown() then Book.Hide() else Book.Open() end end
function Book.At() return shown, leaf, layer end

-- The hands are read from the disk at once: a word measured before its letters are there would get the wrong width
local warm = CreateFrame("Frame", nil, UIParent)
warm:SetSize(1, 1); warm:SetPoint("TOPLEFT"); warm:SetAlpha(0)
for _, pen in pairs(PENS) do
    local fs = warm:CreateFontString(nil, "ARTWORK")
    fs:SetPoint("TOPLEFT")
    if fs:SetFont(ns.MEDIA .. pen.file, 14, "") ~= false then fs:SetText("Aa") end
end

for _, e in ipairs({ "catch", "size", "fishingTarget" }) do
    ns.On(e, function()
        if not Book.IsShown() then return end
        if e == "size" then frame:SetScale(Fitting()); Lie() end
        Draw()
    end)
end

---------------------------------------------------------------- word of the book
-- Once, when logging in with a catch behind you: that there is a book. A catch has cards enough of its own
function Book.Offer()
    local db = ns.db
    if db.bookOffer or db.casts == 0 and #db.fish == 0 then return end
    db.bookOffer = 1
    if not db.opts.toast then
        print("|cff5cbfe0GillMates|r: " .. L("Dine fisk har fået en bog. Skriv /gillmates bog.", "Your fish have a book now. Type /gillmates book."))
        return
    end
    ns.Toast({ f = { id = 6291, sk = "nat" }, top = L("Dine fisk har fået en bog", "Your fish have a book now"), name = L("Fiskenes bog", "The Book of Fishes"), life = 14, prio = 0,
        sub = L("Hver art får sin egen side", "Every species gets its own page"), hint = L("Klik for at åbne det", "Click to open it"), click = function() Book.Open() end })
end
function Book.Caught(id, n)
    local db = ns.db
    local page = Book.PageOf(id)
    if not page or db.opts.calm or Book.IsShown() then return end
    local total = Book.Notes(page)
    for i = 2, #Book.STEPS do
        local step = Book.STEPS[i]
        if total >= step and total - (n or 1) < step then
            ns.Toast({ f = { id = page, sk = "nat" }, top = L("Ny tekst i Fiskenes bog", "New text in The Book of Fishes"), name = ns.species[page].name, life = 8, prio = 1,
                sub = L("%s fanget", "%s caught"):format(ns.Num(total)), hint = L("Klik for at læse siden", "Click to read the page"), click = function() Book.Open(page) end })
        end
    end
end
ns.On("catch", function(...) Book.Caught(...) end)
