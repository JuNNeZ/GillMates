-- Strict WoW stand-in: unknown methods are errors. Dump writes what the window would show.
dofile("bredder.lua")
ADV[8212] = ADV[8212] or 1 -- The passport uses an em dash when there is no record.
function ReloadUI() RELOADED = true end
C_EncodingUtil = { -- not real compression, only a text that can be turned back
    CompressString = function(s) return "z" .. s end,
    DecompressString = function(s) assert(s:sub(1, 1) == "z"); return s:sub(2) end,
    EncodeBase64 = function(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end,
    DecodeBase64 = function(s) return (s:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end)) end,
}
function UnitIsAFK() return AFK or false end
C_Item = { RequestLoadItemDataByID = function() end, GetItemInfoInstant = function() end, GetItemQualityByID = function() end, GetItemNameByID = function(id) return "Item " .. id end }
function GetLocale() return LOC or "enUS" end
function UnitFactionGroup() return FACTION or "Horde" end
objs, SW, SH = {}, SW or 1920, SH or 1080
local seq = 0
local LV = { BACKGROUND = 0, BORDER = 1, ARTWORK = 2, OVERLAY = 3, HIGHLIGHT = 9 }
local R = {}
local fontStringOnly = { SetNonSpaceWrap = true, SetWordWrap = true, GetStringHeight = true, GetStringWidth = true }
local editBoxOnly = { ClearFocus = true, SetFocus = true, SetAutoFocus = true, SetMaxLetters = true, HighlightText = true }
local textureOnly = { SetTexture = true, SetTexCoord = true, SetVertexOffset = true, SetGradient = true }
R.__index = function(t, k)
    local kind = rawget(t, "_kind")
    if fontStringOnly[k] and kind ~= "fs" or editBoxOnly[k] and rawget(t, "objectType") ~= "EditBox"
        or textureOnly[k] and kind ~= "tex" then return nil end
    local v = R[k]
    if v == nil and type(k) == "string" and k:match("^[A-Z]") then error("ukendt metode " .. k, 2) end
    return v
