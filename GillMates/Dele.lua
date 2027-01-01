-- Building blocks for the window: text, buttons, boxes and one list that only draws what can be seen.
local _, ns = ...
local L, Clamp = ns.L, ns.Clamp
local floor, max, min = math.floor, math.max, math.min
local round = ns.Round

ns.unit = 1 -- 1 at 1080 lines, so text keeps its size on larger screens
local function U(n) return round(n * ns.unit) end
ns.U = U

ns.COLOR = {
    ink = { 0.035, 0.085, 0.11 }, deep = { 0.05, 0.125, 0.155 }, box = { 0.075, 0.18, 0.215 }, over = { 0.105, 0.245, 0.285 },
    line = { 0.16, 0.36, 0.40 }, text = { 0.90, 0.95, 0.93 }, soft = { 0.62, 0.76, 0.77 }, gold = { 0.98, 0.83, 0.46 }, good = { 0.52, 0.86, 0.55 },
    wood = { 0.45, 0.28, 0.16 }, woodLight = { 0.62, 0.41, 0.23 }, woodDark = { 0.24, 0.14, 0.09 }, bad = { 0.95, 0.52, 0.42 }, water = { 0.36, 0.75, 0.88 },
}
local C = ns.COLOR

function ns.Fill(parent, c, layer, sub, a)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetColorTexture(c[1], c[2], c[3], a or 1)
    return t
end

-- All texts are remembered, so they can change font when the language does
local texts = setmetatable({}, { __mode = "k" })
local fixedFonts = setmetatable({}, { __mode = "k" })
function ns.SetFont(fs, size, fixed)
    texts[fs] = size
    fixedFonts[fs] = fixed
    local l = ns.Lang()
    local pixels = fixed and size or U(size)
    if fs.SetNonSpaceWrap then
        fs:SetNonSpaceWrap(l == "cn" or l == "tw") -- EditBox does not have FontString wrapping methods.
    end
    if fs:SetFont(ns.Font(), pixels, "") == false then fs:SetFont(STANDARD_TEXT_FONT, pixels, "") end
end

function ns.Text(parent, size, c, layer, fixed)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    ns.SetFont(fs, size, fixed)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.7)
    fs:SetJustifyH("LEFT")
    c = c or C.text
    fs:SetTextColor(c[1], c[2], c[3])
    return fs
end

