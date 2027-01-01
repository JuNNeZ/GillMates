-- A copy of the whole collection as text: for another computer or account, or to keep somewhere safe.
-- The text is only read as data, never run. The collection it replaces is kept for two weeks.
local _, ns = ...
local L, C = ns.L, ns.COLOR
local floor = math.floor
local M = {}
ns.copy = M
local MARK, DEEP, KEEP = "GM1", 24, 14 * 86400

local function Finite(n) return type(n) == "number" and n == n and n > -math.huge and n < math.huge end
local function Integer(n, low, high) return Finite(n) and n == floor(n) and n >= low and n <= high end

---------------------------------------------------------------- tables to text and back
local function Write(v, out, depth)
    local t = type(v)
    if t == "number" then
        assert(Finite(v))
        out[#out + 1] = ("n%.17g;"):format(v)
    elseif t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
    elseif t == "boolean" then out[#out + 1] = v and "y" or "x"
    elseif t == "table" then
        assert(depth < DEEP)
        out[#out + 1] = "{"
        for k, item in pairs(v) do
            local a, b = type(k), type(item)
            if (depth > 0 or k ~= "before") and (a == "number" or a == "string") and (b == "number" or b == "string" or b == "boolean" or b == "table") then
                Write(k, out, depth + 1)
                Write(item, out, depth + 1)
            end
        end
        out[#out + 1] = "}"
    end
end
local function Read(text, at, depth)
    local c = text:sub(at, at)
    if c == "n" then
        local stop = assert(text:find(";", at, true))
        local n = tonumber(text:sub(at + 1, stop - 1))
        assert(Finite(n))
        return n, stop + 1
    elseif c == "s" then
        local _, stop, n = text:find("^(%d+):", at + 1)
        n = assert(tonumber(n))
        assert(stop + n <= #text)
        return text:sub(stop + 1, stop + n), stop + n + 1
    elseif c == "y" or c == "x" then return c == "y", at + 1
    end
    assert(c == "{" and depth < DEEP)
    local out = {}
    at = at + 1
    while text:sub(at, at) ~= "}" do
        local k, v
        k, at = Read(text, at, depth + 1)
        assert((type(k) == "number" or type(k) == "string") and out[k] == nil)
        v, at = Read(text, at, depth + 1)
        out[k] = v
    end
    return out, at + 1
end
local function Sum(text)
    local a, b = 1, 0
    for i = 1, #text do a = (a + text:byte(i)) % 65521; b = (b + a) % 65521 end
    return ("%04x%04x"):format(b, a)
end

function M.Can()
    return C_EncodingUtil and type(C_EncodingUtil.CompressString) == "function" and type(C_EncodingUtil.EncodeBase64) == "function"
        and type(C_EncodingUtil.DecodeBase64) == "function" and type(C_EncodingUtil.DecompressString) == "function"
end
function M.Text()
    if not M.Can() then return end
    ns.sand.Keep()
    local out = {}
    if not pcall(Write, ns.db, out, 0) then return end
    local fine, text = pcall(function() return C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(table.concat(out))) end)
    if not fine or type(text) ~= "string" then return end
    text = MARK .. ":" .. Sum(text) .. ":" .. text
    return M.Load(text) and text or nil -- a copy that cannot be read again is worse than none
end

---------------------------------------------------------------- is it a collection?
local function MatchesDefaults(record, defaults)
    if type(record) ~= "table" then return false end
    for key, example in pairs(defaults) do
        local value = record[key]
        if value ~= nil and (type(value) ~= type(example) or type(example) == "number" and not Finite(value)) then return false end
    end
    return true
end
local function Numbers(record, keys, optional)
    if type(record) ~= "table" then return false end
    for _, key in ipairs(keys) do
        if not (optional and record[key] == nil) and not Finite(record[key]) then return false end
    end
    return true
end
local function Array(list, check)
    if type(list) ~= "table" then return false end
    local size, count = #list, 0
    for k, item in pairs(list) do
        if not Integer(k, 1, size) or not check(item) then return false end
        count = count + 1
    end
    return count == size
end
local function CounterMap(list, keyType)
    if type(list) ~= "table" then return false end
    for k, n in pairs(list) do
        if type(k) ~= keyType or not Finite(n) or n < 0 then return false end
    end
    return true
end

local function CatchLog(seen)
    if type(seen) ~= "table" then return false end
    for id, waters in pairs(seen) do
        if not Integer(id, 1, math.huge) or type(waters) ~= "table" then return false end
        for water, record in pairs(waters) do
            if type(water) ~= "string" or not Numbers(record, { 1, 2 }) or record[1] < 0 or record[2] < 0 then return false end
        end
    end
    return true
end
local function FishID(f)
    return type(f) == "table" and Integer(f.id, 1, math.huge) and Integer(f.u, 1, math.huge)
end
local function Fish(f)
    return FishID(f) and Integer(f.lv, 1, 10) and Numbers(f, { "xp", "fd", "pa" })
        and Numbers(f, { "w", "pal", "st", "tr" }, true) and (f.tr == nil or ns.TRAITS[f.tr] ~= nil)
        and (f.tank == nil or f.tank == "F" or f.tank == "S")
        and type(f.sk) == "string" and (f.name == nil or type(f.name) == "string")
        and (f.z == nil or type(f.z) == "string") and (f.note == nil or type(f.note) == "string")
end
local function Decoration(d)
    -- Upgrade fills missing positions and sets aside unknown decoration keys.
    return type(d) == "table" and type(d.k) == "string" and Numbers(d, { "r" }, true)
        and (d.o == nil or d.o == "f" or d.o == "r" or d.o == "l")
end
local function Jobs(jobs)
    if type(jobs) ~= "table" or type(jobs.day) ~= "string" then return false end
    for i = 1, 3 do
        local job = jobs[i]
        if not Numbers(job, { "j", "n" }) or not Numbers(job, { "goal" }, true) or job.seen ~= nil and type(job.seen) ~= "table" then return false end
        local definition = ns.JOBS[job.j]
        if not definition or job.k ~= definition[1] or job.n < 0 then return false end
    end
    return jobs.kinds == nil or type(jobs.kinds) == "table"
end
local function Tank(tank, defaults)
    if not MatchesDefaults(tank, defaults) or type(tank.algae) ~= "table" or type(tank.theme) ~= "string"
        or not Finite(tank.size) or not Finite(tank.growth) or tank.growth < 0 or tank.growth >= 1
        or not Numbers(tank, { "band", "crab", "eat", "scrape", "turn" }, true) then return false end
    for i = 1, ns.COLS * ns.ROWS do if not Finite(tank.algae[i]) then return false end end
    if not Array(tank.algae, Finite) or #tank.algae ~= ns.COLS * ns.ROWS or not Array(tank.decor, Decoration)
        or not Array(tank.pearls, function(pearl) return Numbers(pearl, { "x", "y", "g" }) end)
        or not Array(tank.snails, function(snail)
            return type(snail) == "table" and type(snail.k) == "string"
                and Numbers(snail, { "x", "y" }) and Numbers(snail, { "tx", "ty", "eat" }, true)
        end) then return false end
    local finds = tank.finds
    if finds == nil then return true end
    if type(finds) ~= "table" or type(finds.day) ~= "string" then return false end
    for i = 1, 3 do
        local find = finds[i]
        if type(find) ~= "table" or not Integer(find.x, 0, 319) or not Finite(find.deep)
            or (find.k ~= "skal" and find.k ~= "perle") then return false end
    end
    return finds[4] == nil
end
local function Options(opts, defaults)
    return MatchesDefaults(opts, defaults)
        and (opts.small == nil or Integer(opts.small, 1, 4))
        and (opts.bigAt == nil or Numbers(opts.bigAt, { 1, 2 }))
        and (opts.smallAt == nil or Numbers(opts.smallAt, { 1, 2 }))
        and (opts.bookAt == nil or Numbers(opts.bookAt, { 1, 2 }))
end
local function Journal(book)
    return type(book) == "table" and type(book.passes) == "table" and type(book.fish) == "table" and type(book.places) == "table"
        and type(book.exhibit) == "table" and type(book.exhibit.fish) == "table"
end
local function AlbumDetails(album)
    if type(album) ~= "table" or type(album.catches) ~= "table" or type(album.milestones) ~= "table" then return false end
    for _, record in pairs(album.catches) do
        if type(record) ~= "table" or not CounterMap(record.zones, "string") then return false end
    end
    return true
end
local function Sound(db)
    if type(db) ~= "table" then return false end
    local defaults = ns.NewDB()
    if not MatchesDefaults(db, defaults) or not Numbers(db, { "casts", "pearls", "level" })
        or not Integer(db.level, 1, math.huge) or type(db.tanks) ~= "table"
        or (db.view ~= nil and db.view ~= "F" and db.view ~= "S")
        or (db.opts ~= nil and not Options(db.opts, defaults.opts))
        or not Array(db.fish, Fish) or not CatchLog(db.seen)
        or not Tank(db.tanks.F, defaults.tanks.F) or not Tank(db.tanks.S, defaults.tanks.S)
        or not (db.jobs == nil or Jobs(db.jobs)) then return false end
    if db.recent and not Array(db.recent, function(item)
        return Numbers(item, { "id", "n" }) and Numbers(item, { "w" }, true) and type(item.z) == "string"
    end) then return false end
    if type(db.album) ~= "table" then return false end
    for id, ranks in pairs(db.album) do
        if not Integer(id, 1, math.huge) or not Numbers(ranks, { 1, 2, 3, 4, 5 }) then return false end
    end
    for _, key in ipairs({ "free", "store", "shells", "themeGoals", "prizes", "sights", "animals", "hook" }) do
        if db[key] ~= nil and not CounterMap(db[key], (key == "free" or key == "hook") and "number" or "string") then return false end
    end
    if db.prizes and not Numbers(db.prizes, { "species", "skins" }) then return false end
    if db.albumPlus ~= nil and not AlbumDetails(db.albumPlus) then return false end
    if db.fieldBook ~= nil and not Journal(db.fieldBook) then return false end
    if db.guests ~= nil and not Array(db.guests, function(guest)
        return Numbers(guest, { "d" }) and type(guest.n) == "string" and (guest.t == nil or type(guest.t) == "string")
    end) then return false end
    for key, level in pairs(db.gear or {}) do
        if type(key) ~= "string" or not Integer(level, 0, ns.gear[key] and #ns.gear[key].price or math.huge) then return false end
    end
    for id, name in pairs(db.mystery or {}) do
        if not Integer(id, 1, math.huge) or (name ~= false and type(name) ~= "string") then return false end
    end
    if db.eggs and (type(db.eggs.found) ~= "table" or not Numbers(db.eggs, { "duck" })
        or not Numbers(db.eggs.wait, { "murloc", "duck", "old" })) then return false end
    if db.month and (not Numbers(db.month, { "n" }) or type(db.month.key) ~= "string" or type(db.month.k) ~= "string") then return false end
    local lost = db.lost
    if lost ~= nil then
        if type(lost) ~= "table" or lost.seen and not CatchLog(lost.seen) then return false end
        if lost.fish and not Array(lost.fish, function(f)
            if not FishID(f) then return false end
            return not (ns.species[f.id] or (db.mystery or {})[f.id] ~= nil) or Fish(f)
        end) then return false end
        if lost.decor and (type(lost.decor) ~= "table" or lost.decor.F and not Array(lost.decor.F, Decoration)
            or lost.decor.S and not Array(lost.decor.S, Decoration)) then return false end
    end
    return true
end
function M.Load(text)
    if type(text) ~= "string" or not M.Can() then return end
    local sum, body = text:gsub("%s", ""):match("^" .. MARK .. ":(%x%x%x%x%x%x%x%x):(.+)$")
    if not sum or Sum(body) ~= sum then return end
    local ok, db = pcall(function()
        local raw = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(body))
        local out, at = Read(raw, 1, 0)
        if at == #raw + 1 and Sound(out) then return out end
    end)
    if ok then return db end
end

-- Puts another collection in place of this one, which can be taken back. The ones replaced earlier wait behind it, in
-- before.older, so a second copy never throws the first collection away: undoing goes through them one at a time.
local WAITING = 3
local function Fresh(b, now)
    if type(b) ~= "table" or type(b.db) ~= "table" or not Finite(b.at) then return false end
    local age = now - b.at
    return age >= 0 and age <= KEEP
end
function M.Replace(db, back)
    local old, now = ns.db, GetServerTime()
    if db == old or not Sound(db) then return false end
    local waiting = {}
    local function Add(b) if #waiting < WAITING + 1 and Fresh(b, now) and b.db ~= db and b.db ~= old then waiting[#waiting + 1] = { db = b.db, at = b.at } end end
    if type(old.before) == "table" then
        Add(old.before)
        if type(old.before.older) == "table" then for _, b in ipairs(old.before.older) do Add(b) end end
    end
    -- When there are too many, the oldest copy goes. A collection that did not come from a copy stays.
    while #waiting >= WAITING do
        local out
        for i, b in ipairs(waiting) do
            local o = waiting[out]
            if not o or (b.db.copied and 1 or 0) > (o.db.copied and 1 or 0) or b.db.copied == o.db.copied and b.at < o.at then out = i end
        end
        table.remove(waiting, out)
    end
    if not back then db.copied = true end
    old.before, old.time = nil, now
    waiting[#waiting + 1] = { db = old, at = now }
    if not back then table.insert(waiting, 1, table.remove(waiting)) end -- going back, the one put aside now is the last in line
    local first = table.remove(waiting, 1)
    first.older = waiting[1] and waiting or nil
    db.before, db.time = first, now
    GillMatesDB = db
    ReloadUI()
    return true
end
function M.Tidy()
    local b, now, older = ns.db.before, GetServerTime(), {}
    if type(b) == "table" and type(b.older) == "table" then
        for _, o in ipairs(b.older) do if Fresh(o, now) then older[#older + 1] = o end end
    end
    if not Fresh(b, now) then b = table.remove(older, 1) end
    if b then b.older = older[1] and older or nil end
    ns.db.before = b
    return b
end

---------------------------------------------------------------- the box with the text
local box
local U = ns.U
local function Say(text) -- the box grows with the text above the field
    box.label:SetText(text)
    box:SetSize(U(460), math.max(U(150), math.ceil(box.label:GetStringHeight()) + U(90)))
end
local function Open(title, text, word, done)
    if not box then
        local p = CreateFrame("Frame", nil, UIParent)
        box = p
        p:SetIgnoreParentScale(true)
        p:SetFrameStrata("DIALOG")
        p:EnableMouse(true)
        p:SetPoint("CENTER")
        ns.Box(p, C.deep, C.gold, C.woodDark)
        p.label = ns.Text(p, 14)
        p.label:SetPoint("TOPLEFT", U(12), -U(10))
        p.label:SetWidth(U(436))
        p.edit = CreateFrame("EditBox", nil, p)
        ns.SetFont(p.edit, 14)
        p.edit:SetTextColor(1, 1, 1)
        p.edit:SetAutoFocus(false)
        p.edit:SetMaxLetters(0)
        p.edit:SetPoint("BOTTOMLEFT", U(12), U(46))
        p.edit:SetSize(U(436), U(26))
        ns.Fill(p.edit, C.ink):SetAllPoints()
        p.ok, p.close = ns.Button(p), ns.Button(p)
        p.close:SetPoint("BOTTOMLEFT", U(12), U(12))
        p.ok:SetPoint("LEFT", p.close, "RIGHT", U(6), 0)
        p.edit:SetScript("OnEscapePressed", function() p:Hide() end)
        p:SetScript("OnHide", function() p.edit:ClearFocus(); p.edit:SetText("") end)
    end
    box:SetScale(ns.window.Scale())
    Say(title)
    box.edit:SetText(text or "")
    box.close:SetSize(box.close.Set(L("Luk", "Close"), function() box:Hide() end), U(24))
    box.ok:SetShown(done ~= nil)
    if done then box.ok:SetSize(box.ok.Set(word, function() done(box.edit:GetText()) end, { kind = "main" }), U(24)) end
    box:Show()
    box.edit:SetFocus()
    if text then box.edit:HighlightText() end
end
function M.Hide() if box then box:Hide() end end

local function Paste()
    Open(L("Sæt teksten fra din kopi ind her.", "Paste the text of your copy here."), nil, L("Læs kopien", "Read the copy"), function(text)
        local db = M.Load(text)
        if not db then
            Say(L("Teksten kan ikke læses. Har du fået det hele med?", "This text cannot be read. Is all of it there?"))
            return
        end
        Open(L("Kopien har %d fisk og %s fangster. Den erstatter alt, hvad du har her. Du kan fortryde i to uger.", "The copy holds %d fish and %s catches. It replaces everything you have here. You can undo for two weeks."):format(#db.fish, ns.Num(db.casts)),
            nil, L("Erstat min samling", "Replace my collection"), function() box:Hide(); M.Replace(db) end)
    end)
end
local sure
function M.Rows()
    if not M.Can() then return {} end
    local buttons = {
        { L("Lav en kopi", "Make a copy"), function()
            local text = M.Text()
            if text then Open(L("Tryk Ctrl+C, og gem teksten i et dokument. Del den ikke: den rummer navne fra din gæstebog.", "Press Ctrl+C and keep the text in a document. Do not share it: it holds names from your guest book."), text)
            else ns.Say(L("Kopien kunne ikke laves.", "The copy could not be made.")) end
        end },
        { L("Brug en kopi", "Use a copy"), Paste },
    }
    local before = M.Tidy()
    if before then
        buttons[3] = { sure and L("Sikker? Hent den gamle", "Sure? Bring back the old one") or L("Fortryd kopien", "Undo the copy"), function()
            if M.Tidy() ~= before then sure = nil; ns.Fire("page") return end
            if not sure then sure = true; ns.Fire("page") return end
            sure = nil
            M.Replace(before.db, true)
        end, { lit = sure } }
    else
        sure = nil
    end
    return { { text = L("Kopi af din samling, til en anden computer eller konto.", "A copy of your collection, for another computer or account."), color = C.text, buttons = buttons } }
end