end
local function new(kind, parent, name)
    seq = seq + 1
    local o = setmetatable({ _kind = kind, parent = parent, kids = {}, pts = {}, _w = 0, _h = 0, shown = true, seq = seq, _lv = parent and parent ~= UIParent and (parent._lv or 0) + 1 or 0, vo = { { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 } }, color = { 1, 1, 1, 1 }, tc = { 0, 0, 0, 1, 1, 0, 1, 1 }, alpha = 1, scr = {}, ev = {}, text = "" }, R)
    objs[#objs + 1] = o
    if parent then table.insert(parent.kids, o) end
    if name then _G[name] = o end
    return o
end
function CreateFrame(k, n, p, t)
    assert(t == nil)
    local object = new("frame", p or UIParent, n)
    object.objectType = k
    return object
end
function R:CreateTexture(_, l, _, s) l = l or "ARTWORK"; assert(LV[l]); s = s or 0; assert(s >= -8 and s <= 7, "sublevel " .. s); local o = new("tex", self); o.layer = LV[l] * 100 + s; return o end
function R:SetDrawLayer(l, s) assert(s >= -8 and s <= 7); self.layer = LV[l] * 100 + s end
function R:CreateFontString(_, l) local o = new("fs", self); o.layer = LV[l or "ARTWORK"] * 100 + 50; return o end
function R:SetTexture(f, h, v, m) if type(f) == "number" then self.file = "icon" .. f return true end self.file = f:match("[^\\]+$"); if f:find("GillMates", 1, true) then assert(io.open("GillMates/Media/" .. self.file), "mangler " .. self.file):close() end self.filter, self.wrap = m, h; return true end
function R:SetColorTexture(r, g, b, a) assert(type(b) == "number"); self.file = "*"; self.fill = { r, g, b, a or 1 } end
function R:SetVertexColor(r, g, b, a) assert(type(b) == "number"); self.color = { r, g, b, a or self.color[4] } end
function R:SetGradient(o, a, b) self.grad = { a, b } end
function R:SetBlendMode(m) self.blend = m end
function R:SetTexCoord(...)
    local n = select("#", ...)
    local t = { ... }
    for i = 1, n do assert(type(t[i]) == "number"); if self.wrap ~= "REPEAT" then assert(t[i] >= -1e-6 and t[i] <= 1 + 1e-6, "texcoord " .. t[i]) end end
    if n == 4 then t = { t[1], t[3], t[1], t[4], t[2], t[3], t[2], t[4] } else assert(n == 8) end
    self.tc = t
end
function R:SetPropagateKeyboardInput() end function R:SetSnapToPixelGrid() end function R:SetTexelSnappingBias() end
function R:SetVertexOffset(i, x, y) self.vo[i] = { x, y } end
function R:ClearAllPoints() self.pts = {} end
function R:SetAllPoints(o) o = o or self.parent; self.pts = { { "TOPLEFT", o, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", o, "BOTTOMRIGHT", 0, 0 } } end
function R:SetPoint(p, rel, rp, x, y)
    if rel == nil then rel, rp, x, y = self.parent, p, 0, 0 elseif type(rel) == "number" then x, y, rel, rp = rel, rp, self.parent, p end
    assert(rel ~= self)
    for i = #self.pts, 1, -1 do if self.pts[i][1] == p then table.remove(self.pts, i) end end
    self.pts[#self.pts + 1] = { p, rel, rp or p, x or 0, y or 0 }
end
function R:SetSize(w, h) assert(w > 0 and h > 0, "stoerrelse " .. w .. "x" .. h); self._w, self._h = w, h end
function R:SetWidth(w) self._w = w end function R:SetHeight(h) self._h = h end
function R:SetShown(b) if b then self:Show() else self:Hide() end end
local function Tell(o, k) if o.scr[k] then o.scr[k](o) end for _, f in ipairs(o["hook" .. k] or {}) do f(o) end for _, c in ipairs(o.kids) do if c.shown and c._kind == "frame" then Tell(c, k) end end end
function R:Show() if not self.shown then self.shown = true; if self:IsVisible() then Tell(self, "OnShow") end end end
function R:Hide() if self.shown then local v = self:IsVisible(); self.shown = false; if v then Tell(self, "OnHide") end end end
function R:IsShown() return self.shown end
function R:IsVisible() local o = self; while o and o ~= UIParent do if not o.shown then return false end o = o.parent end return true end
function R:SetAlpha(a) assert(a >= 0 and a <= 1.0001, "alpha " .. a); self.alpha = a end
FONTS, HANDS = {}, { [""] = 1, Skrift_blyant = 0.74, Skrift_alkymist = 0.67, Skrift_kok = 0.82, Skrift_biolog = 0.86, Skrift_magiker = 0.81 } function R:SetFont(f, s) assert(f and s > 0); self.fsz = s; self.hand = f:match("Skrift_%a+"); if self.hand and not FONTS[f] then assert(io.open("GillMates/Media/" .. f:match("[^\\]+$"), "rb")):close(); FONTS[f] = true end end function R:SetRotation(a) self.turn = a end -- handwriting: narrower letters, taller lines
function R:SetText(t) assert(t ~= nil); self.text = tostring(t) end function R:GetText() return self.text end
function R:SetTextColor(r, g, b) assert(type(b) == "number"); self.tcol = { r, g, b } end
function R:SetShadowOffset() end function R:SetShadowColor() end function R:SetSpacing(s) self.sp = s end function R:SetJustifyH(j) self.just = j end function R:SetWordWrap(b) self.nowrap = not b end
function R:SetScript(k, f) self.scr[k] = f end function R:HookScript(k, f) self["hook" .. k] = self["hook" .. k] or {}; table.insert(self["hook" .. k], f) end
function R:RegisterEvent(e) self.ev[e] = true end function R:RegisterUnitEvent(e) self.ev[e] = true end function R:UnregisterEvent(e) self.ev[e] = nil end
function R:GetFrameLevel() return self._lv end
function R:SetFrameLevel(l) assert(l >= 0 and l < 10000); local d = l - self._lv; local function Move(o) o._lv = o._lv + d; for _, c in ipairs(o.kids) do if c._kind == "frame" then Move(c) end end end Move(self) end
function R:SetIgnoreParentScale() end function R:SetScale(s) end function R:SetFrameStrata(s) self.strata = s end function R:SetToplevel() end function R:SetMovable() end
function R:EnableMouse(b) self.mouse = b end function R:EnableMouseWheel() end function R:EnableKeyboard(on) self.keyboard = on end function R:SetPropagateKeyboardInput(on) self.propagate = on end function R:SetClampedToScreen() end function R:RegisterForDrag() end function R:RegisterForClicks() end function R:StartMoving() end function R:StopMovingOrSizing() end
function R:SetParent(p) if self.parent == p then return end for i, c in ipairs(self.parent.kids) do if c == self then table.remove(self.parent.kids, i) break end end self.parent = p; table.insert(p.kids, self) end
function R:SetClipsChildren(b) self.clip = b end function R:GetEffectiveScale() return 1 end
function R:SetAutoFocus() end function R:SetMaxLetters() end function R:SetFocus() end function R:HighlightText() end function R:ClearFocus() end
-- text
local function Chars(s) return s:gmatch("[%z\1-\127\194-\244][\128-\191]*") end
local function Code(c) local b, d, e = c:byte(1, 3); if b < 128 then return b elseif b < 224 then return (b - 192) * 64 + d - 128 else return (b - 224) * 4096 + (d - 128) * 64 + e - 128 end end
local function Plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local BROAD = tonumber(os.getenv("GM_BROAD") or 1) -- letters broader than usual, as some players' fonts are
local WIDE = {} -- measured before
local function Wide(s, z) if WIDE[s] then return WIDE[s] * z end local w = 0; for c in Chars(Plain(s)) do local a = ADV[Code(c)]; assert(a, "tegn uden bredde: " .. c); w = w + a end w = w * BROAD WIDE[s] = w; return w * z end
local function Lines(o)
    local out = {}
    for para in (o.text .. "\n"):gmatch("(.-)\n") do
        local line = ""
        if o._w > 0 and not o.nowrap then
            if o.tight then
                for c in Chars(para) do local try = line .. c if line ~= "" and Wide(try, o.fsz * (HANDS[o.hand or ""])) > o._w then out[#out + 1] = line; line = c else line = try end end
            else for word in para:gmatch("%S+") do
                local try = line == "" and word or line .. " " .. word
                if line ~= "" and Wide(try, o.fsz * (HANDS[o.hand or ""])) > o._w then out[#out + 1] = line; line = word else line = try end
            end end
        else line = para end
        out[#out + 1] = line
    end
    return out
end
function R:SetNonSpaceWrap(b) self.tight = b end
function R:GetStringWidth() local m = 0; for _, l in ipairs(Lines(self)) do m = math.max(m, Wide(l, self.fsz * (HANDS[self.hand or ""]))) end return m end
function R:GetStringHeight() if self.text == "" then return 0 end local n = #Lines(self); return n * self.fsz * (self.hand and 1.26 or 1.17) + (n - 1) * (self.sp or 0) end
-- places
local AX = { TOPLEFT = { 0, 0 }, TOP = { .5, 0 }, TOPRIGHT = { 1, 0 }, LEFT = { 0, .5 }, CENTER = { .5, .5 }, RIGHT = { 1, .5 }, BOTTOMLEFT = { 0, 1 }, BOTTOM = { .5, 1 }, BOTTOMRIGHT = { 1, 1 } }
function rect(o)
    if o == UIParent then return 0, 0, SW, SH end
    local function At(p) local x, y, w, h = rect(p[2]); local b = assert(AX[p[3]], p[3]); return x + w * b[1] + p[4], y + h * b[2] - p[5] end
    local w, h = o._w, o._h
    if o._kind == "fs" then if w == 0 then w = o:GetStringWidth() end if h == 0 then h = o:GetStringHeight() end end
    if #o.pts == 2 then
        local x1, y1 = At(o.pts[1]); local x2, y2 = At(o.pts[2])
        local a, b = AX[o.pts[1][1]], AX[o.pts[2][1]]
        if a[1] == b[1] or a[2] == b[2] then error("to punkter paa samme side") end
        return x1, y1, x2 - x1, y2 - y1
    end
    local p = o.pts[1]; if not p then error("intet punkt paa " .. o._kind .. " " .. tostring(o.file) .. " under " .. tostring(o.parent and o.parent.parent and o.parent.parent.pts[1] and o.parent.parent.pts[1][1]) .. " " .. tostring(type(o.text) == "string" and o.text) .. " w" .. o._w .. " nr" .. o.seq) end
    local x, y = At(p); local a = AX[p[1]]
    return x - w * a[1], y - h * a[2], w, h
end
function R:GetLeft() if #self.pts == 0 then return nil end return (rect(self)) end function R:GetTop() local _, y = rect(self); return SH - y end function R:GetBottom() local _, y, _, h = rect(self); return SH - y - h end
function R:GetWidth() local _, _, w = rect(self) return w end function R:GetHeight() local _, _, _, h = rect(self) return h end function R:GetSize() if #self.pts == 0 then return self._w, self._h end local _, _, w, h = rect(self) return w, h end
function R:GetCenter() local x, y, w, h = rect(self) return x + w / 2, SH - y - h / 2 end
function R:IsMouseOver() local x, y, w, h = rect(self); local my = SH - CY; return self:IsVisible() and CX >= x and CX < x + w and my >= y and my < y + h end
UIParent = setmetatable({ _kind = "frame", _lv = 0, shown = true, kids = {}, scr = {} }, R)
Minimap = new("frame", UIParent); Minimap:SetSize(140, 140); Minimap:SetPoint("TOPRIGHT")
STANDARD_TEXT_FONT, SlashCmdList, UISpecialFrames, tinsert, ceil, unpack = "f", {}, {}, table.insert, math.ceil, unpack
GameTooltip = { SetOwner = function(s, o, a) assert(o and a) end, SetText = function(s, t, r, g, b, a, w) assert(type(t) == "string") end, AddLine = function(s, t) assert(type(t) == "string") end, Show = function() end, Hide = function() end }
function CreateColor(r, g, b, a) return { r, g, b, a } end
function GetPhysicalScreenSize() return SW, SH end
CX, CY = 0, 0
function GetCursorPosition() return CX, CY end
date = os.date
NOW = 1000
function GetTime() return NOW end function GetServerTime() return 1798000000 + math.floor(NOW) end
function debugprofilestop() return os.clock() * 1000 end
HOUR = 12
function GetGameTime() return HOUR, 0 end
timers = {}
C_Timer = { After = function(d, f) timers[#timers + 1] = { NOW + d, f } end, NewTicker = function(d, f) local function Again() f(); timers[#timers + 1] = { NOW + d, Again } end timers[#timers + 1] = { NOW + d, Again } end }
WHO = "Fisker"
function UnitName() return WHO end function GetRealmName() return "Test" end function UnitGUID() return "Player-1" end function GetRealZoneText() return ZONE or "Darkshore" end
function UnitOnTaxi() return TAXI end function InCombatLockdown() return false end function IsMouseButtonDown() return MOUSE end
C_Spell = { GetSpellInfo = function(id) return { name = id == 7620 and "Fishing" or "x" } end }
C_Map = { GetMapInfo = function() end } C_AddOns = { IsAddOnLoaded = function(n) return n == LOADED end }
SOUNDKIT = setmetatable({}, { __index = function() return 1 end }) function PlaySound(k) LASTKIT = k SOUNDS = (SOUNDS or 0) + 1 LASTSOUND = "game" end function PlaySoundFile(p, c) assert(c == "SFX"); p = p:gsub("Interface\\AddOns\\", ""):gsub("\\", "/"); assert(io.open(p, "rb"), p):close(); SOUNDS = (SOUNDS or 0) + 1 LASTSOUND = p end
C_ChatInfo = C_ChatInfo or {} C_ChatInfo.PerformEmote = function() return true end
function hooksecurefunc(t, n, f) local o = assert(t[n]); t[n] = function(...) local r = o(...); f(...); return r end end
SHOTS = 0 function Screenshot() SHOTS = SHOTS + 1 end
print = print
function Event(e, ...) for _, o in ipairs(objs) do if o.ev[e] and o.scr.OnEvent then o.scr.OnEvent(o, e, ...) end end end
function Tick(n, dt)
    dt = dt or 1 / 30 + .0001
    for _ = 1, n do
        NOW = NOW + dt
        for i = #timers, 1, -1 do local t = timers[i]; if t[1] <= NOW then table.remove(timers, i); t[2]() end end
        for i = 1, #objs do local o = objs[i]; if o.scr.OnUpdate and o:IsVisible() then o.scr.OnUpdate(o, dt) end end
    end
end
function Load(ns) for line in io.lines("GillMates/GillMates.toc") do local f = line:match("^(%w+%.lua)"); if f then assert(loadfile("GillMates/" .. f))("GillMates", ns) end end return ns end
function Dump(name, root)
    local f = io.open("ud/" .. name .. ".txt", "w")
    local X, Y, W, H = rect(root)
    f:write(W, " ", H, "\n")
    for _, o in ipairs(objs) do
        if o._kind ~= "frame" and o:IsVisible() then
            local under, a, clip, st = false, o.alpha, nil, 0
            local p = o.parent
            while p and p ~= UIParent do
                if p == root then under = true end
                a = a * p.alpha
                if p.clip then local x, y, w, h = rect(p); x, y = x - X, y - Y; if clip then local x2, y2 = math.min(x + w, clip[1] + clip[3]), math.min(y + h, clip[2] + clip[4]); x, y = math.max(x, clip[1]), math.max(y, clip[2]); clip = { x, y, math.max(0, x2 - x), math.max(0, y2 - y) } else clip = { x, y, w, h } end end
                p = p.parent
            end
            if under then
                local x, y, w, h = rect(o); x, y = x - X, y - Y
                local ord = o.parent._lv * 1000 + o.layer
                local cl = clip and table.concat(clip, ",") or ""
                if o._kind == "fs" then
                    if o.text ~= "" and o.fsz then
                        local c = o.tcol or { 1, 1, 1 }
                        for i, l in ipairs(Lines(o)) do f:write("F|", ord, "|", o.seq, "|", x, "|", y + (i - 1) * (o.fsz * 1.17 + (o.sp or 0)), "|", o.fsz, "|", c[1], ",", c[2], ",", c[3], ",", a, "|", cl, "|", o.nowrap and o._w or 0, "|", (l:gsub("|", "\1")), "\n") end
                    end
                elseif o.file then
                    local c, v, g = o.color, o.vo, o.grad and table.concat(o.grad[1], ",") .. "," .. table.concat(o.grad[2], ",") or ""
                    local q = o.fill or { 1, 1, 1, 1 }
                    if a * c[4] * q[4] > 0 then
                        f:write("T|", ord, "|", o.seq, "|", table.concat({ x, y, w, h }, ","), "|", o.file, "|", table.concat(o.tc, ","), "|", table.concat({ c[1] * q[1], c[2] * q[2], c[3] * q[3], c[4] * q[4] * a }, ","), "|",
                            table.concat({ v[1][1], v[1][2], v[2][1], v[2][2], v[3][1], v[3][2], v[4][1], v[4][2] }, ","), "|", o.blend or "", "|", cl, "|", g, "|", o.filter or "", "\n")
                    end
                end
            end
        end
    end
    f:close()
end