-- A pixel box: light edge on top, dark edge below, cut corners.
function ns.Box(f, fill, light, dark, w)
    w = w or 2
    local b = { ns.Fill(f, fill, "BACKGROUND", 1), ns.Fill(f, light, "BACKGROUND", 2), ns.Fill(f, dark, "BACKGROUND", 2), ns.Fill(f, light, "BACKGROUND", 2), ns.Fill(f, dark, "BACKGROUND", 2) }
    b[1]:SetPoint("TOPLEFT", w, -w); b[1]:SetPoint("BOTTOMRIGHT", -w, w)
    b[2]:SetPoint("TOPLEFT", w, 0); b[2]:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -w, -w)
    b[3]:SetPoint("TOPLEFT", f, "BOTTOMLEFT", w, w); b[3]:SetPoint("BOTTOMRIGHT", -w, 0)
    b[4]:SetPoint("TOPLEFT", 0, -w); b[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", w, w)
    b[5]:SetPoint("TOPLEFT", f, "TOPRIGHT", -w, -w); b[5]:SetPoint("BOTTOMRIGHT", 0, w)
    function b.Paint(a, l, d)
        b[1]:SetColorTexture(a[1], a[2], a[3], 1)
        b[2]:SetColorTexture(l[1], l[2], l[3], 1); b[4]:SetColorTexture(l[1], l[2], l[3], 1)
        b[3]:SetColorTexture(d[1], d[2], d[3], 1); b[5]:SetColorTexture(d[1], d[2], d[3], 1)
    end
    return b
end

---------------------------------------------------------------- icons
ns.ICONS = { "fisk", "tema", "butik", "samling", "log", "besoeg", "valg", "fodr", "flyt", "vis", "ned", "op", "saml" } -- drawn by Source/ikoner/build.py
local iconAt = {}
for i, name in ipairs(ns.ICONS) do iconAt[name] = { (i - 1) % 8 * 32, floor((i - 1) / 8) * 32 } end
local function SetIcon(t, name)
    local at = iconAt[name]
    t:SetTexCoord(at[1] / 256, (at[1] + 32) / 256, at[2] / 64, (at[2] + 32) / 64)
end
local function NewIcon(parent)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(ns.MEDIA .. "Ikoner.tga", "CLAMP", "CLAMP", "LINEAR")
    return t
end

---------------------------------------------------------------- buttons
local LOOK = {
    quiet = { C.ink, C.ink, C.ink },
    plain = { { 0.13, 0.30, 0.34 }, { 0.27, 0.52, 0.56 }, { 0.05, 0.13, 0.16 } },
    hover = { { 0.18, 0.40, 0.44 }, { 0.42, 0.70, 0.72 }, { 0.06, 0.16, 0.19 } },
    lit = { { 0.80, 0.60, 0.25 }, { 1.00, 0.86, 0.52 }, { 0.42, 0.27, 0.10 } },
    -- gold is for what is chosen. The button to press next is green, and one that cannot be taken back is red
    main = { { 0.17, 0.45, 0.31 }, { 0.42, 0.74, 0.52 }, { 0.06, 0.19, 0.13 } },
    mainOver = { { 0.22, 0.55, 0.38 }, { 0.55, 0.86, 0.64 }, { 0.07, 0.22, 0.15 } },
    danger = { { 0.52, 0.17, 0.14 }, { 0.82, 0.40, 0.33 }, { 0.23, 0.06, 0.05 } },
    dangerOver = { { 0.64, 0.22, 0.18 }, { 0.92, 0.50, 0.42 }, { 0.27, 0.07, 0.06 } },
    off = { { 0.09, 0.17, 0.20 }, { 0.13, 0.24, 0.27 }, { 0.05, 0.10, 0.12 } },
}
local function Paint(b)
    local look = b.off and "off" or b.lit and "lit" or b.kind and b.kind .. (b.over and "Over" or "") or b.over and "hover" or b.quiet and "quiet" or "plain"
    if b.look == look then return end
    b.look = look
    b.box.Paint(LOOK[look][1], LOOK[look][2], LOOK[look][3])
    if look == "off" then b.text:SetTextColor(0.45, 0.56, 0.58) elseif look == "lit" then b.text:SetTextColor(0.16, 0.09, 0.03) elseif look == "quiet" then b.text:SetTextColor(C.soft[1], C.soft[2], C.soft[3]) else b.text:SetTextColor(0.95, 0.98, 0.96) end
    for _, t in ipairs({ b.icon or false, b.arrow or false }) do
        if t then
            if look == "off" then t:SetVertexColor(0.45, 0.56, 0.58) elseif look == "lit" then t:SetVertexColor(0.16, 0.09, 0.03) elseif look == "quiet" then t:SetVertexColor(C.soft[1], C.soft[2], C.soft[3]) else t:SetVertexColor(0.95, 0.98, 0.96) end
        end
    end
    b.text:SetShadowColor(0, 0, 0, look == "lit" and 0 or 0.7)
end

-- The text stands in the middle, a little to the side for an icon or an arrow, or below its icon
local function PlaceText(b, down)
    b.text:ClearAllPoints()
    if b.left then b.text:SetPoint("LEFT", U(10), down and -1 or 0) else b.text:SetPoint("CENTER", b.dx or 0, (b.dy or 0) - (down and 1 or 0)) end
end
function ns.Button(parent, size, fixed)
    local b = CreateFrame("Button", nil, parent)
    b.box = ns.Box(b, LOOK.plain[1], LOOK.plain[2], LOOK.plain[3])
    b.text = ns.Text(b, size or 13, nil, nil, fixed)
    b.text:SetPoint("CENTER")
    b:SetScript("OnEnter", function() b.over = true; Paint(b); if b.tip then ns.Tip(b, b.tip) end end)
    b:SetScript("OnLeave", function() b.over = false; Paint(b); ns.Tip() end)
    b:SetScript("OnMouseDown", function() if not b.off then PlaceText(b, true) end end)
    b:SetScript("OnMouseUp", function() PlaceText(b) end)
    b:SetScript("OnClick", function() if not b.off and b.click then ns.Fire("sound", "click"); b.click(b) end end)
    -- Set(text, click, { lit, off, kind ("main" or "danger"), tip, icon, stack, more, quiet, left }); returns the width the text wants
    -- icon: a name from ns.ICONS before the text, or above it with stack. more: "ned" or "op", an arrow that says a menu opens
    function b.Set(text, click, o)
        b.text:SetText(text)
        b.click, b.lit, b.off, b.tip = click, o and o.lit, o and o.off, o and o.tip
        b.quiet, b.left, b.kind = o and o.quiet, o and o.left, o and o.kind
        local icon, stack, more = o and o.icon, o and o.stack, o and o.more or nil
        if icon and not b.icon then b.icon = NewIcon(b) end
        if more and not b.arrow then b.arrow = NewIcon(b) end
        if b.icon then b.icon:SetShown(icon ~= nil) end
        if b.arrow then b.arrow:SetShown(more ~= nil) end
        local before, after = icon and not stack and U(21) or 0, more and U(14) or 0
        b.dx, b.dy = (before - after) / 2, stack and -U(10) or 0
        if icon then
            SetIcon(b.icon, icon)
            b.icon:SetSize(U(stack and 19 or 16), U(stack and 19 or 16))
            b.icon:ClearAllPoints()
            if stack then b.icon:SetPoint("CENTER", 0, U(8)) else b.icon:SetPoint("RIGHT", b.text, "LEFT", -U(5), 0) end
        end
        if more then
            SetIcon(b.arrow, more)
            b.arrow:SetSize(U(12), U(12)); b.arrow:ClearAllPoints(); b.arrow:SetPoint("LEFT", b.text, "RIGHT", U(3), 0)
        end
        PlaceText(b)
        b.look = nil
        Paint(b)
        return ceil(b.text:GetStringWidth()) + before + after + (fixed and 18 or U(stack and 6 or 18))
    end
    return b
end

-- Places buttons in lines, left to right. Returns the height used.
function ns.Flow(list, parent, x, y, width, h, gap)
    local cx, cy = 0, 0
    for _, b in ipairs(list) do
        if b:IsShown() then
            if cx > 0 and cx + b.want > width then cx, cy = 0, cy + h + gap end
            b:ClearAllPoints()
            b:SetSize(min(b.want, width), h)
            b:SetPoint("TOPLEFT", parent, "TOPLEFT", x + cx, -(y + cy))
            cx = cx + b.want + gap
        end
    end
    return cy + h
end

---------------------------------------------------------------- menus
-- One menu at a time, over everything in the window. A click anywhere, or Escape, closes it again.
local menu
function ns.MenuShown() return menu ~= nil and menu:IsShown() end
function ns.CloseMenu() if menu then menu:Hide() end end
-- rows: { text, click, { lit, off, tip } } ... The menu hangs under its button, or stands on it with up.
function ns.Menu(owner, rows, up)
    local win = ns.window.frame
    if not menu then
        menu = CreateFrame("Button", nil, win) -- covers the screen and takes the click beside the menu
        menu:SetFrameStrata("DIALOG")
        menu:SetFrameLevel(800)
        menu:SetAllPoints(UIParent)
        menu:SetScript("OnClick", ns.CloseMenu)
        menu:EnableMouseWheel(true)
        menu:SetScript("OnMouseWheel", ns.CloseMenu)
        menu:SetScript("OnHide", function() menu:Hide(); ns.Tip(); ns.window.Keys() end)
        menu.box = CreateFrame("Frame", nil, menu)
        menu.box:SetClampedToScreen(true)
        menu.box:EnableMouse(true)
        ns.Box(menu.box, C.deep, C.woodLight, C.woodDark)
        menu.rows = {}
    end
    local wide, high = U(110), U(24)
    for i, row in ipairs(rows) do
        local b = menu.rows[i]
        if not b then b = ns.Button(menu.box, 13); menu.rows[i] = b end
        local o, click = row[3] or {}, row[2]
        wide = max(wide, b.Set(row[1], function() ns.CloseMenu(); click() end, { lit = o.lit, off = o.off, tip = o.tip, quiet = true, left = true }) + U(4))
        b:Show()
    end
    for i = #rows + 1, #menu.rows do menu.rows[i]:Hide() end
    for i = 1, #rows do
        local b = menu.rows[i]
        b:ClearAllPoints(); b:SetSize(wide, high); b:SetPoint("TOPLEFT", U(5), -(U(5) + (i - 1) * high))
    end
    menu.box:SetSize(wide + U(10), #rows * high + U(10))
    menu.box:ClearAllPoints()
    if up then menu.box:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, U(5)) else menu.box:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -U(4)) end
    ns.Tip()
    menu:Show()
    ns.window.Keys()
