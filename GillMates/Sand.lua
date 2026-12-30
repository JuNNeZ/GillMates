-- The bottom of the aquarium: sand that can be shaped, decorations with weight, the current, the chest and what lies buried.
-- The sand is one height for each of the 320 columns. Only columns that differ from the painted background are drawn.
local _, ns = ...
local L, Clamp = ns.L, ns.Clamp
local S = ns.scene
local floor, abs, max, min, random = math.floor, math.abs, math.max, math.min, math.random
local sin, cos, pi = math.sin, math.cos, math.pi
local kit = S.kit
local Put, Part = kit.Put, kit.Part

local G = {}
ns.sand = G
local LAST, TOP, LOW = 319, 118, 170
local WATER, DIG = 180, 110 -- where the background file keeps the water behind the sand
local base, height, line, flat, hold, faces = {}, {}, {}, {}, {}, {}
local tank, theme, bed
local clock, awake, tick, dirty, quiet = 0, false, 0, false, 0
local shape = 0 -- counts every change of the sand, so what stands on it only has to look again when it moved

local function At(x) return x < 0 and 0 or x > LAST and LAST or floor(x + 0.5) end
function G.Floor(x) return flat[At(x)] or 160 end
function G.Shift(x) x = At(x); return height[x] and height[x] - base[x] or 0 end
local Shift = G.Shift
local function Mine() return not ns.guest end

---------------------------------------------------------------- keeping the shape
local function Save()
    if not tank or tank ~= ns.db.tanks.F and tank ~= ns.db.tanks.S then return end
    local out, any = {}, false
    for i = 0, 159 do
        local d = Clamp(floor(height[i * 2] - base[i * 2] + 0.5), -30, 30)
        if d ~= 0 then any = true end
        out[i + 1] = string.char(78 + d)
    end
    tank.bed = any and table.concat(out) or nil
end
local function Load()
    bed = ns.beds[theme] or ns.beds.soe
    local l = bed.line
    for i = 3, #l, 2 do
        for x = l[i - 2], l[i] do base[x] = l[i - 1] + (l[i + 1] - l[i - 1]) * (x - l[i - 2]) / (l[i] - l[i - 2]) end
    end
    local kept = type(tank.bed) == "string" and #tank.bed == 160 and tank.bed
    for x = 0, LAST do
        local d = 0
        if kept then
            local i = floor(x / 2)
            local a, b = kept:byte(i + 1) - 78, kept:byte(min(160, i + 2)) - 78
            d = Clamp(x % 2 == 0 and a or (a + b) / 2, -30, 30)
        end
        height[x] = Clamp(base[x] + d, TOP, LOW)
        line[x], flat[x], faces[x] = floor(base[x] + 0.5), floor(height[x] + 0.5), nil
    end
    shape = shape + 1
end
function G.Keep() if tank and base[0] then Save() end end -- so the shape can be copied right now
function G.Reload(t) if tank == t then tank = nil end end -- the next Layout reads the shape again instead of keeping the old one
function G.Smooth()
    if not tank then return end
    shape = shape + 1
    for x = 0, LAST do height[x], flat[x] = base[x], line[x] end
    dirty = true
    Save()
    G.WakeAll()
end
function G.Shaped() return tank ~= nil and tank.bed ~= nil end

---------------------------------------------------------------- one step back while arranging
-- Before every change the decorations, the storage and the sand are remembered. It only lasts until the game closes.
local STEPS = 20
local steps = {}
local function Copy(from) local to = {}; for k, v in pairs(from) do to[k] = v end return to end
local function AddDecor(stock, decor)
    for _, d in ipairs(decor) do stock[d.k] = (stock[d.k] or 0) + 1 end
end
local function Pieces() -- a purchase or find makes the old steps unusable
    local owned = Copy(ns.db.store)
    AddDecor(owned, ns.db.tanks.F.decor)
    AddDecor(owned, ns.db.tanks.S.decor)
    return owned
end
local function SamePieces(a, b)
    for k, v in pairs(a) do if b[k] ~= v then return false end end
    for k, v in pairs(b) do if a[k] ~= v then return false end end
    return true
