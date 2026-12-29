-- One fish on screen: grey layers coloured by code. All sizes are whole fish pixels times k.
local _, ns = ...
local floor, min, max = math.floor, math.min, math.max
local function round(v) return floor(v + 0.5) end
ns.Round = round

local SHEET, ART = 1024, 512

-- Pixel art must stay sharp: no filtering and no help from the game with moving edges.
function ns.Tex(parent, file, layer, sub, blend)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    t:SetTexture(ns.MEDIA .. file, "CLAMP", "CLAMP", "NEAREST")
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
    if blend then t:SetBlendMode(blend) end
    return t
end

-- A picture from Ting.tga
function ns.SetArt(t, name)
    local a = ns.art[name]
    t:SetTexCoord(a[1] / ART, (a[1] + a[3]) / ART, a[2] / ART, (a[2] + a[4]) / ART)
    t.w, t.h, t.art = a[3], a[4], name
    return t
end
function ns.Art(parent, name, layer, sub) return ns.SetArt(ns.Tex(parent, "Ting.tga", layer, sub), name) end

---------------------------------------------------------------- the drawings
-- Each stage is a string of numbers, unpacked the first time a fish needs it.
-- Cells in order: 4 tails, 4 tail outlines, the body layers (times 4 for fish whose whole body moves), 4 side fins,
-- 8 patterns (times 4 like the body), 4 mouths, 4 eyes and 2 eyelids.
local PARTS = { "fin", "line", "back", "belly", "nat", "det" }

-- Which drawing a fish wears: one of its own, the hand-shaped layers, or the first simple shape for fish that have no other.
function ns.Drawing(id, style)
    return style.shape or ns.looks["c" .. id] and "c" .. id or ns.species[id].look
end