end
-- A button for a list of buttons that opens a menu. rows() is asked when it opens.
function ns.MenuButton(text, rows, o)
    o = o or {}
    if o.more == nil then o.more = "ned" end
    return { text, function(b) ns.Menu(b, rows()) end, o }
end

function ns.Tip(owner, title, text)
    if not owner then GameTooltip:Hide(); return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 0.86, 0.5, 1, true)
    if text then GameTooltip:AddLine(text, 0.9, 0.95, 0.93, true) end
    GameTooltip:Show()
end

function ns.Bar(parent, c)
    local b = CreateFrame("Frame", nil, parent)
    b.back = ns.Fill(b, { 0.02, 0.05, 0.07 }, "BACKGROUND", 3)
    b.back:SetAllPoints()
    b.fill = ns.Fill(b, c or C.water, "BORDER", 0)
    b.shine = ns.Fill(b, { 1, 1, 1 }, "BORDER", 1, 0.22)
    function b.Set(v, w, h, col)
        b:SetSize(w, h)
        local f = max(1, round((w - 4) * Clamp(v, 0, 1)))
        b.fill:ClearAllPoints(); b.fill:SetPoint("TOPLEFT", 2, -2); b.fill:SetSize(f, h - 4)
        b.fill:SetShown(v > 0); b.shine:SetShown(v > 0)
        b.shine:ClearAllPoints(); b.shine:SetPoint("TOPLEFT", 2, -2); b.shine:SetSize(f, max(1, floor((h - 4) / 3)))
        if col then b.fill:SetColorTexture(col[1], col[2], col[3], 1) end
    end
    return b