end
-- layout: a saved layout is about to be used, which can also change the background and the current
function G.Remember(layout)
    if not Mine() or not tank or not base[0] or tank ~= ns.Tank(ns.db.view) then return end
    local last, owned = steps[#steps], Pieces()
    if last and not SamePieces(last.all, owned) then steps = {} end
    Save()
    local step = { tank = tank, theme = theme, after = layout and layout.theme or theme, layout = layout and true or nil, bed = tank.bed, flow = tank.flow, decor = {}, all = owned }
    for i, d in ipairs(tank.decor) do step.decor[i] = Copy(d) end
    steps[#steps + 1] = step
    local first, n = nil, 0
    for i, s in ipairs(steps) do if s.tank == tank then first, n = first or i, n + 1 end end
    if n > STEPS then table.remove(steps, first) end
end
local function Last() -- each aquarium has steps of its own
    local at, n = nil, 0
    for i, s in ipairs(steps) do if s.tank == tank then at, n = i, n + 1 end end
    return at, n
end
local function RestoredStock(step)
    if not step or not Mine() or step.tank ~= tank or step.after ~= theme then return end
    if not SamePieces(step.all, Pieces()) then return end

    -- Trade only the decorations in this tank with today's shared stock.
    local stock = Copy(ns.db.store)
    AddDecor(stock, tank.decor)
    for _, d in ipairs(step.decor) do
        local remaining = (stock[d.k] or 0) - 1
        if remaining < 0 then return end
        stock[d.k] = remaining > 0 and remaining or nil
    end
    return stock
end
function G.Steps() local at, n = Last(); return RestoredStock(steps[at]) and n or 0 end
function G.LayoutUsed() return G.Steps() > 0 and steps[Last()].layout == true end -- the last change was a saved layout
function G.Undo()
    local at = Last()
    local step = steps[at]
    local stock = RestoredStock(step)
    if not stock then return false end
    table.remove(steps, at)
    tank.decor, tank.bed, ns.db.store = step.decor, step.bed, stock
    if step.layout then tank.theme, tank.flow = step.theme, step.flow end
    tank = nil
    G.Layout()
    if step.layout then ns.Fire("size", ns.db.view) end
    ns.CheckThemes()
    ns.Fire("decor")
    return true
end

---------------------------------------------------------------- moving sand
-- Sand is never made or lost: what leaves one column lands in another
local function Push(from, to, amount)
    if from < 0 or to < 0 or from > LAST or to > LAST then return 0 end
    amount = min(amount * (hold[from] or 1), height[to] - TOP, LOW - height[from])
    if amount <= 0 then return 0 end
    height[from], height[to], shape = height[from] + amount, height[to] - amount, shape + 1
    return amount
end
local function Stir() awake, quiet = true, 0 end
function G.Push(from, to, amount) local n = Push(At(from), At(to), amount); if n > 0 then Stir() end return n end

-- Air goes all the way up, however deep it starts
function G.Bubble(x, y, vx, vy) Part(x, y, vx, vy, max(0.3, (y - kit.view().y) / -vy + 0.5), nil, true) end

local plumeAt = 0
function G.Plume(x, y, n, kick, dir)
    if clock - plumeAt < 0.09 or not bed then return end
    plumeAt = clock
    for i = 1, n do
        Part(x + random(-3, 3), y - 1 - i % 3, (random() - 0.5) * 9 + (dir or 0) * 6 * kick, -(3 + random() * 9) * kick, 0.6 + random() * 0.5, bed.sand[3], nil, nil, 0.45 + 0.4 * min(1, bed.silt))
    end
end

-- The hand draws from a to b and takes sand along
function G.Shape(ax, ay, bx, by, strength)
    if by < G.Floor(bx) - 10 then return end
    local dir = bx >= ax and 1 or -1
    for x = At(min(ax, bx)), At(max(ax, bx)), 2 do
        for d = -4, 4 do Push(x + d, x + dir * 15 + d, strength * (1 - abs(d) * 0.155)) end
    end
    Stir()
    G.Plume(bx, max(by, G.Floor(bx)), 6, 1.1, dir)
end

-- Steep sides give way, and quick currents round the edges
local function Settle()
    tick = tick + 1
    local moved, best, bestAt, bestDir = 0, 0, nil, nil
    for i = 1, LAST do
        local x = tick % 2 == 0 and i or LAST + 1 - i
        local diff = height[x] - height[x - 1]
        local steep = abs(diff)
        if (x + tick) % 2 == 0 and steep > ((faces[x] or -9) > clock - 0.21 and 0.94 or 1.54) then
            local dir = diff > 0 and 1 or -1
            local from = dir > 0 and x - 1 or x
            local n = Push(from, from + dir, min(1.25, (steep - 0.84) * 0.34))
            if n > 0.025 then
                faces[x], moved = clock, moved + n
                if n > best then best, bestAt, bestDir = n, from, dir end
            end
        elseif bed.flow > 0.6 and steep > 0.8 and (x + tick) % 5 == 0 then
            local dir = diff > 0 and 1 or -1
            local from = dir > 0 and x - 1 or x
            Push(from, from + dir, 0.034 * bed.flow)
        end
    end
    if best > 0.48 then
        for i = 1, 2 do Part(bestAt - bestDir * i, flat[bestAt] - 1, bestDir * (17 + best * 13), 9, 0.4, bed.sand[3]) end
    end
    for x = 0, LAST do
        local y = floor(height[x] + 0.5)
        if y ~= flat[x] then flat[x], dirty = y, true end
    end
    quiet = moved > 0.03 and 0 or quiet + 1
    if quiet > 24 then awake = false; Save() end
    G.WakeMoved()
end

---------------------------------------------------------------- drawing what has changed
local dug, fill, rim = {}, {}, {}
local round = 0 -- which drawing a bar belongs to
local function Bar(pool, sub, x, y, w, h, c)
    local t = pool[x]
    if not t then t = ns.Tex(S.water, "Bag_soe.tga", "BACKGROUND", sub); pool[x] = t end
    local same = t.on and t.y == y and t.wide == w and t.high == h and t.theme == theme and t.k == S.k and t.glass == S.glass
    t.round = round
    if same then return end
    t.on, t.y, t.wide, t.high, t.theme, t.k, t.glass = true, y, w, h, theme, S.k, S.glass
    if c then t:SetColorTexture(c[1], c[2], c[3], 1) end
    t:SetSize(w * S.k, h * S.k)
    t:SetAlpha(S.glass)
    Put(t, x, y)
    t:Show()
    return t
end
local function Mix(a, b, u) return { a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u } end
local function Draw()
    dirty = false
    round = round + 1
    local view, x = kit.view(), nil
    local shade, light = Mix(bed.sand[2], { 0.11, 0.145, 0.17 }, 0.27), Mix(bed.sand[1], bed.sand[3], 0.54)
    x = max(0, floor(view.x))
    local last = min(LAST, floor(view.r))
    while x <= last do
        local a, b, w = line[x], flat[x], 1
        while x + w <= last and line[x + w] == a and flat[x + w] == b do w = w + 1 end
        if b > a then -- a hollow: the water behind shows
            local t = Bar(dug, 1, x, a, w, b - a)
            if t then
                t:SetTexture(ns.MEDIA .. "Bag_" .. theme .. ".tga", "CLAMP", "CLAMP", "NEAREST")
                t:SetTexCoord(x / 512, (x + w) / 512, (WATER + a - DIG) / 256, (WATER + b - DIG) / 256)
            end
            Bar(rim, 2, x, b, w, 2, shade)
        elseif b < a then
            Bar(fill, 1, x, b, w, a - b + 2, bed.sand[1])
            Bar(rim, 2, x, b, w, 1, light)
        end
        x = x + w
    end
    for _, pool in ipairs({ dug, fill, rim }) do for _, t in pairs(pool) do if t.on and t.round ~= round then t.on = false; t:Hide() end end end
end

---------------------------------------------------------------- tracks and ripples
local MARKS = 180
local marks, markBy, nextMark, waves = {}, {}, 0, {}
local LIFE = { nest = 39, drag = 14.8, mouse = 9.7, fish = 9.7 }
function G.Mark(x, y, power, kind)
    x, y = floor(x / 2) * 2, floor(y + 0.5)
    if not bed or x < 1 or x > LAST - 1 or y < G.Floor(x) + 2 or y > 177 then return end
    local key = y * 320 + x
    local m = markBy[key]
    if not m then
        nextMark = nextMark % MARKS + 1
        m = marks[nextMark]
        if not m then m = ns.Art(S.water, "spor", "BACKGROUND", 3); marks[nextMark] = m end
        if m.key then markBy[m.key] = nil end
        m.key, m.x, m.y, m.power = key, x, y, 0
        markBy[key] = m
        kit.Fit(m)
        m:SetVertexColor(bed.sand[3][1], bed.sand[3][2], bed.sand[3][3])
        Put(m, x, y)
    end
    m.power, m.born, m.life = min(1, max(m.power, power) + 0.08), clock, LIFE[kind] / (bed.flow * 0.48 + 0.66)
    m:SetAlpha(m.power * S.glass)
    m:Show()
end
function G.Trace(ax, ay, bx, by, power, kind)
    local n = max(1, floor(max(abs(ax - bx), abs(ay - by)) / 2))
    if n > 60 then return end
    for i = 1, n do G.Mark(ax + (bx - ax) * i / n, ay + (by - ay) * i / n, power, kind) end
end
local function ClearMarks()
    for _, m in ipairs(marks) do if m.key then markBy[m.key] = nil; m.key = nil; m:Hide() end end
end
local function UpdateMarks()
    for _, m in ipairs(marks) do
        if m.key then
            local left = 1 - (clock - m.born) / m.life
            if left <= 0.08 or m.y < G.Floor(m.x) + 2 then markBy[m.key] = nil; m.key = nil; m:Hide()
            else m:SetAlpha(m.power * left * S.glass) end
        end
    end
    for i = 1, 6 do -- the current writes small ripples in the sand
        local t = waves[i]
        if not t then t = ns.Art(S.water, "krus", "BACKGROUND", 3); waves[i] = t end
        local at = clock * 0.35 * (0.3 + bed.flow) + i * 0.37
        local x = 20 + (i - 1) * 53 + (at * 7) % 21 * (G.Turned() < 0 and -1 or 1)
        kit.Fit(t)
        t:SetVertexColor(bed.sand[3][1], bed.sand[3][2], bed.sand[3][3])
        t:SetAlpha(min(1, 0.25 + bed.flow * 0.5) * sin((at * 7 % 21) / 21 * pi) * S.glass)
        Put(t, x, max(G.Floor(x), G.Floor(x + 8)) + 5 + i % 3)
        t:Show()
    end
end

---------------------------------------------------------------- the current
-- The filter blows into the water, and can be turned. Large decorations give shelter.
local ANGLES = { 0, 24, 49, 76, -21, -44 }
local CELL = 16
local field, fieldDirty = {}, true
local heading = 0 -- turns slowly to the angle that was chosen
local function Source()
    local view, level = kit.view(), Mine() and ns.GearLevel("filter") or 0
    if level > 0 then return view.x + 14, view.y + view.h / 3 + 8, 17 + level * 3 end
end
function G.Turned() return Source() and ANGLES[tank and tank.flow or 1] < -30 and -1 or 1 end
local function BuildField()
    fieldDirty = false
    local sx, sy, power = Source()
    local a = heading * pi / 180
    local ca, sa = cos(a), sin(a)
    for i = 0, 20 do
        for j = 0, 11 do
            local x, y = i * CELL + CELL / 2, j * CELL + CELL / 2
            local u, v = (2 + 2.5 * bed.flow) * (1 - Clamp((y - 10) / 147, 0, 1) * 0.7), 0
            if sx then
                local reach, across = (x - sx) * ca + (y - sy) * sa, -(x - sx) * sa + (y - sy) * ca
                local jet = reach < -8 and 0 or math.exp(-(across / (12 + max(0, reach) * 0.24)) ^ 2 - max(0, reach) / 260)
                u, v = u + power * jet * ca, v + power * jet * sa
            end
            for _, d in ipairs(tank.decor) do
                local s = ns.decorBy[d.k]
                if s and not s.plant and s.w > 24 then
                    local p = G.Pose(d)
                    local far, up = abs(x - p.x), p.y - s.h - y
                    if far < s.w * 0.5 + 34 and up < 24 and y < p.y + 5 then
                        if G.Arch(d, y) then u, v = u * 1.2, v * 0.6 -- through the arch
                        else -- slower behind it, and lifted over it in front
                            local near = 1 - far / (s.w * 0.5 + 34)
                            local along = (x - p.x) * (u < 0 and -1 or 1)
                            if along < s.w * 0.3 then v = v - near * abs(u) * 0.45 end
                            u = u * (1 - near * (along >= 0 and 0.75 or 0.4))
                        end
                    end
                end
            end
            local above = G.Floor(x) - y -- along the ground near the ground
            if above < 12 then v = v * Clamp(above / 12, 0, 1); u = u * (0.6 + 0.4 * Clamp(above / 12, 0, 1)) end
            local c = field[j * 32 + i]
            if c then c[1], c[2] = u, v else field[j * 32 + i] = { u, v } end
        end
    end
end
-- Is there a way through the stone arch here? Not when it has tipped over or is full of sand
function G.Arch(d, y)
    local p = G.Pose(d)
    return d.k == "sten" and abs(p.a) < 0.36 and (not y or y > p.y - 18 and y < p.y - 1) and G.Floor(p.x) > p.y - 9
end
local STILL = { 0, 0 }
function G.Current(x, y)
    if not tank then return 0, 0 end
    if fieldDirty then BuildField() end
    local c = field[floor(Clamp(y, 0, 180) / CELL) * 32 + floor(Clamp(x, 0, LAST) / CELL)] or STILL
    return c[1], c[2]
end
function G.TurnFlow()
    if not Mine() or not Source() then return false end
    tank.flow = (tank.flow or 1) % #ANGLES + 1
    fieldDirty = true
    local x, y = Source()
    local a = ANGLES[tank.flow] * pi / 180
    for i = 1, 14 do Part(x + cos(a) * i * 5, y + sin(a) * i * 5, cos(a) * 40, sin(a) * 40, 0.7 + i * 0.05, { 0.75, 0.92, 0.88 }) end
    ns.Fire("sound", "tap")
    ns.Say(L("Du drejer strømmen. Planter, foder og sand følger med.", "You turn the current. Plants, food and sand follow it."))
    ns.Saw("current")
    return true
end
function G.OnFilter(x, y)
    if not Source() then return false end
    local view = kit.view()
    return x < view.x + 17 and y > view.y + view.h / 3 - 2 and y < view.y + view.h / 3 + 36
end
local driftAt = 0
local driftFrom = 0
local function Drift() -- strong water at the bottom moves the sand a little, never more than a shallow bank. It does not wake the sand.
    driftFrom = (driftFrom + 1) % 3
    for x = 22 + driftFrom * 9, 298, 27 do
        local u = G.Current(x, G.Floor(x) - 4)
        if abs(u) > 11 then
            local to = x + (u > 0 and 6 or -6)
            if Shift(x) < 4 and Shift(to) > -4 then
                for d = -5, 5 do Push(x + d, to + d, abs(u) * 0.0048 * (1 - abs(d) / 6)) end
                for i = x - 11, x + 11 do
                    local y = floor(height[i] + 0.5)
                    if y ~= flat[i] then flat[i], dirty = y, true end
                end
                if random() < 0.04 then Part(x, G.Floor(x) - 1, u, -2, 0.5, bed.sand[3]) end
            end
        end
    end
end

---------------------------------------------------------------- decorations with weight
-- mass, how deep it sinks, how well it holds on a slope, and how it stands: f may tip over, r rises again, l never tilts
local BODY = {
    kiste = { 3.2, 3, 0.11, "f" }, anker = { 2.55, 2.3, 0.13, "f" }, sten = { 4.7, 3.5, 0.17, "f" }, kranie = { 1.55, 1.4, 0.11, "f" },
    vrag = { 5, 3, 0.14, "f" }, s_c = { 1.6, 1.4, 0.1, "f" }, s_e = { 2, 2, 0.16, "f" }, s_d = { 1.6, 1.2, 0.16, "f" },
    lygte = { 1.55, 1.2, 0.05, "r" }, s_i = { 1.7, 1.3, 0.055, "l" }, slot = { 6, 3, 0.3, "l" }, koral = { 2, 2, 0.2, "l" },
    s_h = { 4, 3, 0.2, "l" }, s_j = { 1.5, 1.5, 0.2, "l" }, slange = { 0.8, 0, 0.3, "l" }, drivtoemmer = { 0.9, 1, 0.1, "f" }, flaskeskib = { 0.7, 1, 0.1, "f" },
}
local USUAL = { 1.8, 1.5, 0.08, "r" }
local TILT = pi / 24
local WAIT, RISE = 2600, 4600
local pose = setmetatable({}, { __mode = "k" })
local moving = false
G.STANDS = { "f", "r", "l" }
function G.Stand(d) return d.o or (BODY[d.k] or USUAL)[4] end
local function Floats(d) return (d.k == "drivtoemmer" or d.k == "flaskeskib") and not d.v end
G.Floats = Floats

local function Rest(d, x)
    local s = ns.decorBy[d.k]
    local r = max(2, floor(min(13, s.w * 0.32)))
    return Clamp(d.y - base[At(d.x)] + base[At(x)] + min(Shift(x - r) + 2, Shift(x), Shift(x + r) + 2), TOP + 4, 178) - (d.up or 0)
end
function G.Pose(d)
    local p = pose[d]
    if not p then p = { a = (d.a or 0) * TILT, sink = 0, vx = 0, vy = 0, spin = 0, still = 0 }; pose[d] = p end
    if not p.awake and not p.held and (p.shape ~= shape or p.dx ~= d.x or p.dy ~= d.y or p.da ~= d.a or p.up ~= d.up) then
        p.shape, p.dx, p.dy, p.da, p.up = shape, d.x, d.y, d.a, d.up
        p.x, p.y, p.a = d.x, tank and base[0] and Rest(d, d.x) or d.y, (d.a or 0) * TILT
    end
    return p
end
local Pose = G.Pose
local function Extent(d, p)
    local s = ns.decorBy[d.k]
    local c, n = abs(cos(p.a)), abs(sin(p.a))
    return (s.w * c + s.h * n) * 0.88, (s.h * c + s.w * n) * 0.94
end
G.Extent = Extent
local function Wake(d)
    local s = ns.decorBy[d.k]
    if not s or s.plant then return end
    local p = Pose(d)
    if not p.awake then p.awake, p.still, p.rest, p.tries, p.shape = true, 0, nil, nil, nil; d.up = nil end
    moving = true
end
function G.WakeAll() if tank then for _, d in ipairs(tank.decor) do Wake(d) end end end
function G.WakeMoved() -- the sand under it is not where it was
    if not Mine() then return end
    for _, d in ipairs(tank.decor) do
        local p, s = pose[d], ns.decorBy[d.k]
        if p and s and not s.plant and not p.awake and not p.held then
            local now = Rest(d, d.x)
            if p.y and abs(now - p.y) >= 1 then local y = p.y; Wake(d); p.y = min(y, now) end
        end
    end
end
local function WakeNear(x, w) for _, d in ipairs(tank.decor) do if abs(Pose(d).x - x) < w and (d.up or d.a) then Wake(d) end end end

local function Sleep(d, p)
    local x = Clamp(floor(p.x + 0.5), 6, 314)
    local offset = d.y - base[At(d.x)]
    if not Floats(d) then
        d.x, d.y = x, Clamp(floor(offset + base[At(x)] + 0.5), 130, 177)
        local step = floor(p.a / TILT + 0.5)
        d.a = step ~= 0 and step or nil
        local gap = floor(Rest(d, x) - p.y + p.sink + 0.5)
        d.up = gap > 2 and gap or nil -- it leans on something
    end
    p.awake, p.vx, p.vy, p.spin, p.rise, p.rest, p.time, p.shape = nil, 0, 0, 0, nil, nil, nil, nil
    fieldDirty = true
end

local function Collide(a, b, p, q)
    if abs((a.y - base[At(a.x)]) - (b.y - base[At(b.x)])) >= 5 then return end
    local aw, ah = Extent(a, p)
    local bw, bh = Extent(b, q)
    local x, y = q.x - p.x, q.y - bh / 2 - (p.y - ah / 2)
    local ox, oy = (aw + bw) * 0.41 - abs(x), (ah + bh) * 0.41 - abs(y)
    if ox <= 0 or oy <= 0 then return end
    local side = ox < oy or abs(y) < 4
    local sign = (side and x or y) < 0 and -1 or 1
    local ia, ib = p.held and 0 or 1 / (BODY[a.k] or USUAL)[1], q.held and 0 or 1 / (BODY[b.k] or USUAL)[1]
    if ia + ib == 0 then return end
    if not q.awake and not q.held then Wake(b) end
    local at, v = side and "x" or "y", side and "vx" or "vy"
    local fix = max(0, (side and ox or oy) - 0.3) * 0.65 / (ia + ib)
    p[at], q[at] = p[at] - fix * ia * sign, q[at] + fix * ib * sign
    local n = (q[v] - p[v]) * sign
    if n >= 0 then return end
    local j = -n * 1.12 / (ia + ib)
    p[v], q[v] = p[v] - j * ia * sign, q[v] + j * ib * sign
    if j > 0.017 then
        local sa, sb, twist = ns.decorBy[a.k], ns.decorBy[b.k], side and 1 or 0.53
        if ia > 0 and G.Stand(a) ~= "l" then p.rise, p.rest, p.spin = nil, nil, p.spin - j * ia * sign * (sa.h > sa.w * 1.17 and 0.093 or 0.02) * twist end
        if ib > 0 and G.Stand(b) ~= "l" then q.rise, q.rest, q.spin = nil, nil, q.spin + j * ib * sign * (sb.h > sb.w * 1.17 and 0.093 or 0.02) * twist end
        if j > 0.12 then G.Plume((p.x + q.x) / 2, min(p.y, q.y), 6, 0.8, sign); ns.Fire("sound", "place") end
    end
end

-- Wood floats. A bottle rises until its mouth turns up, lets its air out and sinks.
local function Float(d, p, ms)
    local view = kit.view()
    local bottle = d.k == "flaskeskib"
    local goal = view.y + (bottle and 26 or 17)
    local u = G.Current(p.x, p.y - 4) / 1000
    p.vy = Clamp(p.vy + ms * (p.y > goal and -0.00048 or 0.00042), -0.055, 0.05) * 0.983 ^ (ms / 10)
    p.vx = p.vx + (u * 0.54 - p.vx) * min(1, ms * 0.0025)
    p.x, p.y = Clamp(p.x + p.vx * ms, view.x + 14, view.r - 14), p.y + p.vy * ms
    if p.x <= view.x + 14 or p.x >= view.r - 14 then p.vx = 0 end
    if G.Stand(d) ~= "l" then
        p.spin = (p.spin + ((bottle and 0 or -0.16) - p.a + sin(clock * 4.8) * 0.16) * ms * 0.00012) * 0.87 ^ (ms / 10)
        p.a = Clamp(p.a + p.spin * ms, -1.57, 1.57)
    end
    p.age = (p.age or 0) + ms
    if bottle and p.y < goal + 5 and abs(p.a) < 0.24 and p.age > 750 then
        d.v, p.age = 1, nil
        d.y = Clamp(floor(base[At(d.x)] + 6), 130, 177)
        for _ = 1, 9 do Part(p.x + random(-2, 2), p.y - 13, 0, -16 - random() * 14, 3, nil, true) end
        ns.Saw("bottle")
    end
end

local function Body(d, p, ms)
    local s, b, stand = ns.decorBy[d.k], BODY[d.k] or USUAL, G.Stand(d)
    if stand == "l" then p.a, p.spin = (d.a or 0) * TILT, 0 end
    local w = Extent(d, p)
    local r = max(2, floor(w * 0.34 + 0.5))
    local ground = Rest(d, p.x)
    local slope = (height[At(p.x + r)] - height[At(p.x - r)]) / (2 * r) - (base[At(p.x + r)] - base[At(p.x - r)]) / (2 * r) -- the painted slope is home ground
    local was = p.touch
    p.vy = min(0.18, p.vy + ms * 0.00056)
    local view = kit.view()
    p.x, p.y = Clamp(p.x + p.vx * ms, view.x + 6 + w * 0.3, view.r - 6 - w * 0.3), p.y + p.vy * ms
    p.touch = p.y >= ground + p.sink
    -- up again, slowly, once it lies still
    if stand == "r" and p.touch and abs(slope) <= min(0.43, b[3] * 2.4) then -- on a steeper side it would only fall again
        if not p.rise then
            if abs(p.a) >= 0.15 and abs(p.spin) <= 0.0011 and abs(p.vx) <= 0.008 then
                p.rest = (p.rest or 0) + ms
                if p.rest > WAIT and (p.tries or 0) < 2 then p.tries = (p.tries or 0) + 1; p.rise = { t = 0, a = p.a, foot = p.x - sin(p.a) * s.h * 0.4 } end
            else p.rest = nil end
        end
        if p.rise then
            local e = p.rise
            e.t = min(1, e.t + ms / RISE)
            p.a = e.a * (1 - e.t * e.t * (3 - 2 * e.t))
            p.x = Clamp(e.foot + sin(p.a) * s.h * 0.4, 8, 312)
            p.y, p.spin, p.vx, p.vy, p.still = Rest(d, p.x) + p.sink, 0, 0, 0, 0
            if e.t == 1 then p.rise, p.rest = nil, nil; ns.Saw("rise") end
            return
        end
    else p.rise, p.rest = nil, nil end
    if not p.touch then
        p.vx, p.spin = p.vx * 0.991 ^ (ms / 10), p.spin * 0.989 ^ (ms / 10)
    else
        if not was and p.vy > 0.045 then
            p.loaded = true
            G.Plume(p.x, ground, floor(3 + b[1]), 0.8 + b[1] * 0.09, p.vx < 0 and -1 or 1)
            ns.Fire("sound", "place")
        end
        p.y, p.vy = ground + p.sink, p.vy > 0.103 and -p.vy * 0.14 or 0
        if p.loaded and p.sink < b[2] then -- heavy things press the sand aside
            local gain = min(b[2] - p.sink, ms * b[1] * 0.00185)
            p.sink, p.y = p.sink + gain, p.y + gain
            for i = -2, 2 do G.Push(p.x + i, p.x + (i < 0 and -r - 2 or r + 2) + i, gain * 0.18) end
        end
        local slender = s.h > s.w * 1.17
        local lean = sin(p.a) * select(2, Extent(d, p)) * 0.28
        p.vx = (p.vx + slope * ms * 0.00059) * (slender and 0.965 or 0.943) ^ (ms / 10)
        if stand ~= "l" then
            if abs(p.a) > 0.68 then p.spin = p.spin + ((p.a < 0 and -1.51 or 1.51) - p.a) * ms * 0.000052
            else
                local loose = abs(lean) > r * (slender and 0.5 or 1.04) or slender and abs(slope) > b[3] * 2.7
                local goal = loose and (lean + slope * 7 < 0 and -1.51 or 1.51) or math.atan(slope) * 0.63
                p.spin = p.spin + (goal - p.a) * ms * (loose and 0.000045 or slender and 0.000041 or 0.000071)
            end
            p.spin = p.spin * 0.86 ^ (ms / 10)
        end
    end
    if stand ~= "l" then
        p.a = Clamp(p.a + p.spin * ms, -1.57, 1.57)
        if abs(p.spin) < 0.00017 and abs(p.a) < 0.053 then p.spin, p.a = 0, 0 end
    end
    if abs(p.vx) < 0.00034 or p.touch and abs(slope) < b[3] and abs(p.vx) < 0.004 then p.vx = 0 end -- it holds on a gentle side
end

local function Move(dt)
    local all = tank.decor
    local steps = max(1, floor(dt * 100 + 0.5))
    local ms = dt * 1000 / steps
    for _ = 1, steps do
        for i = 1, #all do
            local d = all[i]
            local p = pose[d]
            if p and p.awake and not p.held then if Floats(d) then Float(d, p, ms) else Body(d, p, ms) end end
        end
        for i = 1, #all do
            local a = all[i]
            local p = pose[a]
            if p and p.awake and not Floats(a) then
                for j = 1, #all do
                    local b = all[j]
                    if b ~= a and not Floats(b) and not (ns.decorBy[b.k] or ns.decorBy.tang).plant then
                        local q = Pose(b)
                        if j > i or not q.awake then Collide(a, b, p, q) end
                    end
                end
            end
        end
    end
    moving = false
    for i = 1, #all do
        local d = all[i]
        local p = pose[d]
        if p and p.awake then
            local go = abs(p.x - (p.lx or 0)) + abs(p.y - (p.ly or 0)) + abs(p.a - (p.la or 0)) * 12 -- since it last went anywhere
            if go > 1.6 or Floats(d) or p.rise then p.lx, p.ly, p.la, p.still = p.x, p.y, p.a, 0 else p.still = p.still + dt end
            p.time = (p.time or 0) + dt
            local waiting = G.Stand(d) == "r" and abs(p.a) >= 0.15 and p.touch and (p.tries or 0) < 2
            if not p.held and (p.still > (waiting and 9 or 1.2) or p.time > 40 and p.touch) then Sleep(d, p) else moving = true end
        end
    end
end

-- The hand: held by the top it hangs, held by the side it tips, and it keeps a little of the speed when let go
function G.Hold(d, x, y)
    local p, s = Pose(d), ns.decorBy[d.k]
    WakeNear(p.x, 70)
    if d.v then d.v = nil end
    p.awake, p.held, p.sink, p.loaded, p.rise, p.rest = not s.plant or nil, true, 0, nil, nil, nil
    p.gx, p.gy, p.at, p.spin, p.vx, p.vy, p.time = x - p.x, y - p.y, clock, 0, 0, 0, 0
    d.up = nil
end
function G.Drag(d, x, y)
    local p, s, view = Pose(d), ns.decorBy[d.k], kit.view()
    if not p.held then return end
    local ox, oy = p.x, p.y
    p.x = Clamp(x - p.gx, view.x + 6, view.r - 6)
    p.y = Clamp(y - p.gy, view.y + min(s.h, 40) + 6, 177)
    local ms = max(15, (clock - p.at) * 1000)
    if p.x ~= ox or p.y ~= oy then p.vx, p.vy, p.at = Clamp((p.x - ox) / ms, -0.075, 0.075), Clamp((p.y - oy) / ms, -0.06, 0.08), clock end
    if not s.plant and G.Stand(d) ~= "l" then
        local top, edge = -p.gy > s.h * 0.55, abs(p.gx) > s.w * 0.28
        local lifted = p.y < G.Floor(p.x) + 2
        local goal = lifted and (edge and (p.gx > 0 and -0.42 or 0.42) or top and Clamp(p.vx * 9, -0.5, 0.5)) or p.a
        p.a = p.a + (goal - p.a) * 0.18
    end
    if p.y > G.Floor(p.x) + 2 and abs(p.x - ox) > 0.5 then -- it ploughs through the sand
        local dir = p.x > ox and 1 or -1
        G.Trace(ox - dir * 4, oy - 1, p.x - dir * 4, p.y - 1, 0.9, "drag")
        if abs(p.x - ox) > 2 then
            G.Plume(p.x - dir * 4, p.y - 1, 6, 1.2, dir)
            if not s.plant then for x = At(min(ox, p.x)), At(max(ox, p.x)), 3 do Push(x, x + dir * 12, 0.3) end Stir() end
        end
    end
end
function G.Drop(d)
    local p, s = Pose(d), ns.decorBy[d.k]
    if not p.held then return end
    p.held, p.shape = nil, nil
    p.a = G.Stand(d) == "l" and 0 or p.a
    d.x = Clamp(floor(p.x + 0.5), 6, 314)
    local deep = p.y - height[At(p.x)]
    d.y = Clamp(floor((deep >= 2 and deep or 4) + base[At(d.x)] + 0.5), 130, 177)
    if s.plant then d.r = GetServerTime()
    else
        if clock - p.at > 0.1 then p.vx, p.vy = 0, 0 end
        p.awake, p.touch, p.still, p.age, p.tries = true, false, 0, 0, nil
        moving = true
    end
    WakeNear(p.x, 70)
    G.Decor(true)
end
function G.SetStand(d)
    local now = G.Stand(d)
    local to = now == "f" and "r" or now == "r" and "l" or "f"
    d.o = to ~= (BODY[d.k] or USUAL)[4] and to or nil
    Wake(d)
end
local STAND = { f = { "Kan vælte", "Can tip over" }, r = { "Rejser sig igen", "Rises again" }, l = { "Står fast", "Stands firm" } }
function G.StandName(d) local n = STAND[G.Stand(d)]; return L(n[1], n[2]) end
L("Kan vælte", "Can tip over"); L("Rejser sig igen", "Rises again"); L("Står fast", "Stands firm")

---------------------------------------------------------------- plants take root
local ROOT = 20
local rooting
function G.Loose(d) return d.r and Clamp(1 - (GetServerTime() - d.r) / ROOT, 0, 1) or 0 end
-- After every change of the decorations: roots hold the sand, and wood goes up
function G.Decor(wakeSupported)
    if not tank then return end
    for x in pairs(hold) do hold[x] = nil end
    rooting = nil
    for _, d in ipairs(tank.decor) do
        local s = ns.decorBy[d.k]
        if s and s.plant and G.Loose(d) >= 0.5 then rooting = d.r + ROOT / 2
        elseif s and s.plant then
            for i = -10, 10 do local x = d.x + i; if x >= 0 and x <= LAST then hold[x] = min(hold[x] or 1, 1 - 0.63 * (1 - abs(i) / 11)) end end
        elseif Floats(d) and not Pose(d).awake then
            local p = Pose(d)
            p.y = kit.view().y + 24
            p.awake, moving = true, true
        elseif wakeSupported and Mine() and d.up then Wake(d) end -- what it leaned on may be gone
    end
    fieldDirty = true
end

---------------------------------------------------------------- the treasure chest
-- It opens by itself now and then. Mostly air, sometimes a pearl, and very rarely the Tidal Compass.
local ROLLS, PEARLS = 60, 3
local chest = setmetatable({}, { __mode = "k" })
local function Today() return date("%Y%m%d") end
local function Roll()
    if not Mine() then return "air" end
    local db = ns.db
    local c = db.chest
    if not c or c.day ~= Today() then c = { day = Today(), rolls = 0, pearls = 0 }; db.chest = c end
    if c.rolls >= ROLLS then return "air" end
    c.rolls = c.rolls + 1
    local r = random()
    if r < 0.002 and not db.compass then return "rare" end
    if r < 0.06 and c.pearls < PEARLS then c.pearls = c.pearls + 1; return "pearl" end
    return "air"
end
function G.Open(d, kind)
    local c, p = chest[d], Pose(d)
    if not c then c = { wait = 6 + random() * 12, ready = 0 }; chest[d] = c end
    if c.t or p.held or p.awake or abs(p.a) > 0.2 then return false end
    c.t, c.air, c.kind = 0, 0, kind or clock >= c.ready and Roll() or "air"
    if clock >= c.ready then c.ready = clock + 18 end
    c.wait = 18 + random() * 16
    return true
end
function G.Chest(d, dt) -- returns which picture: 0 closed, 3 open
    local c, p = chest[d], Pose(d)
    if not c then G.Open(d, "air"); c = chest[d]; if not c then return 0 end c.t = nil; c.wait = 6 + random() * 12 end
    if not c.t then
        c.wait = c.wait - dt
        if c.wait > 0 or not G.Open(d) then return 0 end
    end
    c.t = c.t + dt
    local t = c.t
    if t > 0.15 and t < 0.75 and c.air < t * 14 then c.air = c.air + 1; G.Bubble(p.x + random(-5, 5), p.y - 14, 0, -18 - random() * 16) end
    if t > 0.45 and not c.given then
        c.given = true
        local db = ns.db
        ns.Saw("chest")
        if c.kind == "pearl" then
            db.pearls = db.pearls + 1
            for _ = 1, 5 do Part(p.x + random(-5, 5), p.y - 16, 0, -10 - random() * 6, 1, { 1, 0.94, 0.98 }, false) end
            ns.Say(L("Der lå en perle i kisten.", "There was a pearl in the chest."))
            ns.Fire("sound", "pearl"); ns.Fire("stats")
        elseif c.kind == "rare" then
            db.compass = true
            ns.GiveDecor("kompas")
            for _ = 1, 24 do Part(p.x + random(-9, 9), p.y - 16, (random() - 0.5) * 34, -12 - random() * 26, 1.8, { 0.5, 0.95, 0.85 }, false) end
            ns.Say(L("Et meget sjældent fund: Tidevandskompasset! Det ligger på lageret i butikken.", "A very rare find: the Tidal Compass! It is in storage in the shop."))
            ns.Fire("sound", "rare"); ns.Fire("decor")
        end
    end
    if t > 1.35 then c.t, c.given = nil, nil; return 0 end
    local lift = t < 0.42 and t / 0.42 or t < 0.98 and 1 or max(0, 1 - (t - 0.98) / 0.34)
    return floor(lift * 3 + 0.4)
end

---------------------------------------------------------------- things buried in the sand
-- Three a day in each aquarium: dig, or let a fish on the bottom find them. The shells are a collection of their own.
-- key, how common, name
G.SHELLS = {
    { "hjerte", 14, "Hjertemusling", "Cockle" }, { "blaa", 14, "Blåmusling", "Blue mussel" }, { "kam", 12, "Kammusling", "Scallop" },
    { "taarn", 10, "Tårnsnegl", "Tower shell" }, { "oesters", 8, "Østersskal", "Oyster shell" }, { "dollar", 4, "Sanddollar", "Sand dollar" },
    { "konk", 2.5, "Konkylie", "Conch" }, { "nautil", 1.5, "Nautil", "Nautilus" },
}
G.SHELL_PEARLS = 100
L("Hjertemusling", "Cockle"); L("Blåmusling", "Blue mussel"); L("Kammusling", "Scallop"); L("Tårnsnegl", "Tower shell")
L("Østersskal", "Oyster shell"); L("Sanddollar", "Sand dollar"); L("Konkylie", "Conch"); L("Nautil", "Nautilus")
local shellBy, shellSum = {}, 0
for _, s in ipairs(G.SHELLS) do shellBy[s[1]], shellSum = s, shellSum + s[2] end
local function AnyShell()
    local r = random() * shellSum
    for _, s in ipairs(G.SHELLS) do r = r - s[2]; if r <= 0 then return s[1] end end
    return G.SHELLS[1][1]
end
function G.ShellCount()
    local n, has = 0, ns.db.shells or {}
    for _, s in ipairs(G.SHELLS) do if has[s[1]] then n = n + 1 end end
    return n
end
local function Collect(key)
    local db, s = ns.db, shellBy[key]
    db.shells = db.shells or {}
    local new = not db.shells[key]
    db.shells[key] = (db.shells[key] or 0) + 1
    db.food = min(ns.MAX_FOOD, db.food + 3)
    if not new then ns.Say(L("Du fandt en skal: %s. +3 foder.", "You found a shell: %s. +3 food."):format(L(s[3], s[4]))); return end
    local n = G.ShellCount()
    ns.Say(L("Ny skal til samlingen: %s. %d af %d. +3 foder.", "New shell for the collection: %s. %d of %d. +3 food."):format(L(s[3], s[4]), n, #G.SHELLS))
    if n == #G.SHELLS and not db.shellPrize then
        db.shellPrize = true
        db.pearls = db.pearls + G.SHELL_PEARLS
        ns.Gain(50)
        ns.Say(L("Alle skaller er fundet! +%d perler.", "You have found every shell! +%d pearls."):format(G.SHELL_PEARLS))
        ns.Fire("sound", "level")
    end
    ns.Fire("page")
end
local findTex = {}
local function Finds()
    if not Mine() or not tank then return nil end
    local f = tank.finds
    if not f or f.day ~= Today() then
        f = { day = Today() }
        local view = kit.view()
        for i = 1, 3 do
            f[i] = { x = floor(view.x + view.w * (0.14 + 0.28 * (i - 1) + random() * 0.16)), deep = random(5, 8), k = i == 2 and "perle" or "skal", s = i ~= 2 and AnyShell() or nil }
        end
        tank.finds = f
    end
    for i = 1, 3 do if f[i].k == "skal" and not shellBy[f[i].s] then f[i].s = AnyShell() end end
    return f
end
local function Deep(f) return base[f.x] + min(f.deep, max(2, floor(LOW - 2 - base[f.x]))) end -- never below what can be dug
local function Bare(f) return not f.got and height[f.x] and height[f.x] >= Deep(f) - 1 end
function G.FindAt(x, y) -- an uncovered find under the pointer
    for _, f in ipairs(Finds() or {}) do
        if Bare(f) and abs(f.x - x) < 8 and abs(Deep(f) - y) < 9 then return f end
    end
end
function G.ShellName(key) local s = shellBy[key]; return s and L(s[3], s[4]) end
function G.Take(x, y)
    for _, f in ipairs(Finds() or {}) do
        local fy = Deep(f)
        if Bare(f) and abs(f.x - x) < 8 and abs(fy - y) < 9 then
            f.got = true
            local db = ns.db
            if f.k == "perle" then
                db.pearls = db.pearls + 1
                ns.Say(L("Du fandt en perle i sandet.", "You found a pearl in the sand."))
            else
                Collect(f.s)
            end
            ns.Did("dig", 1)
            for _ = 1, 6 do Part(f.x, fy, (random() - 0.5) * 26, -12 - random() * 12, 0.9, { 1, 0.94, 0.86 }) end
            ns.Fire("sound", "pearl"); ns.Fire("stats")
            ns.Saw("find")
            return true
        end
    end
    return false
end
local function DrawFinds()
    local list = Finds()
    for i = 1, 3 do
        local f, t = list and list[i], findTex[i]
        local on = f and Bare(f)
        if on then
            if not t then t = ns.Art(S.water, "perle", "BACKGROUND", 3); findTex[i] = t end
            ns.SetArt(t, f.s and "skal_" .. f.s or f.k)
            kit.Fit(t)
            Put(t, f.x - floor(t.w / 2), Deep(f) - t.h + 2)
            if random() < 0.12 then Part(f.x + random(-2, 2), Deep(f) - 4, 0, 0, 0.7, { 1, 0.95, 0.8 }, false) end
        elseif f and not f.got and random() < 0.008 then -- still buried: now and then a bubble tells where
            G.Bubble(f.x + random(-2, 2), G.Floor(f.x) - 1, 0, -14)
        end
        if t then t:SetShown(on or false) end
    end
end
-- A fish that digs: sand to both sides, and sometimes something turns up
function G.Forage(x, deep)
    x = At(x)
    for i = -3, 3 do Push(x + i, x + i + (i < 0 and -9 or 9), deep * (1 - abs(i) * 0.2)) end
    Stir()
    for _, f in ipairs(Finds() or {}) do if not f.got and not Bare(f) and abs(f.x - x) < 13 then for i = -2, 2 do G.Push(f.x + i, f.x + i + (i < 0 and -8 or 8), 0.8) end end end
end

---------------------------------------------------------------- places the fish use
-- The lowest of a few places: fish on the bottom follow a channel that somebody dug
function G.Channel(x, reach)
    local best, at = nil, x
    for i = -4, 4 do
        local c = Clamp(x + i * reach / 4 + random(-4, 4), 16, 304)
        local v = Shift(c) - abs(i) * 0.4 + random()
        if Shift(c) > 1 and (not best or v > best) then best, at = v, c end
    end
    return at, best ~= nil
end
function G.Shelter(from) -- behind a bank of sand, if one is high enough
    local best, at = -7, nil
    for x = 20, 300, 5 do local s = Shift(x); if s < best then best, at = s, x end end
    if at then return Clamp(at + (from < at and 16 or -16), 16, 304), G.Floor(at) - 2 end
end
-- Four sweeps, back and forth, make a shallow nest
local ARCS = { { -13, 1, -9, -1, -4, -3, 1, -3, 6, -3, 11, -1 }, { 13, 1, 9, 3, 5, 4, 1, 5, -5, 4, -10, 3 }, { -8, 1, -5, 0, 0, -1, 4, -1, 7, 0 }, { 7, 2, 4, 3, 0, 2, -4, 2, -7, 1 } }
local nestAt = 15
function G.NestPlan(x)
    if clock < nestAt then return nil end
    x = floor(Clamp(x, 34, 286))
    for _, d in ipairs(tank.decor) do if abs(Pose(d).x - x) < 26 then return nil end end
    nestAt = clock + 48 + random() * 60
    local plan = { x = x }
    for i, arc in ipairs(ARCS) do
        for j = 1, #arc, 2 do plan[#plan + 1] = { x = x + arc[j], y = arc[j + 1] + 7, dir = i % 2 == 1 and 1 or -1, new = j == 1 } end
    end
    return plan
end
function G.NestReady() return clock >= nestAt end
function G.Sweep(from, to)
    local a, b = G.Floor(from.x), G.Floor(to.x)
    G.Trace(from.x, a + from.y, to.x, b + to.y, 0.77, "nest")
    G.Push(from.x, to.x + to.dir * 9, 0.55)
    if random() < 0.6 then G.Plume(to.x, b + to.y, 4, 0.85, to.dir) end
end

---------------------------------------------------------------- every frame
function G.Layout() -- after a new aquarium, water, size or background
    local now = ns.Tank(ns.View())
    if now ~= tank or now.theme ~= theme then
        if tank and base[0] then Save() end
        tank, theme = now, now.theme
        Load()
        heading, fieldDirty = ANGLES[tank.flow or 1] or 0, true
        ClearMarks()
        awake, moving = false, false
        for _, d in ipairs(tank.decor) do pose[d] = nil end
    end
    dirty = true
end
function G.Redraw() -- a new size, or the picture was moved: everything is put again
    for _, pool in ipairs({ dug, fill, rim }) do for _, t in pairs(pool) do t.k = nil end end
    dirty = true
end
function G.Active() return awake, moving end
local slow, step, last = 0, 0, nil
function G.Update(dt, mouse, press)
    if not tank then return end
    clock = clock + dt
    step, slow, driftAt = step + dt, slow + dt, driftAt + dt
    if step >= 0.05 then
        step = 0
        if awake then Settle() end
        if dirty then Draw() end
    end
    if moving then Move(dt) end
    local goal = ANGLES[tank.flow or 1] or 0
    if heading ~= goal then
        heading = heading + (goal - heading) * min(1, dt * 3)
        if abs(goal - heading) < 0.5 then heading = goal end
        if step == 0 or heading == goal then BuildField() end
    end
    if driftAt > 0.28 then driftAt = 0; Drift() end
    if slow > 0.2 then
        slow = 0
        if rooting and GetServerTime() >= rooting then G.Decor() end
        UpdateMarks()
        DrawFinds()
        if fieldDirty then BuildField() end
        local x, y = Source()
        if x and random() < 0.5 then
            local a = ANGLES[tank.flow or 1] * pi / 180
            local far = random() * 120
            local px, py = x + cos(a) * far, y + sin(a) * far
            local u, v = G.Current(px, py)
            if py < G.Floor(px) - 6 and py > kit.view().y + 10 then Part(px, py, u * 1.4, v * 1.4, 0.9, { 0.7, 0.86, 0.8 }, nil, nil, 0.4) end
        end
    end
    -- the pointer leaves a light track in the sand
    if mouse and mouse.idle == 0 then
        if last and not press and not S.edit then
            G.Trace(last.x, last.y, mouse.x, mouse.y, 0.5, "mouse")
            if abs(last.x - mouse.x) > 5 and mouse.y > G.Floor(mouse.x) + 2 then G.Plume(mouse.x, mouse.y, 3, 0.7, mouse.x > last.x and 1 or -1) end
        end
        last = last or {}
        last.x, last.y = mouse.x, mouse.y
    elseif not mouse then last = nil end
end
function G.Sleep() if tank and base[0] then for _, d in ipairs(tank.decor) do local p = pose[d]; if p and p.awake and not p.held and not Floats(d) then p.a = G.Stand(d) == "r" and 0 or p.a; p.y = Rest(d, p.x) + p.sink; Sleep(d, p) end end Save() end end