function ns.Shape(look, stage)
    local l = ns.looks[look]
    if l.kin then -- a weighed trophy is drawn once, at its own size. In its first days it looks like a grown fish of its kind.
        if stage == 1 then return ns.Shape(l.kin, 4) end
        stage = 1
    end
    local s = l[stage]
    if type(s) == "table" then return s end
    local n = {}
    for v in s:gmatch("%-?%d+") do n[#n + 1] = tonumber(v) end
    s = { w = n[1], h = n[2], half = n[3], up = n[4], down = n[5], mouth = n[6], len = n[7], file = l.file or "Fisk" .. l.sheet .. ".tga", high = l.high or ns.sheetHigh[l.sheet], anim = l.anim, whole = l.whole, split = l.split }
    local i, count = 8, l.anim and 4 or 1
    local function Cells(m)
        local out = {}
        for j = 1, m do
            out[j] = { n[i], n[i + 1], n[i + 2], n[i + 3], n[i + 4], n[i + 5] }
            i = i + 6
        end
        return out
    end
    s.tail, s.tline = Cells(4), Cells(4)
    for _, p in ipairs(PARTS) do s[p] = Cells(count) end
    s.pec = Cells(4)
    s.pattern = {}
    for p = 0, 7 do s.pattern[p] = Cells(count) end
    s.mouths, s.eyes, s.lids = Cells(4), Cells(4), Cells(2)
    if n[i] then s.fold = Cells(2) end -- fins and outline with the sail folded
    l[stage] = s
    return s
end

---------------------------------------------------------------- the frame
local LAYERS = { -- part, colour (index in the style), layer, sublevel
    { "tail", 3, "BORDER", 1 }, { "tline", 5, "BORDER", 2 }, { "fin", 3, "ARTWORK", 0 }, { "line", 5, "ARTWORK", 1 }, { "back", 1, "ARTWORK", 2 },
    { "belly", 2, "ARTWORK", 3 }, { "pattern", 4, "ARTWORK", 5 }, { "nat", nil, "ARTWORK", 6 }, { "det", nil, "ARTWORK", 7 }, { "pec", 3, "OVERLAY", 3 },
    { "mouths", nil, "OVERLAY", 0 }, { "eyes", nil, "OVERLAY", 1 }, { "lids", 1, "OVERLAY", 2 },
    { "own", 6, "ARTWORK", 4 }, -- what the kind is known by, still there under the pattern of a skin
}
local WATER, WHITE = { 0.10, 0.36, 0.38 }, { 1, 1, 1 }

local Fish = {}

function ns.NewFish(parent)
    local f = CreateFrame("Frame", nil, parent)
    for k, v in pairs(Fish) do f[k] = v end
    f.tex, f.k, f.dir, f.sx, f.step, f.depth = {}, 1, 1, 1, 1, 0
    f.sy, f.folded = 1, false
    f.gape, f.gaze, f.lid, f.flap = 1, 1, 0, 2 -- which mouth, eye, eyelid (0 is none) and side fin
    for i, l in ipairs(LAYERS) do f.tex[i] = ns.Tex(f, "Fisk1.tga", l[3], l[4]) end
    return f
end

local function Cells(f, part)
    local s = f.shape
    if part == "own" then return f.style.keep and s.pattern[0] end
    if part ~= "pattern" then return s[part] end
    local p = f.style.pattern
    return p and s.pattern[ns.PATTERNS[p] or 0]
end

local function Lay(f, i)
    local t, part = f.tex[i], LAYERS[i][1]
    local cells = Cells(f, part)
    local c
    if part == "mouths" then c = cells[f.gape] elseif part == "eyes" then c = cells[f.gaze] elseif part == "lids" then c = cells[f.lid]
    elseif part == "pec" and not f.shape.anim then c = cells[f.flap]
    elseif f.folded and f.shape.fold and (part == "fin" or part == "line") then c = f.shape.fold[part == "fin" and 1 or 2]
    else c = cells and (cells[f.step] or cells[1]) end
    if not c or c[3] == 0 or (part == "nat" and not f.style.natural) or (f.shadow and i > 5 and not f.shape.whole and not f.shape.split) then
        t:Hide()
        return
    end
    local l, r = c[1] / SHEET, (c[1] + c[3]) / SHEET
    local x = c[5]
    if f.dir < 0 then l, r, x = r, l, f.shape.w - x - c[3] end
    local high = f.shape.high
    t:SetTexCoord(l, r, c[2] / high, (c[2] + c[4]) / high)
    t:SetSize(c[3] * f.k * f.sx, c[4] * f.k * f.sy)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", f, "TOPLEFT", x * f.k * f.sx, -c[6] * f.k * f.sy)
    t:Show()
end

function Fish:Layout()
    self:SetSize(self.shape.w * self.k * self.sx, self.shape.h * self.k * self.sy)
    for i = 1, #LAYERS do Lay(self, i) end
end

-- Only what changed is drawn again
function Fish:Face(gape, gaze, lid, flap)
    if gape ~= self.gape then self.gape = gape; Lay(self, 11) end
    if gaze ~= self.gaze then self.gaze = gaze; Lay(self, 12) end
    if lid ~= self.lid then self.lid = lid; Lay(self, 13) end
    if flap ~= self.flap then self.flap = flap; if not self.shape.anim then Lay(self, 10) end end
end

function Fish:Fold(on)
    if on ~= self.folded and self.shape.fold then self.folded = on; Lay(self, 3); Lay(self, 4) end
end

-- step 1-4 of the swimming motion
function Fish:Animate(step)
    if step == self.step then return end
    self.step = step
    if self.shape.anim then for i = 3, 10 do Lay(self, i) end; Lay(self, 14) else Lay(self, 1); Lay(self, 2) end
end

local function Blend(a, b, t) return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t end

-- depth 0 is right in front, 1 is lost in the water. cycle 0-1 is for skins that change colour.
function Fish:Colour(cycle)
    local st, d, whole = self.style, self.depth, self.shape.whole
    for i, l in ipairs(LAYERS) do
        local t = self.tex[i]
        if self.shadow then t:SetVertexColor(self.shadow[1], self.shadow[2], self.shadow[3])
        elseif whole then -- drawn in its own colours, so only the water tints it
            t:SetVertexColor(Blend(WHITE, WATER, d))
            t:SetAlpha(1)
        elseif l[2] then
            local c = st.colors[l[2]] or st.colors[4]
            if cycle and st.colors2 then c = { Blend(c, st.colors2[l[2]] or st.colors2[4], cycle) } end
            t:SetVertexColor(Blend(c, WATER, d))
        else
            t:SetVertexColor(1, 1, 1)
            t:SetAlpha(1 - d)
        end
    end
    self:SetAlpha(st.fx == "ghost" and not self.shadow and 0.6 or 1)
end

-- shadow: one flat colour, for species that are not found yet
function Fish:Dress(id, style, stage, k, shadow)
    self.shape, self.style, self.k, self.shadow = ns.Shape(ns.Drawing(id, style), stage), style, k, shadow
    for i = 1, #LAYERS do self.tex[i]:SetTexture(ns.MEDIA .. self.shape.file, "CLAMP", "CLAMP", "NEAREST") end
    self:Colour()
    self:Layout()
end

-- Visible bounds of the still pose, independent of transparent atlas padding.
local function PortraitBounds(s)
    if s.portrait then return s.portrait end
    local left, top, right, bottom = s.w, s.h, 0, 0
    local cells = {
        s.tail[1], s.tline[1], s.fin[1], s.line[1], s.back[1], s.belly[1],
        s.nat[1], s.det[1], s.pec[s.anim and 1 or 2], s.mouths[1], s.eyes[1],
    }
    for _, c in ipairs(cells) do
        if c[3] > 0 then
            left, top = min(left, c[5]), min(top, c[6])
            right, bottom = max(right, c[5] + c[3]), max(bottom, c[6] + c[4])
        end
    end
    s.portrait = { x = left, y = top, w = right - left, h = bottom - top }
    return s.portrait
end

local PORTRAIT_PAD = 8

function ns.PortraitMinimum(id, style)
    local box = PortraitBounds(ns.Shape(ns.Drawing(id, style), 1))
    return box.w + PORTRAIT_PAD, box.h + PORTRAIT_PAD
end

function ns.Portrait(f, id, style, frame, shadow, most, caption, exactStage, topStage) -- topStage: no older than this
    local look = ns.Drawing(id, style)
    local w, h = frame:GetSize()
    h = h - (caption or 0)
    local bounds, stage, k
    for st = exactStage or topStage or 3, exactStage or 1, -1 do
        bounds, stage = PortraitBounds(ns.Shape(look, st)), st
        k = floor(min((w - PORTRAIT_PAD) / bounds.w, (h - PORTRAIT_PAD) / bounds.h, most or 9))
        if k >= 1 then break end
    end
    k = max(1, k)
    f.dir, f.sx, f.step, f.depth = 1, 1, 1, 0
    f.gape, f.gaze, f.lid, f.flap, f.sy, f.folded = 1, 1, 0, 2, 1, false
    f:Dress(id, style, stage, k, shadow)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", frame, "TOPLEFT",
        round((w - bounds.w * k) / 2) - bounds.x * k,
        bounds.y * k - round((h - bounds.h * k) / 2))
    return bounds, k
end