end

---------------------------------------------------------------- the list
-- Items are plain tables; only the rows on screen have frames. Fields:
--   head = text                              a heading, with right = text at the other end
--   search = { hint, value, change }         a field to type in, with buttons to the right of it
--   text = text                              a paragraph
--   title, color, sub, bar = { v, colour }   a row, with fish = { id, style, shadow } or art = name or bag = theme key
--   stage = 1 or 2                           draw the fish as young as it still is
--   buttons = { { text, click, opts } ... }  to the right (or below in a paragraph)
--   cells = { { fish / art, tip, note, dim } ... } a grid
--   click, tip                               the whole row
--   thin                                     the bar is a narrow line
local measure
local known, count = {}, 0 -- texts repeat a lot, so their heights are remembered
local function High(text, size, width)
    local key = size .. "|" .. width .. "|" .. text
    if known[key] then return known[key] end
    if count > 3000 then known, count = {}, 0 end
    ns.SetFont(measure, size)
    measure:SetWidth(width)
    measure:SetText(text)
    known[key], count = ceil(measure:GetStringHeight()), count + 1
    return known[key]
end

local spoke
-- Escape goes to the aquarium. Every other key still reaches the game, so you can walk, cast and chat.
function ns.CatchEscape(frame, escape)
    if not frame.EnableKeyboard then return end
    if not escape then
        frame:SetScript("OnKeyDown", nil)
        frame:EnableKeyboard(false)
        return
    end
    frame:SetScript("OnKeyDown", function(self, key)
        -- Addons may not change this in a fight. Both full-screen views close when a fight begins.
        if not InCombatLockdown() then self:SetPropagateKeyboardInput(key ~= "ESCAPE") end
        if key == "ESCAPE" then escape() end
    end)
    if not InCombatLockdown() then frame:SetPropagateKeyboardInput(true) end
    frame:EnableKeyboard(true)
end

function ns.CheckFont() -- called before the window is drawn
    local l = ns.Lang()
    if spoke == l then return end
    spoke, known, count = l, {}, 0
    for fs, size in pairs(texts) do ns.SetFont(fs, size, fixedFonts[fs]) end
end

local PIC = { fish = { 84, 46 }, art = { 56, 46 }, bag = { 104, 58 }, wood = { 56, 40 } }
local CELLW, CELLH = 62, 56

local function Kind(o) return o.wood and "wood" or o.fish and "fish" or o.art and "art" or o.icon and "icon" or o.bag and "bag" end

local function MakePic(p)
    p.back = ns.Fill(p, { 0.055, 0.21, 0.26 }, "BACKGROUND", 3)
    p.back:SetAllPoints()
    p.art = ns.Tex(p, "Ting.tga", "ARTWORK")
    p.icon = p:CreateTexture(nil, "ARTWORK") -- a picture from the game itself
    p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.icon:SetPoint("LEFT", 4, 0) -- the number stands to the right of it
    p.bag = ns.Tex(p, "Bag_soe.tga", "BORDER")
    p.bag:SetAllPoints()
    p:SetClipsChildren(true)
    p.fish = ns.NewFish(p)
    return p
end

local function LivePortrait(p, bounds, scale, w, h)
    local f, elapsed, pending = p.fish, 0, 0
    local travel = min(U(34), max(0, floor((w - bounds.w * scale - 12) / 2)))
    local top = bounds.y * scale - round((h - bounds.h * scale) / 2)
    p:SetScript("OnUpdate", function(_, dt)
        pending = pending + dt
        if pending < 0.035 then return end
        elapsed, pending = elapsed + pending, 0
        local pace = math.cos(elapsed * 1.15)
        local dir = pace >= 0 and 1 or -1
        if f.dir ~= dir then f.dir = dir; f:Layout() end
        local left = dir == 1 and bounds.x or f.shape.w - bounds.x - bounds.w
        local drift = travel * math.sin(elapsed * 1.15)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", p, "TOPLEFT", round((w - bounds.w * scale) / 2 + drift) - left * scale, top)
        f:Animate(floor(elapsed * 7) % 4 + 1)
        local breath = floor(elapsed * 5) % 7
        f:Face(breath == 2 and 2 or breath == 4 and 3 or 1, 1 + floor(elapsed * 0.65) % 4, 0, 1 + floor(elapsed * 6) % 4)
        if f.style.colors2 then f:Colour((1 + math.sin(elapsed * 1.4)) / 2) end
    end)
end

