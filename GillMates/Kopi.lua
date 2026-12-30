-- A copy of the whole collection as text: for another computer or account, or to keep somewhere safe.
-- The text is only read as data, never run. The collection it replaces is kept for two weeks.
local _, ns = ...
local L, C = ns.L, ns.COLOR
local floor = math.floor
local M = {}
ns.copy = M
local MARK, DEEP, KEEP = "GM1", 24, 14 * 86400

---------------------------------------------------------------- tables to text and back
local function Write(v, out, depth)
    local t = type(v)
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then v = 0 end
        out[#out + 1] = v == floor(v) and math.abs(v) < 1e15 and ("n%d;"):format(v) or ("n%.17g;"):format(v)
    elseif t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
    elseif t == "boolean" then out[#out + 1] = v and "y" or "x"
    elseif t == "table" then
        assert(depth < DEEP)
        out[#out + 1] = "{"
        for k, item in pairs(v) do
            local a, b = type(k), type(item)
            if (a == "number" or a == "string") and (b == "number" or b == "string" or b == "boolean" or b == "table") then Write(k, out, depth + 1); Write(item, out, depth + 1) end
        end
        out[#out + 1] = "}"
    end
end
local function Read(text, at, depth)
    local c = text:sub(at, at)
    if c == "n" then
        local stop = assert(text:find(";", at, true))
        return assert(tonumber(text:sub(at + 1, stop - 1))), stop + 1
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
        assert(type(k) == "number" and k == k or type(k) == "string")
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

function M.Can() return C_EncodingUtil ~= nil and C_EncodingUtil.CompressString ~= nil and C_EncodingUtil.EncodeBase64 ~= nil end
function M.Text()
    ns.sand.Keep()
    local before, out = ns.db.before, {}
    ns.db.before = nil
    local ok = pcall(Write, ns.db, out, 0)
    ns.db.before = before
    if not ok then return end
    local fine, text = pcall(function() return C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(table.concat(out))) end)
    if not fine or type(text) ~= "string" then return end
    text = MARK .. ":" .. Sum(text) .. ":" .. text
    return M.Load(text) and text or nil -- a copy that cannot be read again is worse than none
end

---------------------------------------------------------------- is it a collection?
local function Sound(db)
    if type(db) ~= "table" then return false end
    for _, key in ipairs({ "fish", "tanks", "album", "seen", "casts", "pearls", "level" }) do if db[key] == nil then return false end end
    for k, v in pairs(ns.NewDB()) do if db[k] ~= nil and type(db[k]) ~= type(v) then return false end end -- what is missing gets filled in
    for _, t in ipairs({ "F", "S" }) do
        local tank = db.tanks[t]
        if type(tank) ~= "table" then return false end
        for k, v in pairs(ns.NewDB().tanks[t]) do if type(tank[k]) ~= type(v) then return false end end
        for i = 1, ns.COLS * ns.ROWS do if type(tank.algae[i]) ~= "number" then return false end end
        for _, list in ipairs({ "decor", "pearls", "snails" }) do for _, d in pairs(tank[list]) do if type(d) ~= "table" then return false end end end
    end
    for k, f in pairs(db.fish) do
        if type(k) ~= "number" or type(f) ~= "table" then return false end
        for _, key in ipairs({ "u", "id", "lv", "xp", "fd" }) do if type(f[key]) ~= "number" then return false end end
        if type(f.sk) ~= "string" or f.name ~= nil and type(f.name) ~= "string" then return false end
    end
    return true
end
function M.Load(text)
    local sum, body = text:gsub("%s", ""):match("^" .. MARK .. ":(%x+):(.+)$")
    if not sum or Sum(body) ~= sum then return end
    local ok, db = pcall(function()
        local raw = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(body))
        local out, at = Read(raw, 1, 0)
        assert(at == #raw + 1)
        return out
    end)
    if ok and Sound(db) then return db end
end

-- Puts another collection in place of this one, which can be taken back
function M.Replace(db)
    local old, now = ns.db, GetServerTime()
    old.before, old.time = nil, now
    db.before, db.time = { db = old, at = now }, now
    GillMatesDB = db
    ReloadUI()
end
function M.Tidy()
    local b = ns.db.before
    if b and (type(b) ~= "table" or type(b.db) ~= "table" or type(b.at) ~= "number" or GetServerTime() - b.at > KEEP) then ns.db.before = nil end
end

---------------------------------------------------------------- the box with the text
local box
local function Open(title, text, word, done)
    if not box then
        local p = CreateFrame("Frame", nil, UIParent)
        box = p
        p:SetFrameStrata("DIALOG")
        p:EnableMouse(true)
        p:SetPoint("CENTER")
        p:SetSize(460, 150)
        ns.Box(p, C.deep, C.gold, C.woodDark)
        p.label = ns.Text(p, 14)
        p.label:SetPoint("TOPLEFT", 12, -10)
        p.label:SetWidth(436)
        p.edit = CreateFrame("EditBox", nil, p)
        ns.SetFont(p.edit, 14)
        p.edit:SetTextColor(1, 1, 1)
        p.edit:SetAutoFocus(false)
        p.edit:SetMaxLetters(0)
        p.edit:SetPoint("BOTTOMLEFT", 12, 46)
        p.edit:SetSize(436, 26)
        ns.Fill(p.edit, C.ink):SetAllPoints()
        p.ok, p.close = ns.Button(p), ns.Button(p)
        p.close:SetPoint("BOTTOMLEFT", 12, 12)
        p.ok:SetPoint("LEFT", p.close, "RIGHT", 6, 0)
        p.edit:SetScript("OnEscapePressed", function() p:Hide() end)
        p:SetScript("OnHide", function() p.edit:ClearFocus(); p.edit:SetText("") end)
    end
    box.label:SetText(title)
    box.edit:SetText(text or "")
    box.close:SetSize(box.close.Set(L("Luk", "Close"), function() box:Hide() end), 24)
    box.ok:SetShown(done ~= nil)
    if done then box.ok:SetSize(box.ok.Set(word, function() done(box.edit:GetText()) end, { lit = true }), 24) end
    box:Show()
    box.edit:SetFocus()
    if text then box.edit:HighlightText() end
end
function M.Hide() if box then box:Hide() end end

local function Paste()
    Open(L("Sæt teksten fra din kopi ind her.", "Paste the text of your copy here."), nil, L("Læs kopien", "Read the copy"), function(text)
        local db = M.Load(text)
        if not db then
            box.label:SetText(L("Teksten kan ikke læses. Har du fået det hele med?", "This text cannot be read. Is all of it there?"))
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
    if ns.db.before then
        buttons[3] = { sure and L("Sikker? Hent den gamle", "Sure? Bring back the old one") or L("Fortryd kopien", "Undo the copy"), function()
            if not sure then sure = true; ns.Fire("page") return end
            sure = nil
            M.Replace(ns.db.before.db)
        end, { lit = sure } }
    end
    return { { text = L("Kopi af din samling, til en anden computer eller konto.", "A copy of your collection, for another computer or account."), color = C.text, buttons = buttons } }
end