local function DrawPic(p, o, w, h)
    local kind = Kind(o)
    p:SetSize(w, h)
    p:SetScript("OnUpdate", nil)
    if ns.layouts then ns.layouts.ClearPreview(p) end
    local c = kind == "wood" and o.wood[1] or { 0.055, 0.21, 0.26 }
    p.back:SetColorTexture(c[1], c[2], c[3], 1)
    p.board = p.board or {}
    for i = 1, 6 do
        local b = p.board[i]
        if kind == "wood" and not b then b = ns.Fill(p, C.wood, "BORDER"); p.board[i] = b end
        if b then
            b:SetShown(kind == "wood")
            if kind == "wood" then
                local s, y = o.wood[i % 2 == 1 and 2 or 3], floor((i - 1) / 2) * floor(h / 3)
                b:SetColorTexture(s[1], s[2], s[3], 1)
                b:SetSize(w, U(2)); b:ClearAllPoints(); b:SetPoint("TOPLEFT", 0, -(i % 2 == 1 and y or y + floor(h / 3) - U(2)))
            end
        end
    end
    p.fish:SetShown(kind == "fish")
    p.art:SetShown(kind == "art")
    p.icon:SetShown(kind == "icon")
    p.bag:SetShown(kind == "bag")
    if kind == "fish" then
        local stage = o.livePreview and o.livePreview.stage
        local bounds, scale = ns.Portrait(p.fish, o.fish[1], o.fish[2], p, o.fish[3],
            o.hero and 4 or max(1, floor(2 * ns.unit)), o.note and U(11) or 0, stage, o.stage)
        if stage then LivePortrait(p, bounds, scale, w, h) end
    elseif kind == "art" then
        ns.SetArt(p.art, o.art)
        local k = min((w - 6) / p.art.w, (h - 6) / p.art.h)
        if k >= 1 then k = floor(k) end
        p.art:SetSize(p.art.w * k, p.art.h * k)
        p.art:ClearAllPoints()
        p.art:SetPoint("CENTER")
        local d = o.dim and 0.12 or 1
        p.art:SetVertexColor(d, d, d)
    elseif kind == "icon" then
        p.icon:SetTexture(o.icon)
        p.icon:SetSize(min(w, h) - 14, min(w, h) - 14)
    elseif kind == "bag" then
        p.bag:SetTexture(ns.MEDIA .. "Bag_" .. o.bag .. ".tga", "CLAMP", "CLAMP", "NEAREST")
        p.bag:SetTexCoord(0, 320 / 512, 0, 180 / 256)
        local d = o.dim and 0.35 or 1
        p.bag:SetVertexColor(d, d, d)
        if o.layout and ns.layouts then ns.layouts.DrawPreview(p, o.layout, w, h) end
    end
end

local function NewRow(list)
    local r = CreateFrame("Button", nil, list.view)
    r.back = ns.Fill(r, C.box, "BACKGROUND", 1)
    r.back:SetPoint("TOPLEFT"); r.back:SetPoint("BOTTOMRIGHT")
    r.edge = ns.Fill(r, C.line, "BACKGROUND", 2)
    r.edge:SetPoint("TOPLEFT"); r.edge:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 2, 0)
    r.pic = MakePic(CreateFrame("Frame", nil, r))
    r.title, r.sub, r.head = ns.Text(r, 14), ns.Text(r, 12, C.soft), ns.Text(r, 16, C.gold)
    r.sub:SetSpacing(2)
    r.title:SetWordWrap(false)
    r.bar = ns.Bar(r)
    r.buttons, r.cells = {}, {}
    r:SetScript("OnEnter", function()
        if r.item and r.item.click then r.back:SetColorTexture(C.over[1], C.over[2], C.over[3], 1) end
        if r.item and r.item.tip then ns.Tip(r, r.item.tip) end
    end)
    r:SetScript("OnLeave", function() if r.item and r.item.tip then ns.Tip() end r.back:SetColorTexture(C.box[1], C.box[2], C.box[3], 1) end)
    r:SetScript("OnClick", function() if r.item and r.item.click then ns.Fire("sound", "click"); r.item.click() end end)
    return r
end

local PAD, GAP, BTN = 7, 5, 24

-- What a button in a list wants, measured before there is a button
local function Want(b)
    ns.SetFont(measure, 13)
    measure:SetWidth(0)
    measure:SetText(b[1])
    local o = b[3]
    return ceil(measure:GetStringWidth()) + U(18) + (o and o.icon and U(21) or 0) + (o and o.more and U(14) or 0)
end
local function Measure(o, w)
    if o.head then return U(30) end
    if o.search then return U(34) end
    if o.cells then
        local cellW, cellH = U(CELLW), U(CELLH)
        for _, item in ipairs(o.cells) do
            if item.fish then
                local minW, minH = ns.PortraitMinimum(item.fish[1], item.fish[2])
                cellW = max(cellW, minW)
                cellH = max(cellH, minH + (item.note and U(11) or 0))
            end
        end
        local per = max(1, floor((w + U(GAP)) / (cellW + U(GAP))))
        o.per, o.ch = per, cellH
        o.cw = floor((w - (per - 1) * U(GAP)) / per)
        return ceil(#o.cells / per) * (cellH + U(GAP)) + U(2)
    end
    if o.text then
        o.th = o.text ~= "" and High(o.text, 13, w) + U(4) or 0
        local h = o.th
        if o.buttons then
            local x, lines = 0, 1
            for _, b in ipairs(o.buttons) do
                local bw = Want(b)
                if x > 0 and x + bw > w then x, lines = 0, lines + 1 end
                x = x + bw + U(GAP)
            end
            h = h + lines * U(BTN + GAP) + U(2)
        end
        return h + U(4)
    end
    if o.hero then
        o.pw, o.ph, o.bw, o.tx, o.tw = w - U(PAD) * 2, U(118), 0, U(PAD), w - U(PAD) * 2
        o.sh = o.sub and High(o.sub, 12, o.tw) or 0
        return o.ph + U(24) + o.sh + U(PAD) * 2 + U(GAP)
    end
    local kind = Kind(o)
    local pw, ph = 0, 0
    if kind then pw, ph = U(PIC[kind][1]), U(PIC[kind][2]) end
    if kind == "fish" then
        local minW, minH = ns.PortraitMinimum(o.fish[1], o.fish[2])
        pw, ph = max(pw, minW), max(ph, minH)
    end
    local bw = 0
    if o.buttons and #o.buttons > 0 then
        for _, b in ipairs(o.buttons) do bw = max(bw, Want(b)) end
    end
    local pad = U(o.thin and 4 or PAD)
    o.pw, o.ph, o.bw = pw, ph, bw
    o.tx = U(PAD) + (kind and pw + U(9) or U(3))
    o.tw = w - o.tx - U(PAD) - (bw > 0 and bw + U(8) or 0)
    o.below = nil
    if bw > 0 and o.title and not o.thin and not o.bar then -- a button that would cut the title short stands under the text, and so does one in a row that asks for it
        ns.SetFont(measure, 14)
        measure:SetWidth(0)
        measure:SetText(o.title)
        if o.under or ceil(measure:GetStringWidth()) > o.tw then
            o.tw = w - o.tx - U(PAD)
            o.sh = o.sub and High(o.sub, 12, o.tw) or 0
            o.below = max(U(17) + (o.sub and o.sh + U(2) or 0), ph) + U(6)
            local x, lines = 0, 1
            for _, b in ipairs(o.buttons) do
                local want = Want(b)
                if x > 0 and x + want > o.tw then x, lines = 0, lines + 1 end
                x = x + want + U(GAP)
            end
            o.h2 = o.below + lines * U(BTN + GAP) - U(GAP)
            return o.h2 + pad * 2 + U(GAP)
        end
    end
    o.sh = o.sub and High(o.sub, 12, o.tw) or 0
    local th = U(17) + (o.sub and o.sh + U(2) or 0) + (o.bar and U(o.thin and 6 or 11) or 0)
    o.h2 = max(th, ph, o.buttons and #o.buttons * U(BTN + 3) - U(3) or 0)
    return o.h2 + pad * 2 + U(GAP)
end

local function DrawRow(r, o, w)
    r.item = o
    local pad = U(o.thin and 4 or PAD)
    local plain = o.head or o.text or o.cells or o.search
    r.back:SetShown(not plain); r.edge:SetShown(not plain)
    r.head:SetShown(o.head ~= nil)
    r.title:SetShown(o.title ~= nil)
    r.bar:SetShown(o.bar ~= nil)
    r.pic:SetShown(not plain and Kind(o) ~= nil)
    r:EnableMouse(o.click ~= nil)
    r.sub:Hide()
    if r.right then r.right:SetShown(o.right ~= nil) end
    for _, b in ipairs(r.buttons) do b:Hide() end
    for _, c in ipairs(r.cells) do c:Hide() end
    if o.head then
        r.head:SetText(o.head)
        r.head:ClearAllPoints(); r.head:SetPoint("BOTTOMLEFT", 0, U(7))
        if o.right then
            if not r.right then r.right = ns.Text(r, 12, C.soft); r.right:SetPoint("BOTTOMRIGHT", 0, U(8)) end
            r.right:SetText(o.right)
        end
        return
    end
    if o.cells then
        for i, c in ipairs(o.cells) do
            local f = r.cells[i]
            if not f then
                f = MakePic(CreateFrame("Frame", nil, r))
                f.note = ns.Text(f, 11)
                f.note:SetPoint("BOTTOMRIGHT", -3, 2)
                f:EnableMouse(true)
                f:SetScript("OnEnter", function() ns.Tip(f, f.c.tip, f.c.tip2) end)
                f:SetScript("OnLeave", function() ns.Tip() end)
                f:SetScript("OnMouseUp", function(_, button)
                    if button == "LeftButton" and f.c.click then ns.Tip(); f.c.click() end
                end)
                r.cells[i] = f
            end
            f.c = c
            DrawPic(f, c, o.cw, o.ch)
            f.note:SetText(c.note or "")
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", (i - 1) % o.per * (o.cw + U(GAP)), -floor((i - 1) / o.per) * (o.ch + U(GAP)))
            f:Show()
        end
        return
    end
    for i, d in ipairs(o.buttons or {}) do
        local b = r.buttons[i]
        if not b then b = ns.Button(r); r.buttons[i] = b end
        b.want = b.Set(d[1], d[2], d[3])
        b:Show()
        if o.search then
            b:ClearAllPoints(); b:SetSize(b.want, U(28)); b:SetPoint("TOPRIGHT")
        elseif not o.text and not o.below then
            b:ClearAllPoints()
            b:SetSize(o.bw, U(BTN))
            b:SetPoint("TOPRIGHT", -U(PAD), -(pad + (i - 1) * U(BTN + 3)))
        end
    end
    if o.search then return end -- the field itself belongs to the list, so it keeps its place while you type
    if o.text then
        ns.SetFont(r.sub, 13)
        r.sub:SetWidth(w)
        r.sub:SetText(o.text)
        r.sub:SetTextColor(unpack(o.color or C.soft))
        r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", 0, -U(2))
        r.sub:Show()
        if o.buttons then
            local high = ns.Flow(r.buttons, r, 0, o.th + U(2), w, U(BTN), U(GAP))
            local last = o.buttons[#o.buttons]
            if last and last[3] and last[3].quiet then -- a quiet one stands by itself at the right edge
                local b = r.buttons[#o.buttons]
                b:ClearAllPoints(); b:SetPoint("TOPRIGHT", 0, -(o.th + U(2) + high - U(BTN)))
            end
        end
        return
    end
    if o.below then ns.Flow(r.buttons, r, o.tx, pad + o.below, o.tw, U(BTN), U(GAP)) end
    r.high = o.thin and o.h - U(GAP) or o.ph + pad * 2 -- a low row has its picture in the middle
    if Kind(o) then
        DrawPic(r.pic, o, o.pw, o.ph)
        r.pic:ClearAllPoints(); r.pic:SetPoint("TOPLEFT", U(PAD), -floor((r.high - o.ph) / 2))
    end
    r.title:SetText(o.title)
    r.title:SetTextColor(unpack(o.color or C.text))
    r.title:SetWidth(o.tw)
    local ty = pad + (o.hero and o.ph + U(5) or 0)
    r.title:ClearAllPoints(); r.title:SetPoint("TOPLEFT", o.tx, -ty)
    if o.sub then
        ns.SetFont(r.sub, 12)
        r.sub:SetTextColor(unpack(C.soft))
        r.sub:SetWidth(o.tw)
        r.sub:SetText(o.sub)
        r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", o.tx, -(ty + U(18)))
        r.sub:Show()
    end
    if o.bar then
        r.bar.Set(o.bar[1], o.thin and min(o.tw, U(130)) or o.tw, o.thin and max(5, U(5)) or U(8), o.bar[2] or C.water)
        r.bar:ClearAllPoints(); r.bar:SetPoint("TOPLEFT", o.tx, -(pad + U(o.thin and 19 or 20) + o.sh))
    end
end

function ns.List(parent)
    local list = CreateFrame("Frame", nil, parent)
    list.items, list.rows, list.at, list.high = {}, {}, 0, 0
    list.view = CreateFrame("Frame", nil, list)
    list.view:SetClipsChildren(true)
    if not measure then measure = ns.Text(list, 13); measure:SetSpacing(2); measure:Hide() end
    list.track = ns.Fill(list, { 0.02, 0.05, 0.07 }, "BACKGROUND", 1)
    list.thumb = CreateFrame("Button", nil, list)
    list.thumb.fill = ns.Fill(list.thumb, C.line, "ARTWORK")
    list.thumb.fill:SetAllPoints()

    local field -- the search field, made the first time a page has one
    local function Field(o, w)
        if not o then if field then field:Hide() end return end
        if not field then
            field = CreateFrame("Frame", nil, list.view)
            ns.Box(field, C.ink, C.line, C.line)
            local edit = CreateFrame("EditBox", nil, field)
            field.edit = edit
            ns.SetFont(edit, 13)
            edit:SetAutoFocus(false)
            edit:SetMaxLetters(40)
            edit:SetTextColor(1, 1, 1)
            edit:SetPoint("TOPLEFT", U(9), -2); edit:SetPoint("BOTTOMRIGHT", -U(28), 2)
            field.hint = ns.Text(field, 13, C.soft)
            field.hint:SetPoint("LEFT", U(9), 0)
            field.clear = ns.Button(field, 13)
            field.clear:SetSize(U(20), U(20)); field.clear:SetPoint("RIGHT", -U(4), 0)
            local function Changed() field.hint:SetShown(edit:GetText() == ""); field.clear:SetShown(edit:GetText() ~= "") end
            field.Changed = Changed
            edit:SetScript("OnTextChanged", function(_, user) Changed(); if user then field.change(edit:GetText()) end end)
            edit:SetScript("OnEditFocusGained", function() ns.typing = edit end)
            edit:SetScript("OnEnterPressed", function() edit:ClearFocus() end)
            edit:SetScript("OnEscapePressed", function()
                if edit:GetText() ~= "" then edit:SetText(""); Changed(); field.change("") else edit:ClearFocus() end
            end)
            field.clear.Set("×", function() edit:SetText(""); edit:ClearFocus(); Changed(); field.change("") end, { quiet = true })
            field:SetScript("OnHide", function() edit:ClearFocus() end)
        end
        field.change = o.search[3]
        field.hint:SetText(o.search[1])
        if field.edit:GetText() ~= (o.search[2] or "") then field.edit:SetText(o.search[2] or "") end
        field.Changed()
        local room = 0
        for _, b in ipairs(o.buttons or {}) do room = room + Want(b) + U(6) end
        field:SetSize(max(1, w - room), U(28))
        field:ClearAllPoints(); field:SetPoint("TOPLEFT", list.view, "TOPLEFT", 0, list.at - o.y)
        field:SetFrameLevel(list.view:GetFrameLevel() + 5)
        field:Show()
    end
    list.Field = function() return field end

    local function Range() return max(0, list.high - list.view:GetHeight()) end

    function list.Draw()
        local w, h = list.view:GetWidth(), list.view:GetHeight()
        list.at = Clamp(round(list.at), 0, Range())
        local n, searching = 0, nil
        for _, o in ipairs(list.items) do
            if o.search and o.y + o.h > list.at and o.y < list.at + h then searching = o end
            if o.y + o.h > list.at and o.y < list.at + h then
                n = n + 1
                local r = list.rows[n]
                if not r then r = NewRow(list); list.rows[n] = r end
                if r.item ~= o then DrawRow(r, o, w) end
                r:ClearAllPoints()
                r:SetSize(w, max(1, o.h - ((o.head or o.text or o.cells or o.search) and 0 or U(GAP))))
                r:SetPoint("TOPLEFT", list.view, "TOPLEFT", 0, list.at - o.y)
                r:Show()
            end
        end
        for i = n + 1, #list.rows do list.rows[i]:Hide(); list.rows[i].item = nil end
        Field(searching, w)
        local range = Range()
        list.thumb:SetShown(range > 0); list.track:SetShown(range > 0)
        if range > 0 then
            local th = max(U(24), h * h / list.high)
            list.thumb:SetSize(U(6), th)
            list.thumb:ClearAllPoints()
            list.thumb:SetPoint("TOPRIGHT", 0, -(h - th) * list.at / range)
        end
    end

    function list.Set(items, keep)
        list.items = items
        if not keep then list.at = 0 end
        local y, w = 0, list.view:GetWidth()
        for _, o in ipairs(items) do o.h = Measure(o, w); o.y = y; y = y + o.h end
        list.high = y
        for _, o in ipairs(items) do
            if o.reveal then list.at, o.reveal = min(o.y, max(list.at, o.y + o.h - list.view:GetHeight())), nil end
        end
        for _, r in ipairs(list.rows) do r.item = nil end
        list.Draw()
    end

    function list.Resize(w, h)
        list:SetSize(w, h)
        list.view:SetSize(w - U(12), h)
        list.view:ClearAllPoints(); list.view:SetPoint("TOPLEFT")
        list.track:ClearAllPoints(); list.track:SetPoint("TOPRIGHT"); list.track:SetSize(U(6), h)
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, d) list.at = list.at - d * U(60); list.Draw() end)
    list.thumb:SetScript("OnMouseDown", function()
        local _, y = GetCursorPosition()
        list.drag = { y / list:GetEffectiveScale(), list.at }
    end)
    list.thumb:SetScript("OnMouseUp", function() list.drag = nil end)
    list:SetScript("OnHide", function() list.drag = nil end)
    list:SetScript("OnUpdate", function()
        if not list.drag then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then list.drag = nil; return end
        local _, y = GetCursorPosition()
        local h = list.view:GetHeight()
        local free = h - max(U(24), h * h / list.high)
        if free > 0 then list.at = list.drag[2] + (list.drag[1] - y / list:GetEffectiveScale()) * Range() / free; list.Draw() end
    end)
    return list
end
