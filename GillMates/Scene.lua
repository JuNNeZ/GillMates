-- The living aquarium: water, light, plants, fish, food, pearls, algae and the helpers.
-- The world is 320 x 180 fish pixels. A small aquarium shows the lower middle of it, so nothing moves when it grows.
local _, ns = ...
local L, Clamp = ns.L, ns.Clamp
local floor, sin, abs, max, min, random = math.floor, math.sin, math.abs, math.max, math.min, math.random
local cos, atan2, pi = math.cos, math.atan2, math.pi
local round = ns.Round
local hypot = function(a, b) return (a * a + b * b) ^ 0.5 end

local S = { k = 2, edit = false }
ns.scene = S
local STEP = 1 / 30
local water, view, t0 -- frame, simulation bounds, tank key
local camera, displayScale, wasPhoto
local photoFishDirty, photoDecorDirty
local positioned = setmetatable({}, { __mode = "k" })
local clock, acc, due, dark = 0, 0, 0, 0
local body = {}       -- [u] = where a fish is and what it wants
local shown = {}      -- fish frames in use, same order as list
local list = {}       -- fish in this aquarium
local pools = { fish = {}, decor = {}, shadow = {}, glow = {} }
local lay = {}        -- layers, back to front
local pellets, parts, algae, slices, props, pearls, snails, rays, lamps = {}, {}, {}, {}, {}, {}, {}, {}, {}
local mouse = nil
local sel, hoverFish

---------------------------------------------------------------- helpers
local function Put(t, x, y)
    if t.sceneX == nil then positioned[t] = true end
    t.sceneX, t.sceneY = x, y
    x, y = round(x - camera.x) * S.k, -round(y - camera.y) * S.k
    if t.putX == x and t.putY == y then return end -- still on the same pixel
    t.putX, t.putY = x, y
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", water, "TOPLEFT", x, y)
end
local function Calm() return ns.db.opts.calm end
local function PhotoOptions() return ns.window and ns.window.photoOptions end
local function PhotoPaused()
    local options = PhotoOptions()
    return options and options.freeze
end
local function ShowParticle(bubble)
    local options = PhotoOptions()
    if not options then return true end
    if bubble then return options.bubbles ~= false end
    return options.particles ~= false
end
local function Fit(t, w, h) t:SetSize((w or t.w) * S.k, (h or t.h) * S.k) end

local function Layer(level)
    local f = CreateFrame("Frame", nil, water)
    f:SetAllPoints(water)
    f:SetFrameLevel(water:GetFrameLevel() + level)
    return f
end

local function Take(pool, make)
    pool.n = (pool.n or 0) + 1
    if not pool[pool.n] then pool[pool.n] = make() end
    return pool[pool.n]
end
local function Rest(pool)
    for i = (pool.n or 0) + 1, #pool do pool[i]:Hide() end
end

---------------------------------------------------------------- sparks and bubbles
local BUBBLE = { "b1", "b2", "b2", "b3" }
local quietParticle = 0
local function Part(x, y, vx, vy, life, c, bubble, art, opacity)
    if PhotoPaused() or not ShowParticle(bubble) then return end
    if Calm() then
        quietParticle = (quietParticle + 1) % 3
        if quietParticle ~= 0 then return end
        opacity = (opacity or 1) * 0.72
    end
    for _, p in ipairs(parts) do
        if p.life <= 0 then
            p.x, p.y, p.vx, p.vy, p.life, p.full, p.bubble, p.t = x, y, vx, vy, life, life, bubble, random() * 6
            ns.SetArt(p, art or (bubble == "z" and "z" or bubble and BUBBLE[random(4)] or bubble == false and "blink" or "prik"))
            p.opacity = opacity or 1
            Fit(p)
            if c then p:SetVertexColor(c[1], c[2], c[3]) else p:SetVertexColor(1, 1, 1) end
            p:SetAlpha(p.opacity)
            Put(p, x, y)
            p:Show()
            return
        end
    end
end
S.Part = Part

local function Burst(x, y, n, c, speed)
    for _ = 1, n do Part(x, y, (random() - 0.5) * speed, (random() - 0.6) * speed, 0.6 + random() * 0.8, c) end
end

local function UpdateParts(dt)
    for _, p in ipairs(parts) do
        if p.life > 0 then
            p.life = p.life - dt
            p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
            if p.bubble == true then -- air drifts with the water, and bursts at the surface
                local u, v = ns.sand.Current(p.x, p.y)
                p.x, p.y = p.x + u * dt * 0.63, p.y + min(v * 0.3, -p.vy * 0.7) * dt -- never pushed down
                if p.vy < -5 and p.full > 1 then p.life = max(p.life, 0.05) end -- all the way up
                if p.y < view.y + 5 and p.life > 0 and random() < 0.5 then for i = -1, 1, 2 do Part(p.x, view.y + 6, i * 9, -4, 0.3) end end
            end
            if p.life <= 0 or p.y < view.y + 4 then p.life = 0; p:Hide()
            else
                Put(p, p.x + (p.bubble and sin(clock * 3 + p.t) * 1.6 or 0), p.y)
                if not p.bubble then p:SetAlpha(p.opacity * min(1, p.life / p.full * 1.6)) end
                p:SetShown(ShowParticle(p.bubble))
            end
        end
    end
end

---------------------------------------------------------------- where a fish can be
local dims = setmetatable({}, { __mode = "k" }) -- asked for a few hundred times per picture, changes a few times a day
local function Dim(f)
    local d = dims[f]
    if not d then d = ns.Shape(ns.FormOf(f), ns.Stage(f)); dims[f] = d end
    return d
end
local function Top(f) return view.y + max(14, Dim(f).up + 6) end
local function Side(f)
    local h = Dim(f).half
    return ns.Way(f) == "hule" and Clamp(h * 0.6, 8, 22) or min(h, view.w * 0.3)
end
local function InX(x, m) return Clamp(x, view.x + m, view.r - m) end
local function AnyX(a) return view.x + a + random() * (view.w - a * 2) end
local function MapY(y) return y >= 140 and y or view.y + y * (140 - view.y) / 140 end

local function Body(f)
    local q = body[f.u]
    if not q then
        q = { x = AnyX(20), y = MapY(30 + random() * 90), vx = 0, vy = 0, dir = random() < 0.5 and -1 or 1, tx = 160, ty = 90, wait = 0, beat = random() * 8 }
        q.turn = q.dir
        body[f.u] = q
    end
    return q
end
function ns.Where(f)
    local q = body[f.u]
    if q and f.tank == t0 and water and water:IsVisible() then return q.x, q.y end
end

---------------------------------------------------------------- what each species does
local function Wander(f, q, awake, a, z, t)
    if not awake then return end
    q.wait = (t or 4) + random() * 4
    local best = -1
    for _ = 1, 5 do -- of five random places, take the one with most room
        local x, y, room = AnyX(16), MapY(a + random() * (z - a)), 1e9
        for _, g in ipairs(list) do
            if g ~= f then local o = Body(g); room = min(room, abs(o.tx - x) + abs(o.ty - y) * 2) end
        end
        if room > best then best, q.tx, q.ty = room, x, y end
    end
end

local function Asleep(f)
    local s, way, night = ns.species[f.id], ns.Way(f), dark > 0.5
    return (way == "nat" or way == "hule" or s.time == "N") and not night or s.time == "D" and night
end

-- A nest: four sweeps of the belly, one place at a time
local function Nest(q, dt)
    local plan = q.nest
    local step = plan[plan.i or 1]
    plan.t = (plan.t or 0) + dt
    q.tx, q.ty = step.x, 158
    if plan.t > 0.22 and abs(q.x - step.x) < 7 and q.y > 138 or plan.t > 6 then
        if not step.new then ns.sand.Sweep(plan[plan.i - 1], step) end
        plan.i, plan.t = (plan.i or 1) + 1, 0
        q.face = step.dir
        if not plan[plan.i] then q.nest, q.wait = nil, 1; ns.Saw("nest") end
    end
    return 0.8
end

local NEEDS = { hule = true, sten = true, plante = true, revir = true }
-- Chooses a goal and returns the speed compared with normal
local function Steer(f, q, dt)
    local way, go = ns.Way(f), q.wait < 0
    local spots = NEEDS[way] and S.spots[way]
    local home = spots and #spots > 0 and spots[f.u % #spots + 1]
    local d = home and ns.decorBy[home.k]
    local hw, hh = d and d.w / 2 or 0, d and d.h or 0
    home = home and ns.sand.Pose(home)
    local sleep = Asleep(f)
    if way == "hule" then
        if sleep and home then
            local side = f.u % 2 == 1 and 1 or -1
            q.tx, q.ty = home.x + side * max(6, hw - 6), home.y - 7
            q.hid = abs(q.x - q.tx) < 9 and abs(q.y - q.ty) < 9
            if q.hid then q.face = side; ns.Saw("cave") end
            return q.hid and 0.5 or 1.2
        end
        if sleep then Wander(f, q, go, 152, 158, 8); return 0.35 end
        Wander(f, q, go, 100, 154)
        return 1.3
    elseif way == "bund" then
        if q.nest and not sleep then return Nest(q, dt) end
        if go then
            q.nest = not sleep and not S.edit and ns.sand.NestPlan(q.x) or nil
            q.wait, q.tx, q.ty = 4 + random() * 5, InX(ns.sand.Channel(q.x + (random() - 0.5) * 60, 130), 16), 148 + random() * 9
        end
        if q.y > 140 and random() < dt * 2 then
            Part(q.x + q.dir * 12, q.y + 6, (random() - 0.5) * 12, -5 - random() * 6, 0.7, { 0.91, 0.85, 0.66 })
            if not S.edit and random() < 0.12 then ns.sand.Forage(q.x + q.dir * 12, 0.45) end
            ns.Saw("dig")
        end
        return 0.7
    elseif way == "stime" then
        local lead, n = nil, 0
        for _, g in ipairs(list) do
            if ns.Way(g) == "stime" then
                if g == f then break end
                lead, n = lead or g, n + 1
            end
        end
        if not lead then Wander(f, q, go, 30, 125, 3); return 1.15 end
        local l, row, m = Body(lead), floor((n + 1) / 2), Dim(lead)
        q.tx = InX(l.x - l.dir * row * max(17, m.half * 1.2), Side(f))
        q.ty = Clamp(l.y + (n % 2 == 0 and -1 or 1) * row * max(8, (m.up + m.down) * 0.55), Top(f), 150)
        for _, tall in ipairs(S.tall) do -- the school parts around something large: some over, some through or past
            local p, spec = ns.sand.Pose(tall), ns.decorBy[tall.k]
            if abs(q.x - p.x) < spec.w / 2 + 16 and q.ty > p.y - spec.h - 10 then
                if n % 2 == 0 then q.ty = max(Top(f), p.y - spec.h - 10 - row * 2)
                elseif ns.sand.Arch(tall) then q.ty = p.y - 9 end
            end
        end
        local far = hypot(q.tx - q.x, q.ty - q.y)
        if far < 7 then q.face = l.dir; if n > 1 then ns.Saw("school") end end
        return Clamp(far / 14, 0.5, 2.4)
    elseif way == "lur" then
        if go then
            q.dash = not q.dash
            if q.dash then
                q.wait = 1.3 + random() * 0.6
                q.tx = q.x > 160 and view.x + 24 + random() * view.w * 0.28 or view.r - 24 - random() * view.w * 0.28
                q.ty = MapY(30 + random() * 100)
            else q.wait, q.tx, q.ty = 4 + random() * 5, q.x, q.y end
        end
        return q.dash and 3 or 0.6
    elseif way == "jag" then
        if go or abs(q.x - q.tx) < 14 then q.wait, q.tx, q.ty = 20, q.x > 160 and view.x + 20 or view.r - 20, MapY(26 + random() * 60) end
        return 1.6
    elseif way == "revir" and home then
        if go then q.wait, q.tx, q.ty = 2 + random() * 3, InX(home.x + (random() - 0.5) * (hw * 2 + 50), 16), Clamp(home.y - hh * (0.5 + random() * 0.9), view.y + 24, 146) end
        return 0.8
    elseif way == "sten" and home then
        if go then
            local p = random(3) - 2
            q.wait, q.tx, q.ty = 5 + random() * 7, InX(home.x + p * (hw + 9), 16), p == 0 and home.y - hh - 5 or home.y - 10 - random() * 8
        end
        return 0.7
    elseif way == "sten" then Wander(f, q, go, 110, 150, 6); return 0.5
    elseif way == "top" then
        if go then
            q.wait, q.gulp, q.tx = 3 + random() * 3, random() < 0.35, AnyX(16)
            q.ty = q.gulp and Top(f) or max(Top(f), view.y + 22 + random() * 26)
        end
        if q.gulp and q.y < Top(f) + 4 then
            q.gulp, q.ty = false, Top(f) + 16
            ns.Saw("gulp")
            for _ = 1, 4 do Part(q.x + q.dir * 10, view.y + 8, (random() - 0.5) * 22, -random() * 5, 0.6) end
        end
        return 1
    elseif way == "nys" and mouse and mouse.idle < 4 then
        q.tx, q.ty = InX(mouse.x - (mouse.x > q.x and 16 or -16), 12), Clamp(mouse.y + (f.u % 3 - 1) * 10, view.y + 18, 150)
        return 1.5
    elseif way == "plante" and home then
        if go then q.wait, q.tx, q.ty = 3 + random() * 4, InX(home.x + (random() - 0.5) * 44, 16), home.y - 14 - random() * 26 end
        return 0.6
    elseif way == "puls" then Wander(f, q, go, 30, 130); if abs(q.vx) > 14 then ns.Saw("jet") end; return 0.25 + 3.2 * max(0, sin(clock * 2.2 + f.u)) ^ 4
    elseif way == "ro" then Wander(f, q, go, 40, 110, 7); return 0.5
    elseif way == "nat" then
        if sleep then Wander(f, q, go, 128, 148, 9); return 0.3 end
        Wander(f, q, go, 22, 140)
        return 1.3
    end
    Wander(f, q, go, 22, 140)
    return (way == "revir" or way == "plante") and 0.8 or sleep and 0.4 or 1
end

---------------------------------------------------------------- personality: small acts on top of what the species does
-- Breathing, as the real relatives do it. Most fish pump: a small opening of the mouth, then the gill covers. The mouth barely moves.
-- Above a certain speed the pump stops, and the water runs in by itself through a mouth held ajar.
local KIND = setmetatable({}, { __index = function(t, look) local k = look:match("^%d+") or look; t[look] = k; return k end }) -- bloated fish and trophies are the same animal
local function Kind(f) local s = ns.species[f.id]; return s.trophy and s.kin and tostring(s.kin) or KIND[ns.LookOf(f)] end
local RAM = { ["6361"] = true, ["16967"] = true, ["16969"] = true } -- tuna and sailfish always breathe that way, and can never lie still
local EARLY = { ["6303"] = true, ["16970"] = true, ["19803"] = true, ["4603"] = true } -- mackerel and other fast swimmers change over early
local GAPE = { ["13422"] = true, ["13757"] = true } -- morays have no gill covers and must open and close the mouth, slowly, all the time
local PADDLE = { ro = true, sten = true } -- these swim with the side fins more than with the tail
local STARE = { ["6308"] = true, ["8365"] = true, ["13760"] = true, ["13889"] = true, ["13422"] = true, ["13757"] = true } -- salmon, catfish and eels do not follow things with their eyes
local PACE = { doven = 0.7, legesyg = 1.15, sky = 0.9 }
local EAT = { graadig = 3.4, doven = 2.1 }
local GRAB = { graadig = -60, sky = 25, doven = 15 } -- who gets the next pellet: the lowest goes first

local function Flee(f, q, x, y, t) -- away from a point, the shy ones behind something if there is anything
    local spots = S.spots.hule and #S.spots.hule > 0 and S.spots.hule or S.spots.plante
    local spot = ns.Trait(f) == "sky" and spots and spots[f.u % max(1, #spots) + 1]
    if spot then spot = ns.sand.Pose(spot)
    elseif ns.Trait(f) == "sky" then -- a bank of sand will do
        local bx, by = ns.sand.Shelter(q.x)
        if bx then spot = { x = bx, y = by + 12 } end
    end
    q.act = { k = "flee", t = t or 1.6, x = spot and spot.x or q.x + (q.x >= x and 1 or -1) * view.w * 0.4, y = spot and spot.y - 12 or q.y + (q.y >= y and 24 or -24) }
    if spot then q.act.t, q.act.hide = 4 + random() * 3, true end
    if not spot and (q.act.x < view.x or q.act.x > view.r) then q.act.x = q.x - (q.x >= x and 1 or -1) * view.w * 0.3 end
end

local function Other(f, best) -- another fish: any, or the one that scores highest
    local out, top
    for _, g in ipairs(list) do
        if g ~= f and not Body(g).hid and ns.Way(g) ~= "klo" then
            local v = best and best(g) or random()
            if not top or v > top then out, top = g, v end
        end
    end
    return out
end

local function Begin(f, q)
    local trait, pal = ns.Trait(f), ns.Pal(f)
    if pal and pal.tank == f.tank and not Asleep(pal) and random() < (trait == "selskabelig" and 0.7 or 0.4) then return { k = "pal", t = 7 + random() * 5, o = pal } end
    if trait == "nysgerrig" then
        local tank = ns.Tank(t0)
        if S.hose and random() < 0.5 then
            local p = ns.sand.Pose(S.hose)
            return { k = "see", t = 5 + random() * 4, x = InX(p.x + (q.x < p.x and -1 or 1) * (34 + random() * 8), 20), y = p.y - 26 - random() * 24 }
        end
        local n = #tank.snails > 0 and tank.snails[random(#tank.snails)] or #tank.pearls > 0 and tank.pearls[random(#tank.pearls)]
        if mouse and mouse.idle < 6 then n = mouse end
        if n then return { k = "see", t = 5 + random() * 3, o = n } end
    elseif trait == "sky" then -- slips quietly out of sight, or keeps to the edge
        Flee(f, q, view.x + view.w / 2, q.y)
        q.act.slow, q.act.t = 1.1, 6 + random() * 5
        return q.act
    elseif trait == "graadig" then return f.fd < 90 and { k = "beg", t = 5 + random() * 3, x = S.fedAt or AnyX(40) }
    elseif trait == "doven" then return not RAM[Kind(f)] and { k = "rest", t = 9 + random() * 8, x = q.x }
    elseif trait == "legesyg" then return { k = "loop", t = 4 + random() * 2, x = InX(q.x, 40), y = Clamp(q.y, view.y + 40, 130), a = 0, d = random() < 0.5 and 1 or -1 }
    elseif trait == "modig" then
        local o = Other(f, function(g) return Dim(g).half end)
        return o and { k = "face", t = 6, o = o }
    elseif trait == "selskabelig" then
        local o = Other(f)
        return o and { k = "pal", t = 6 + random() * 3, o = o }
    elseif trait == "drillesyg" then
        local o = Other(f, function(g) return random() + (Dim(g).half > Dim(f).half and 0.4 or 0) end)
        return o and { k = "nip", t = 7, o = o }
    end
end

-- Returns the speed while an act is on, or nil when the fish just does what its kind does
local function Act(f, q, m, dt)
    if ns.Way(f) == "klo" then return nil end
    local a, trait = q.act, ns.Trait(f)
    if not ns.window.immersive and trait == "sky" and mouse and mouse.idle < 0.1 and (mouse.speed or 0) > 90 and not (a and a.k == "flee") and not Asleep(f) and hypot(mouse.x - q.x, mouse.y - q.y) < m.half + 30 then
        Flee(f, q, mouse.x, mouse.y)
        a = q.act
    end
    if not a and trait == "sky" and S.hose and not Asleep(f) then -- bubbles are too much for the shy
        local p = ns.sand.Pose(S.hose)
        local at = p.x + ns.sand.Current(p.x, q.y) * (p.y - q.y) / 25 * 0.6 -- where the bubbles are at this height
        if abs(q.x - at) < 42 then
            q.act = { k = "flee", slow = 1.2, t = 4, x = InX(at + (q.x >= at and 80 or -80), 16), y = q.y }
            a = q.act
        end
    end
    if not a then
        q.mind = (q.mind or 3 + random() * 14) - dt
        if q.mind > 0 or Asleep(f) then return nil end
        q.mind = 12 + random() * 20
        a = Begin(f, q) or nil
        q.act = a
        if not a then return nil end
    end
    a.t = a.t - dt
    local o, b = a.o, nil
    if a.t <= 0 or o and o.id and o.tank ~= f.tank then q.act, q.wait = nil, 0; return nil end
    if o and o.id then b = Body(o) end
    if a.k == "flee" then
        q.tx, q.ty = a.x, a.y
        local there = abs(q.x - InX(a.x, Side(f))) < 9
        if a.hide and there then q.hid = true; ns.Saw("hide"); return 0.5 end
        return a.slow or 3
    elseif a.k == "watch" then -- the rod is out: up to the surface to see what comes
        q.tx, q.ty = a.x, Top(f) + 8 + f.u % 3 * 8
        if abs(q.y - q.ty) < 6 then ns.Saw(a.why or "rod") end
        return 1.3
    elseif a.k == "see" then
        local p = b or o
        local x, y = a.x or p.x, a.y or p.y
        local side = q.x < x and 1 or -1
        q.tx, q.ty = x - side * (m.half + 5), y
        if hypot(q.tx - q.x, q.ty - q.y) < 10 then q.face = side; ns.Saw("curious") end
        return 1.6
    elseif a.k == "beg" then
        q.tx, q.ty = a.x, Top(f)
        if q.y < Top(f) + 5 and random() < dt * 3 then Part(q.x + q.dir * m.mouth, view.y + 7, (random() - 0.5) * 18, -4, 0.5); ns.Saw("beg") end
        return 1.5
    elseif a.k == "rest" then
        q.tx, q.ty = a.x, 175
        a.z = (a.z or 2) - dt
        if a.z < 0 and abs(q.vy) < 1 then a.z = 1.8; ns.Saw("rest"); Part(q.x + q.dir * m.mouth * 0.7, q.y - m.up, q.dir * 2, -7, 2.4, nil, "z") end
        return 0.5
    elseif a.k == "loop" then
        a.a = a.a + dt * 2.7 * a.d
        if abs(a.a) > 6 then ns.Saw("play") end
        q.tx, q.ty = a.x + sin(a.a) * 30, a.y - cos(a.a) * 26
        if random() < dt * 3 then Part(q.x - q.dir * m.half * 0.8, q.y, 0, -14, 3, nil, true) end
        return 2.9
    end
    -- the rest is about another fish
    local n = Dim(o)
    if a.k == "face" then
        q.tx, q.ty = b.x + b.dir * (n.half + m.half + 2), b.y
        if hypot(q.tx - q.x, q.ty - q.y) < 12 then q.face = -b.dir; ns.Saw("brave") end
        return 1.7
    elseif a.k == "pal" then
        local up = f.u < o.u and -1 or 1
        q.tx, q.ty = b.x - b.dir * 5, b.y + up * (m.up + m.down + n.up + n.down) * 0.3
        local far = hypot(q.tx - q.x, q.ty - q.y)
        if far < 16 then
            q.face = b.dir
            if not a.met and ns.Pal(f) == o then a.met, q.heart, b.heart = true, 1.6, 1.6; ns.Saw("friends") end
        end
        return Clamp(far / 12, 0.5, 2.4)
    elseif a.k == "nip" then
        q.tx, q.ty = b.x - b.dir * (n.half + m.half * 0.7), b.y
        if hypot(q.tx - q.x, q.ty - q.y) < 9 then
            for _ = 1, 4 do Part(b.x - b.dir * n.half, b.y, (random() - 0.5) * 26, -8 - random() * 10, 1.6, nil, true) end
            ns.Saw("tease")
            if ns.Trait(o) ~= "modig" then Flee(o, b, q.x, q.y, 1.1) end
            Flee(f, q, b.x, b.y, 1.5)
        end
        return 2.2
    end
end

-- Clicked: every fish answers in its own way
local function Greet(f)
    local q, m = Body(f), Dim(f)
    for i = 1, 3 do Part(q.x + q.dir * m.mouth, q.y - i * 2, q.dir * (4 + i * 3), -10 - i * 4, 2, nil, Asleep(f) and "z" or true) end
    if Asleep(f) or q.food or q.pair or ns.Way(f) == "klo" then return end
    local trait = ns.Trait(f)
    if trait == "sky" then
        q.act = { k = "flee", t = 1.1, slow = 1.7, x = q.x - q.dir * 34, y = q.y + 12 }
    elseif trait == "legesyg" or trait == "selskabelig" then
        q.act = { k = "loop", t = 2.4, x = InX(q.x, 40), y = Clamp(q.y, view.y + 40, 130), a = 0, d = q.dir }
    elseif trait == "graadig" then q.act = { k = "beg", t = 2.5, x = q.x }
    elseif trait == "doven" then q.face = -q.dir; q.dir = -q.dir
    else q.act = { k = "see", t = 2.5, x = mouse and mouse.x or q.x + q.dir * (m.half + 20), y = mouse and mouse.y or q.y } end
end

-- The rod goes in: a few come up to look. A new fish gets visitors, and the shy ones keep away.
local function Free(f) local q = Body(f); return not Asleep(f) and not q.food and not q.pair and ns.Way(f) ~= "klo" and not RAM[Kind(f)] end
ns.On("fishing", function(on)
    if not on or not water or not water:IsVisible() or ns.guest then return end
    local n = 0
    for i = 1, #list do
        local f = list[(i + floor(clock)) % #list + 1]
        if n < 4 and ns.Trait(f) ~= "sky" and Free(f) then
            n = n + 1
            Body(f).act = { k = "watch", t = 4 + random() * 3, x = InX(Body(f).x + (random() - 0.5) * 50, 20) }
        end
    end
end)
-- Rain and snow bring a few up to look. Sand and mist send the shy ones to shelter and the friendly ones together.
function S.WeatherTurn(kind)
    if ns.guest or not water or not water:IsVisible() then return end
    local n = 0
    for _, f in ipairs(list) do
        local q, trait = Body(f), ns.Trait(f)
        if Free(f) and not q.act then
            if kind == "rain" or kind == "snow" then
                if n < 4 and trait ~= "sky" then n = n + 1; q.act = { k = "watch", why = "rain", t = 6 + random() * 4, x = InX(q.x + (random() - 0.5) * 60, 20) } end
            elseif trait == "sky" or kind == "sand" and trait ~= "modig" then
                Flee(f, q, q.x, view.y, 5)
                q.act.slow = 1.3
            elseif kind == "mist" then
                local o = Other(f)
                if o then q.act = { k = "pal", t = 8 + random() * 4, o = o } end
            end
        end
    end
end
-- Lightning: most give a start, the shy ones are gone
function S.Startle()
    if ns.guest or not water or not water:IsVisible() then return end
    for _, f in ipairs(list) do
        local q = Body(f)
        if Free(f) then
            if ns.Trait(f) == "sky" then Flee(f, q, q.x, view.y, 2) elseif ns.Trait(f) ~= "modig" then q.vx, q.vy = q.vx + q.dir * 30, q.vy + 14 end
            ns.Saw("thunder")
        end
    end
end
local function Welcome(new)
    local n, q = 0, Body(new)
    for _, f in ipairs(list) do
        if f ~= new and Free(f) then
            if ns.Trait(f) == "sky" then Flee(f, Body(f), q.x, q.y, 1.6)
            elseif n < 3 then n = n + 1; Body(f).act = { k = "see", t = 4 + random() * 2, o = new } end
        end
    end
end
-- A catch that does not stay still makes a splash
function S.Splash()
    if not water or not water:IsVisible() then return end
    local x = AnyX(40)
    for _ = 1, 9 do Part(x, view.y + 8, (random() - 0.5) * 44, -random() * 10, 0.7) end
    for _ = 1, 3 do Part(x + random(-6, 6), view.y + 20, 0, -12, 2, nil, true) end
end

-- A right-click taps the glass. Everyone answers in their own way; too much of it scares them all.
local ANSWER = { nysgerrig = "see", modig = "see", graadig = "beg", legesyg = "loop", sky = "flee", selskabelig = "flee", drillesyg = "see" }
function S.Tap(x, y)
    if clock < (S.tapNext or 0) then return end
    S.tapNext = clock + 0.35
    S.taps = clock - (S.tapAt or -99) > 8 and 1 or (S.taps or 0) + 1
    if S.taps == 1 then S.tapAt = clock end
    local wild = S.taps > 5
    for i = 1, 10 do local v = i * 0.628; Part(x, y, cos(v) * 26, sin(v) * 26, 0.45, { 0.9, 1, 1 }) end
    ns.Fire("sound", "tap")
    if not ns.guest then ns.Did("tap", 1) end
    if S.taps == 6 then ns.Say(L("Rolig nu, du gør fiskene bange.", "Easy now, you are scaring the fish.")) end
    for _, f in ipairs(list) do
        local q, a = Body(f), ANSWER[ns.Trait(f)]
        if ns.Way(f) ~= "klo" and (wild or a and not Asleep(f)) then
            if wild or a == "flee" then Flee(f, q, x, y, 2)
            elseif a == "see" then q.act = { k = "see", t = 3.5 + random(), x = x, y = y }
            elseif a == "beg" then q.act = { k = "beg", t = 4, x = x }
            else q.act = { k = "loop", t = 2.4, x = InX(q.x, 40), y = Clamp(q.y, view.y + 40, 130), a = 0, d = q.dir } end
        end
    end
end

---------------------------------------------------------------- food
-- Each pellet belongs to one fish, the nearest and hungriest, so they do not all chase the same one.
local function Share()
    for _, f in ipairs(list) do Body(f).food = nil end
    for _, p in ipairs(pellets) do
        if p.live then
            local q = p.to and body[p.to]
            if q and p.owner and p.owner.tank == t0 and p.owner.fd < 96 and not q.food then q.food = p else p.to = nil end
        end
    end
    for _, p in ipairs(pellets) do
        if p.live and not p.to then
            local best, bd
            for _, f in ipairs(list) do
                local q = Body(f)
                if not q.food and f.fd < 96 and not (ns.Way(f) == "klo" and p.y <= 135) then
                    local d = hypot(p.x - q.x, p.y - q.y) + f.fd * 0.5 + (GRAB[ns.Trait(f)] or 0)
                    if not bd or d < bd then best, bd = f, d end
                end
            end
            if best then p.to, p.owner, Body(best).food = best.u, best, p end
        end
    end
end

-- A click in the water always answers, also when no food goes in
local function Ripple(x, y)
    for i = 1, 8 do local v = i * 0.785; Part(x, y, cos(v) * 16, sin(v) * 16, 0.4, { 0.9, 1, 1 }) end
end
local function Look(x, y) -- a few come to see what that was
    local n = 0
    for i = 1, #list do
        local f = list[(i + floor(clock)) % #list + 1]
        local a = Body(f).act
        if n < 3 and ns.Trait(f) ~= "sky" and Free(f) and not (a and a.k == "flee") then
            n = n + 1
            Body(f).act = { k = "see", t = 2.5 + random(), x = x, y = y }
        end
    end
end

function S.Feed(x, y)
    local db = ns.db
    local rx, ry = x or AnyX(40), y or view.y + 14
    if #list == 0 then
        Ripple(rx, ry)
        ns.Say(L("Her bor ingen fisk endnu.", "No fish live here yet."))
        return false
    elseif ns.guest then -- a treat for a friend's fish costs nothing and gives nothing
    elseif db.food < 1 then
        Ripple(rx, ry)
        ns.Say(L("Foderet er sluppet op. Du får mere, hver gang du fanger en fisk.", "You are out of food. Every fish you catch gives more."))
        return false
    end
    local hungry, room = false, false
    for _, f in ipairs(list) do if f.fd < 96 then hungry = true; break end end
    for _, p in ipairs(pellets) do if not p.live then room = true; break end end
    if not hungry then
        for _, f in ipairs(list) do local q, m = Body(f), Dim(f); Part(q.x + q.dir * m.mouth, q.y, q.dir * 3, -14, 2, nil, true) end
        Ripple(rx, ry)
        Look(rx, ry)
        if clock >= (S.fullAt or 0) then -- said once in a while, not on every click
            S.fullAt = clock + 45
            ns.Say(L("Alle er mætte. Foderet er gemt til senere.", "Everyone is full. The food is saved for later."))
        end
        return false
    elseif not room then Ripple(rx, ry); return false end -- there is plenty in the water already
    if not ns.guest then db.food = db.food - 1 end
    S.fedAt = x or S.fedAt
    local n = 0
    for _, p in ipairs(pellets) do
        if not p.live and n < 5 then
            n = n + 1
            p.live, p.to, p.x, p.y, p.age = true, nil, InX((x or AnyX(40)) + (random() - 0.5) * 26, 14), view.y + 7 + random() * 4, 0
            p:Show()
        end
    end
    for _ = 1, 4 do Part(InX(x or 160, 8) + random(-10, 10), view.y + 7, (random() - 0.5) * 16, 4, 0.5) end
    ns.Fire("sound", "feed")
    ns.Fire("stats")
    return true
end

local function UpdateFood(dt)
    for _, p in ipairs(pellets) do
        if p.live then
            local u, v = ns.sand.Current(p.x, p.y)
            if S.hose and abs(p.x - ns.sand.Pose(S.hose).x) < 38 then v = v - 14 end -- held up by the bubbles
            local ground = 168 + Clamp(ns.sand.Shift(p.x), -30, 8)
            if p.y < ground - 1 then p.x = InX(p.x + u * dt * 0.8, 14) end
            p.age, p.y = p.age + dt, Clamp(p.y + dt * (11 + v * 0.4), view.y + 6, ground)
            if p.age > 25 then p.live = false; p:Hide() else Put(p, p.x + sin(p.age * 2), p.y) end
        end
    end
end

---------------------------------------------------------------- swimming
-- Two fish in the same place glide apart, mostly up and down. One that is eating keeps its course.
local bodies, sizes = {}, {}
local function Apart(dt)
    local n = 0
    for i = 1, #list do
        local f = list[i]
        local q = Body(f)
        if not q.hid and ns.Way(f) ~= "klo" then n = n + 1; bodies[n], sizes[n] = q, Dim(f) end
    end
    for i = n + 1, #bodies do bodies[i], sizes[i] = nil, nil end
    for i = 1, n do
        local a, A = bodies[i], sizes[i]
        for j = i + 1, n do
            local b, B = bodies[j], sizes[j]
            local dx = a.x - b.x
            local ox = (A.half + B.half) * 0.9 - abs(dx)
            if ox > 0 then
                local dy = a.y + (A.down - A.up) / 2 - b.y - (B.down - B.up) / 2
                local oy = (A.up + A.down + B.up + B.down) * 0.42 - abs(dy)
                if oy > 0 then
                    local sy, sx = (dy >= 0 and 1 or -1) * min(16, 4 + oy) * dt, (dx >= 0 and 1 or -1) * min(10, 2 + ox * 0.3) * dt
                    local ka, kb = a.food and 0.25 or 1, b.food and 0.25 or 1
                    a.x, a.y, b.x, b.y = a.x + sx * ka, a.y + sy * ka, b.x - sx * kb, b.y - sy * kb
                end
            end
        end
    end
end

-- The face: breathing, looking about, yawning and eating. Returns mouth, eye, eyelid and side fin.
-- A sleeping fish closes its eyes. The JuNNeZ fish also blinks.
local FLAP = { 1, 2, 3, 4, 3, 2 }
local function Express(f, q, m, dt)
    local a, trait, sleep = q.act, ns.Trait(f), Asleep(f)
    local kind = a and a.k
    local look, speed, gape = Kind(f), abs(q.vx), 1
    if RAM[look] or speed > m.len * (EARLY[look] and 0.35 or 0.9) then gape = 2
    else
        local rate = GAPE[look] and 0.45 or 1.3 * Clamp(26 / m.len, 0.5, 1.3) -- small fish breathe faster
        q.breath = (q.breath or random()) + dt * rate * (sleep and 0.5 or kind == "flee" and 1.6 or 1)
        local c = q.breath % 1
        if GAPE[look] then gape = c < 0.5 and 2 or 1 else gape = c < 0.25 and 2 or c < 0.6 and 3 or 1 end
    end
    -- something to look at: food, another fish, the snail, the cursor
    local x, y
    if STARE[look] then x = nil
    elseif q.food then x, y = q.food.x, q.food.y
    elseif a and a.o and kind ~= "flee" then local o = a.o.u and Body(a.o) or a.o; x, y = o.x, o.y or q.y
    elseif kind == "see" then x, y = a.x, a.y
    elseif mouse and mouse.idle < 2 and hypot(mouse.x - q.x, mouse.y - q.y) < m.half + 34 then x, y = mouse.x, mouse.y end
    local gaze
    if x then
        local ahead, below = (x - q.x) * q.dir - m.half * 0.5, y - q.y
        gaze = below > abs(ahead) * 0.8 + 3 and 4 or ahead > 0 and 2 or 3
    else
        q.glance = (q.glance or random() * 3) - dt
        if q.glance < 0 then q.glance, q.gaze = 0.8 + random() * 3, random() < 0.5 and 1 or random(2, 4) end
        gaze = q.gaze or 1
    end
    local lid = sleep and not RAM[look] and 2 or kind == "rest" and abs(q.vy) < 1.5 and 1 or 0 -- real fish have no eyelids, but nobody can see that they sleep
    if ns.LookOf(f) == "junnez" then
        lid = (sleep or trait == "doven") and 1 or 0
        q.blink = (q.blink or 1 + random() * 6) - dt
        if q.blink < -0.13 then q.blink = random() < 0.2 and 0.18 or 3 + random() * 5 end -- now and then twice in a row
        if q.blink < 0 or kind == "rest" and abs(q.vy) < 1.5 then lid = 2
        elseif q.blink < 0.10 then lid = 1 end -- close gradually before the full blink
    end
    -- a yawn: rare, and more a stretch before getting going than a sign of sleepiness
    if q.slept and not sleep then q.yawn = random() * 4 end
    q.slept = sleep
    q.yawn = (q.yawn or 20 + random() * 80) - dt
    if q.yawn < 0 then
        if q.yawn < -1.1 then q.yawn = 60 + random() * 90
        elseif not q.food and not sleep and kind ~= "flee" then gape = q.yawn < -0.2 and q.yawn > -0.9 and 4 or 2; if gape == 4 then ns.Saw("yawn") end end
    end
    if q.chew then
        q.chew = q.chew - dt
        gape = q.chew % 0.24 < 0.12 and 2 or 1
        if q.chew <= 0 then q.chew = nil end
    end
    local p = q.food
    if p and hypot(p.x - q.x, p.y - q.y) < m.half + 7 or q.gulp and q.y < Top(f) + 12 then gape = 4
    elseif kind == "beg" and q.y < Top(f) + 8 then gape = floor(clock * 3 + f.u) % 2 == 0 and 4 or 2
    elseif kind == "nip" and a.o and hypot(Body(a.o).x - q.x, Body(a.o).y - q.y) < Dim(a.o).half + m.half + 6 then gape = 4 end
    if kind == "flee" then lid = 0 end
    -- the side fins lie flat along the body at speed, and scull to hold the fish in place when it is slow
    local way = ns.Way(f)
    if speed > 10 and not PADDLE[way] then q.fin = 0 else q.fin = (q.fin or random() * 6) + dt * (sleep and 2 or PADDLE[way] and 7 or 5) end
    return gape, gaze, lid, FLAP[floor(q.fin) % 6 + 1]
end

-- Each visual shares the bounded particle pool, with distinct shapes and motion.
local FX = {
    fel    = { art = "fx_fel",     rise = -6, life = 0.88, opacity = 0.82, halo = 0.87, height = 1.50, pulse = 3.2 },
    frost  = { art = "fx_frost",   rise =  3, life = 1.05, opacity = 0.90, halo = 0.69, height = 1.42, pulse = 1.25 },
    arcane = { art = "fx_arcane",  rise = -2, life = 0.95, opacity = 0.85, halo = 1.02, height = 1.60, pulse = 2.45 },
    ember  = { art = "fx_ember",   rise = -13, life = 0.78, opacity = 0.94, halo = 0.84, height = 1.30, pulse = 3.7 },
    azerite= { art = "fx_azerite", rise = -5, life = 1.08, opacity = 0.92, halo = 0.90, height = 1.56, pulse = 1.4 },
    mist   = { art = "fx_mist",    rise = -2, life = 1.35, opacity = 0.48, halo = 0.60, height = 1.12, pulse = 0.9 },
    gold   = { art = "fx_gold",    rise =  0, life = 0.48, opacity = 0.98, halo = 0.59, height = 1.16, pulse = 1.9 },
    star   = { art = "fx_star",    rise = -2, life = 0.67, opacity = 0.96, halo = 0.62, height = 1.52, pulse = 2.9 },
    jewel  = { art = "fx_jewel",   rise =  1, life = 0.70, opacity = 0.91, halo = 0.72, height = 1.35, pulse = 2.3 },
}
local AZERITE_GOLD = { 1, 0.78, 0.40 }

---------------------------------------------------------------- occasional scenes for established best friends
local nextPairCheck = 0
local function PairAvailable(f, q)
    return not Asleep(f) and ns.Way(f) ~= "klo" and not q.food and not q.chew
        and (not q.act or q.act.k == "pal") and not q.hid
end

local function StartPair(f, g, a, b)
    local ma, mb = Dim(f), Dim(g)
    local x, y = (a.x + b.x) / 2, (a.y + b.y) / 2
    local offset = (ma.half + mb.half + 5) / 2
    local top = max(Top(f), Top(g)) + 6
    local low = min(149, 174 - max(ma.down, mb.down))
    local room = max(Side(f), Side(g)) + offset
    if room * 2 >= view.w or top >= low then return end
    local home, best
    if not RAM[Kind(f)] and not RAM[Kind(g)] then
        for _, d in ipairs(S.spots.hule or {}) do
            local score = abs(ns.sand.Pose(d).x - x) + (d.k == "sten" and 0 or 28)
            if not best or score < best then home, best = d, score end
        end
    end
    local dir = x < view.x + view.w / 2 and 1 or -1
    local pair = { a = f, b = g, ax = a, bx = b, dir = dir, offset = offset, top = top, low = low,
        x = InX(x + dir * 58, room), y = Clamp(y - 12, top, low), untilAt = clock + 13 }
    if home and best < view.w * 0.55 then
        local at = ns.sand.Pose(home)
        pair.restX = InX(at.x, room)
        pair.restY = Clamp(at.y - ns.decorBy[home.k].h - max(ma.down, mb.down) + 2, top, low)
        pair.x = InX((x + pair.restX) / 2 + dir * 30, room)
        pair.y = Clamp((y + pair.restY) / 2 - 12, top, low)
        pair.restAt, pair.untilAt = clock + 6, clock + 19
    end
    a.pair, b.pair, a.act, b.act = pair, pair, nil, nil
    a.pairAfter, b.pairAfter = clock + 75 + (f.u % 19), clock + 75 + (f.u % 19)
end

local function ChoosePairs()
    if S.edit or ns.guest or clock < nextPairCheck then return end
    nextPairCheck = clock + 2
    local byID = {}
    for _, f in ipairs(list) do byID[f.u] = f end
    for _, f in ipairs(list) do
        local g = f.pal and byID[f.pal]
        if g and f.u < g.u and g.pal == f.u then
            local a, b = Body(f), Body(g)
            a.pairAfter = a.pairAfter or clock + 12 + f.u % 17
            b.pairAfter = b.pairAfter or a.pairAfter
            if not a.pair and not b.pair and clock >= max(a.pairAfter, b.pairAfter)
                and abs(a.x - b.x) < view.w * 0.5 and PairAvailable(f, a) and PairAvailable(g, b) then
                StartPair(f, g, a, b)
            end
        end
    end
end

local function PairMotion(f, q)
    local pair = q.pair
    if not pair then return end
    local a, b, x, y = pair.a, pair.b, pair.ax, pair.bx
    if S.edit or clock >= pair.untilAt or a.tank ~= t0 or b.tank ~= t0 or a.pal ~= b.u or b.pal ~= a.u
        or not PairAvailable(a, x) or not PairAvailable(b, y) then
        x.pair, y.pair = nil, nil
        return
    end
    local lead = f == a
    local rest = pair.restAt and clock >= pair.restAt
    local side = (lead and 1 or -1) * pair.dir
    if rest then
        q.tx, q.ty = pair.restX + side * pair.offset, pair.restY
    else
        q.tx, q.ty = pair.x + side * pair.offset, Clamp(pair.y + (lead and -5 or 5), pair.top, pair.low)
    end
    local far = hypot(q.tx - q.x, q.ty - q.y)
    if far < 8 then q.face = rest and -side or pair.dir end
    local nearRest = rest and abs(x.x - x.tx) < 13 and abs(y.x - y.tx) < 13
        and abs(x.y - pair.restY) < 11 and abs(y.y - pair.restY) < 11
    if not pair.met and abs(x.x - y.x) < pair.offset * 2 + 11 and abs(x.y - y.y) < 19
        and (not pair.restX or nearRest) then
        pair.met = true
        x.heart = 1.4
    end
    return Clamp(far / 21, rest and 0.28 or 0.55, rest and 1.25 or 1.65)
end

local function PlaceFish(f, r, q, m)
    local bob = ns.Eggs.disco and sin(clock * 9 + f.u) * 3 or sin(clock * 1.3 + f.u) * 1.2
    local x = round((q.x - camera.x - m.w * r.sx / 2) * S.k)
    local y = -round((q.y - camera.y + bob - m.h * r.sy / 2) * S.k)
    if r.anchorX == x and r.anchorY == y then return end
    r.anchorX, r.anchorY = x, y
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", water, "TOPLEFT", x, y)
end

-- A direct, gentle response to the pointer. In the ordinary window only one curious fish follows, so the others stay easy to click.
local function Follows() return ns.window.immersive or not S.small and not S.edit and not ns.window.photo and not ns.window.resting end
local function FollowPointer(f, q, m)
    if not Follows() or not mouse or q.food or q.pair or Asleep(f)
        or ns.Way(f) == "klo" or q.act and q.act.k == "flee" then return end
    local trait = ns.Trait(f)
    local dx, dy = mouse.x - q.x, mouse.y - q.y
    local distance = hypot(dx, dy)
    if trait == "nysgerrig" and mouse.watch and mouse.watch[f.u] then
        local gap = m.half + 10
        local side = dx >= 0 and 1 or -1
        if abs(dx) > gap + 3 or abs(dy) > 5 then
            q.tx, q.ty = mouse.x - side * gap, mouse.y
        else
            q.tx, q.ty, q.face = q.x, q.y, side
        end
        return 0.96
    elseif ns.window.immersive and trait == "sky" and distance < m.half + 32 and mouse.idle < 0.9 then
        local side = dx < 0 and 1 or -1
        if abs(dx) < 1 then side = q.dir end
        q.tx, q.ty = q.x + side * 31, q.y + (dy > 0 and -9 or 9)
        return 1.15
    end
end

local function Swim(f, r, dt)
    local eggs = ns.Eggs
    local q, m = Body(f), Dim(f)
    local claw, speed = ns.Way(f) == "klo", 16 * (0.45 + 0.55 * min(1, f.fd / 40))
    if claw then speed = speed * 0.45 end
    q.wait, q.hid, q.face = q.wait - dt, false, 0
    local fast = ns.species[f.id].bloated and 0.6 or 1
    local pairPace = PairMotion(f, q)
    local p = q.food
    if p and p.live then
        local side = p.x >= q.x and 1 or -1
        q.tx, q.ty, fast = p.x - side * m.mouth * 0.8, p.y, EAT[ns.Trait(f)] or 2.6
        if abs(p.x - q.x) < max(9, m.half) and abs(p.y - q.y) < max(9, m.up * 0.6) then
            p.live, q.food = false, nil
            p:Hide()
            f.fd = min(100, f.fd + 14)
            if not ns.guest then ns.Gain(1); ns.Did("feed", 1) end
            Burst(p.x, p.y, 3, { 1, 0.85, 0.63 }, 16)
            q.chew = 0.5
            if f.fd >= 90 then q.heart = 1.4 end
            ns.Fire("stats")
        end
    else fast = fast * (pairPace or Act(f, q, m, dt) or Steer(f, q, dt) * (PACE[ns.Trait(f)] or 1)) end
    fast = FollowPointer(f, q, m) or fast
    if claw then q.ty = 158 + (q.lift or 0) end
    q.lift = (q.lift or 0) + (Clamp(ns.sand.Shift(q.x), -30, 6) - (q.lift or 0)) * min(1, dt * 3) -- the ground follows the sand
    local asleep = not p and not RAM[Kind(f)] and Asleep(f)
    if asleep then -- sinks to the bottom, hardly moves, and a bubble rises now and then
        if ns.Way(f) ~= "hule" and not claw then q.ty, fast = max(q.ty, 175 - m.down - 12), fast * 0.6 end
        q.zz = (q.zz or random() * 4) - dt
        if q.zz < 0 then
            q.zz = 3.5 + random() * 3
            if not claw then Part(q.x + q.dir * m.mouth * 0.7, q.y - m.up, q.dir * 2, -7, 2.4, nil, "z") end
            ns.Saw("sleep")
        end
    elseif not p then fast = fast * ns.weather.pace end
    if RAM[Kind(f)] then fast = max(fast, 0.8) end -- also in its sleep
    if S.edit then fast = fast * 0.5 end
    local low = max(Top(f) + 4, min(162, 175 - m.down) + q.lift)
    q.tx, q.ty = InX(q.tx, Side(f)), Clamp(q.ty, min(low, Top(f) + (q.food and 0 or ns.weather.deep)), low)
    local look = Kind(f)
    if RAM[look] and not q.food and hypot(q.tx - q.x, q.ty - q.y) < 12 then -- must keep going to breathe
        q.act, q.wait = nil, 6 + random() * 5
        q.tx, q.ty = InX(q.x > view.x + view.w / 2 and view.x or view.r, Side(f)), Clamp(MapY(26 + random() * 90), Top(f), low)
    end
    local dx, dy = q.tx - q.x, q.ty - q.y
    local d = max(1, hypot(dx, dy))
    local go = d > 5 and 1 or 0
    local a = min(1, dt * 1.6)
    q.vx = q.vx + (dx / d * speed * fast * go - q.vx) * a
    q.vy = q.vy + (dy / d * speed * fast * go * (claw and 3 or 0.6) - q.vy) * a
    q.x = InX(q.x + q.vx * dt, Side(f))
    q.y = Clamp(q.y + q.vy * dt, Top(f), low)
    if q.face ~= 0 then q.dir = q.face elseif abs(q.vx) > 1.5 then q.dir = q.vx > 0 and 1 or -1 end
    if eggs.disco and not q.food then q.dir = floor(clock * 1.6 + f.u * 0.5) % 2 == 0 and 1 or -1 end
    q.turn = q.dir > 0 and min(1, q.turn + dt * 5) or max(-1, q.turn - dt * 5)
    -- large fish beat the tail more slowly, a fish at rest hardly at all, and a lobster moves its legs when it walks
    if claw then q.beat = q.beat + dt * abs(q.vx) * 0.9; if random() < dt * 0.4 then q.beat = q.beat + 1 end
    else
        local pace = math.abs(q.vx)
        local resting = pace < 2 and not RAM[look]
        local finDriven = PADDLE[ns.Way(f)] and not RAM[look]
        local rate = (resting and 0.42 or 0.95) + pace * (finDriven and 0.20 or 0.32)
        q.beat = q.beat + dt * rate * Clamp((30 / m.len) ^ 0.6, 0.55, 1.4)
    end

    -- picture
    local flat = abs(q.turn)
    local dir, sx = (q.turn >= 0) ~= (eggs.back or false) and 1 or -1, flat > 0.75 and 1 or flat > 0.4 and 0.7 or 0.35
    local sy = look == "13755" and 1 - floor(max(0, sin(clock * 2.2 + f.u)) ^ 4 * 2 + 0.5) * 0.07 or 1 -- the squid squeezes its body to shoot forward
    if r.dir ~= dir or r.sx ~= sx or r.sy ~= sy then r.dir, r.sx, r.sy = dir, sx, sy; r:Layout() end
    r:Fold(not q.food and abs(q.vx) > 9 and not (q.act and q.act.k ~= "see"))
    if r.folded then ns.Saw("sail") end
    r:Animate(floor(q.beat) % 4 + 1)
    r:Face(Express(f, q, m, dt))
    PlaceFish(f, r, q, m)
    local level = q.hid and 6 or r.level
    if r.now ~= level then r.now = level; r:SetFrameLevel(water:GetFrameLevel() + level) end

    -- shadow on the sand
    if (claw or ns.Way(f) == "bund") and abs(q.vx) > 3 and q.y > low - 8 then -- tracks
        local px, y = q.x - q.dir * m.half * 0.5, max(168 + q.lift, ns.sand.Floor(q.x) + 4)
        if q.trackX and abs(px - q.trackX) > 3 then ns.sand.Trace(q.trackX, q.trackY, px, y, 0.45, "fish"); q.trackX = nil end
        if not q.trackX then q.trackX, q.trackY = px, y end
    else q.trackX = nil end
    local near = Clamp(1 - (168 - q.y) / 150, 0, 1)
    local w = max(3, round(m.half * 1.7 * sx * (0.6 + 0.4 * near)))
    r.ground:SetSize(w * S.k, r.ground.h * S.k)
    r.ground:SetAlpha(0.25 + 0.6 * near)
    Put(r.ground, q.x - w / 2, 165 + q.lift)

    -- skins that shine
    local st = r.style
    if st.glow then
        local effect = FX[st.effect] or FX.jewel
        local quiet = Calm()
        r.halo:SetAlpha((0.16 + 0.24 * dark) * effect.halo * (quiet and 0.52 or (0.87 + 0.13 * sin(clock * effect.pulse + f.u))))
        r.halo:SetShown(ShowParticle(false))
        if st.colors2 then
            local c = floor((1 - math.cos(clock * 1.4)) * 5) / 10
            if r.cycle ~= c then
                r.cycle = c
                r:Colour(c)
                if st.effect == "azerite" then
                    local g = st.glow
                    r.halo:SetVertexColor(g[1] + (AZERITE_GOLD[1] - g[1]) * c,
                        g[2] + (AZERITE_GOLD[2] - g[2]) * c, g[3] + (AZERITE_GOLD[3] - g[3]) * c)
                end
            end
        end
        if random() < dt * (st.rank > 4 and 2.4 or 1.2) then
            local dx, dy = random() - 0.5, random() - 0.5
            local mist, gilded = st.effect == "mist", st.effect == "gold"
            local x = q.x + (mist and -q.dir * m.half * 0.65 + dx * m.half * 0.55 or dx * m.half * 1.45)
            local y = q.y + dy * (gilded and m.up or 10)
            local color = st.effect == "azerite" and dx > 0 and AZERITE_GOLD or st.glow
            Part(x, y, gilded and q.vx * 0.75 or -q.vx * 0.2, effect.rise, effect.life,
                color, nil, effect.art, effect.opacity)
        end
    end

    -- a sign above the head: chosen, happy or hungry
    if q.heart then q.heart = q.heart - dt; if q.heart <= 0 then q.heart = nil end end
    local sign
    if ns.window.immersive then sign = q.heart and "hjerte"
    elseif not ns.window.photo then sign = f.u == sel and "pil" or q.heart and "hjerte" or f.fd < 38 and not S.small and "udraab" end
    if sign then
        if r.sign.art ~= sign then ns.SetArt(r.sign, sign) end
        Fit(r.sign)
        local x, y = q.x, q.y - m.up
        if sign == "hjerte" and q.pair and q.pair.met and q.pair.ax == q then
            local partner = q.pair
            x = (partner.ax.x + partner.bx.x) / 2
            y = min(y, partner.bx.y - Dim(partner.b).up)
        end
        Put(r.sign, x - r.sign.w / 2, y - r.sign.h - 2 + sin(clock * 4) * 0.8)
    end
    r.sign:SetShown(sign and not q.hid and true or false)
end

---------------------------------------------------------------- algae, pearls, snails, helpers
local function UpdateAlgae()
    local a = ns.Tank(t0).algae
    for i = 1, #a do
        local t, v = algae[i], a[i]
        if v > 0 and not t then
            t = ns.Tex(lay.algae, "Alger.tga", "ARTWORK", i % 7)
            local x, y = (i - 1) % ns.COLS, floor((i - 1) / ns.COLS)
            t.x, t.y, t.kind, t.v = x * ns.CELL - 8, y * ns.CELL - 8, (x * 7 + y * 5 + x * y) % 4, 0
            t.flip = (x * 3 + y) % 2 == 0
            algae[i] = t
        end
        if t and (t.v ~= v or t.seen ~= S.k) then
            t.v = v
            if v > 0 then
                local l, r = t.kind / 4, (t.kind + 1) / 4
                if t.flip then l, r = r, l end
                t:SetTexCoord(l, r, (v - 1) / 4, v / 4)
                if t.seen ~= S.k then t.seen = S.k; t:SetSize(32 * S.k, 32 * S.k) end
                Put(t, t.x, t.y)
                t:Show()
            else t.seen = nil; t:Hide() end
        end
    end
end

local function UpdatePearls(dt)
    local tank = ns.Tank(t0)
    for i, p in ipairs(tank.pearls) do
        local t = pearls[i]
        if not t then t = ns.Art(lay.pearls, "perle", "ARTWORK"); t.star = ns.Art(lay.pearls, "blink", "ARTWORK", 1); pearls[i] = t end
        if p.y < p.g then p.y = min(p.g, p.y + dt * 22) end
        local ground = Clamp(p.g + ns.sand.Shift(p.x), 130, 177)
        local py = p.y >= p.g and ground or min(p.y, ground)
        Fit(t)
        Put(t, p.x - 2, py - 2)
        t:Show()
        local on = floor(clock * 2 + p.x) % 5 == 0
        if on then Fit(t.star); Put(t.star, p.x - 1, py - 5) end
        t.star:SetShown(on)
        -- the cursor picks pearls up by itself
        if mouse and not S.edit and abs(mouse.x - p.x) < 9 and abs(mouse.y - py) < 9 and mouse.idle < 1 then
            ns.TakePearl(t0, i)
            for _ = 1, 4 do Part(p.x, py, (random() - 0.5) * 20, -14 - random() * 12, 0.8, { 1, 0.94, 0.98 }) end
            ns.Fire("sound", "pearl")
            ns.Fire("stats")
            break
        end
    end
    for i = #tank.pearls + 1, #pearls do pearls[i]:Hide(); pearls[i].star:Hide() end
end

function S.Gather()
    local n = #ns.Tank(t0).pearls
    for i = n, 1, -1 do
        local p = ns.TakePearl(t0, i)
        Part(p.x, p.y, 0, -26, 0.9, { 1, 0.94, 0.98 })
    end
    ns.Say(n == 0 and L("Ingen perler på bunden lige nu. Glade fisk laver flere.", "No pearls on the sand right now. Happy fish make more.")
        or n == 1 and L("1 perle samlet.", "1 pearl gathered.") or L("%d perler samlet.", "%d pearls gathered."):format(n))
    if n > 0 then ns.Fire("sound", "pearl") end
    ns.Fire("stats")
end

-- Snails are seen from below through the glass and are put together from parts (Snegl.tga): the foot with waves of
-- muscle running forward, the feelers, and the shell that is dragged half a beat behind. Four drawn angles, turned in
-- quarters with the corners, make 16 ways to face. Behind them they leave slime, which dries up and fades.
local TURN = { [0] = function(l, r, t, b) return l, t, l, b, r, t, r, b end, function(l, r, t, b) return l, b, r, b, l, t, r, t end,
    function(l, r, t, b) return r, b, r, t, l, b, l, t end, function(l, r, t, b) return r, t, l, t, r, b, l, b end }
local FEELERS, SHELLS, SLIME, DRY = 40, 56, 56 + 17 * 4, 28
local crawl, slime = setmetatable({}, { __mode = "k" }), { at = 0, t = 0 }

local function Cell(t, n, turn)
    if t.cell == n and t.turn == turn then return end
    t.cell, t.turn = n, turn
    local x, y = n % 16 * 32, floor(n / 16) * 32
    t:SetTexCoord(TURN[turn](x / 512, (x + 32) / 512, y / 256, (y + 32) / 256))
end

local function Move(t, x, y)
    local px, py = round(x - camera.x), round(y - camera.y)
    if t.px == px and t.py == py and t.pk == S.k then return end
    t.px, t.py, t.pk = px, py, S.k
    Put(t, x, y)
end

local function DropSlime(x, y)
    slime.at = slime.at % 220 + 1
    local t = slime[slime.at]
    if not t then t = ns.Tex(lay.snails, "Snegl.tga", "BACKGROUND"); slime[slime.at] = t end
    t.x, t.y, t.life = x, y, DRY
    Cell(t, SLIME + random(0, 3), random(0, 3))
    t:SetSize(32 * S.k, 32 * S.k)
    t:SetAlpha(1)
    Put(t, x - 16, y - 16)
    t:Show()
end

local function WipeSlime(x, y, r)
    for _, t in ipairs(slime) do
        if t.life > 0 and (not x or hypot(t.x - x, t.y - y) < r) then t.life = 0; t:Hide() end
    end
end

local function UpdateSlime(dt)
    slime.t = slime.t + dt
    if slime.t < 0.2 then return end
    for _, t in ipairs(slime) do
        if t.life > 0 then
            t.life = t.life - slime.t
            if t.life <= 0 then t.life = 0; t:Hide()
            else
                t:SetAlpha(min(1, t.life / DRY * 1.25))
                if t.life > DRY * 0.4 and random() < 0.0012 then Part(t.x - 2, t.y - 2, 0, 0, 0.5, { 0.85, 1, 1 }, false) end
            end
        end
    end
    slime.t = 0
end

local function MoveSnail(n, s, dt)
    local x, y = n.tx or s.wx, n.ty or s.wy
    if x then x, y = InX(x, 14), Clamp(y, view.y + 14, 166) end
    local d = x and hypot(x - n.x, y - n.y) or 0
    s.go = false
    if s.shy > 0 then s.shy = s.shy - dt; return end
    if x and d <= 3 then -- there: graze a while, then take a stroll
        if n.tx then ns.Nibble(ns.Tank(t0), n) end
        n.tx, n.ty, s.wx, s.wy, s.rest, s.face = nil, nil, nil, nil, 12 + random() * 25, s.ang
    elseif x then
        local turn = (atan2(x - n.x, n.y - y) - s.ang + pi) % (2 * pi) - pi
        s.ang = (s.ang + Clamp(turn, -0.7 * dt, 0.7 * dt)) % (2 * pi)
        s.beat = (s.beat + dt * 0.95) % 1
        -- the body stretches and is pulled along, so the speed swells with the waves; sharp turns are made on the spot
        local v = min(d, dt * 4.8 * max(0, cos(turn)) * (1 + 0.55 * sin(s.beat * 2 * pi)))
        n.x, n.y = n.x + sin(s.ang) * v, n.y - cos(s.ang) * v
        s.far = s.far + v
        if s.far > 2.5 then s.far = 0; DropSlime(n.x - sin(s.ang) * 8, n.y + cos(s.ang) * 8) end
        s.go = true
    else
        s.rest = s.rest - dt
        s.face = s.face or s.ang
        s.ang = (s.face + sin(clock * 0.8 + s.seed) * 0.42) % (2 * pi) -- the head swings from side to side while it eats
        s.beat = (s.beat + dt * 0.4) % 1
        if s.rest < 0 then
            s.face = nil
            s.wx, s.wy = InX(n.x + (random() - 0.5) * 150, 16), Clamp(n.y + (random() - 0.5) * 110, view.y + 18, 162)
        end
    end
end

local function Feel(n, s, dt) -- the feelers: they wave, blink, and follow the cursor
    s.look = s.look - dt
    if s.look < 0 then
        local r = random()
        s.feel, s.look = r < 0.12 and 3 or random(0, 2), r < 0.12 and 0.25 or 0.7 + random() * 1.8
    end
    if mouse and s.feel < 3 then
        local x, y = mouse.x - n.x, mouse.y - n.y
        if hypot(x, y) < 45 then
            local side = x * cos(s.ang) + y * sin(s.ang)
            return side > 6 and 2 or side < -6 and 1 or 0
        end
    end
    return s.feel
end

S.visitor = nil -- one snail more, for the secrets
local function DrawSnail(i, n, dt)
    local s, t = crawl[n], snails[i]
    if not s then s = { ang = random() * 6.28, beat = random(), far = 0, rest = 3 + random() * 9, shy = 0, look = 0, feel = 0, seed = random() * 6 }; crawl[n] = s end
    if not t then
        t = { shell = ns.Tex(lay.snails, "Snegl.tga", "BORDER"), feel = ns.Tex(lay.snails, "Snegl.tga", "ARTWORK", 0), foot = ns.Tex(lay.snails, "Snegl.tga", "ARTWORK", 1) }
        for _, p in pairs(t) do p:SetVertexColor(0.86, 0.94, 0.94) end -- a little water colour
        snails[i] = t
    end
    n.x, n.y = InX(n.x, 12), Clamp(n.y, view.y + 12, 168)
    MoveSnail(n, s, dt)
    local dir = floor(s.ang / (pi / 8) + 0.5) % 16
    local a, turn = dir % 4, floor(dir / 4)
    local foot, feel = floor(s.beat * 8) % 8, Feel(n, s, dt)
    if s.shy > 2.85 or s.shy > 0.35 and s.shy < 0.7 then foot, feel = 8, nil
    elseif s.shy >= 0.7 then foot, feel = 9, nil
    elseif s.shy > 0 then feel = 3 end
    Cell(t.foot, foot * 4 + a, turn)
    Cell(t.shell, SHELLS + (ns.snailKinds[n.k] or 0) * 4 + a, turn)
    local lag = s.go and 0.9 * sin(s.beat * 2 * pi - 1) or 0
    if t.foot.k ~= S.k then for _, p in pairs(t) do p.k = S.k; p:SetSize(32 * S.k, 32 * S.k) end end
    Move(t.foot, n.x - 16, n.y - 16)
    Move(t.shell, n.x - 16 + sin(s.ang) * lag, n.y - 16 - cos(s.ang) * lag)
    if feel then
        local out = foot < 8 and 1.2 * sin(foot / 8 * 2 * pi) or 0 -- the head reaches forward with the foot
        Cell(t.feel, FEELERS + feel * 4 + a, turn)
        Move(t.feel, n.x - 16 + sin(s.ang) * out, n.y - 16 - cos(s.ang) * out)
    end
    t.foot:Show(); t.shell:Show(); t.feel:SetShown(feel ~= nil)
end

local function UpdateSnails(dt)
    local list = ns.Tank(t0).snails
    local n = #list
    for i = 1, n do DrawSnail(i, list[i], dt) end
    if S.visitor then n = n + 1; DrawSnail(n, S.visitor, dt) end
    for i = n + 1, #snails do for _, p in pairs(snails[i]) do p:Hide() end end
    UpdateSlime(dt)
end

local function Boop(n) -- a touched snail pulls into its shell and peeks out again
    local s = crawl[n]
    if not s or s.shy > 0 then return end
    s.shy = 3
    for _ = 1, 3 do Part(n.x + random(-5, 5), n.y - 4, 0, -16, 3, nil, true) end
end

local crab, magnet = { x = 160, dir = 1 }, { t = 9, band = 4 }
local gear = {}
local function UpdateGear(dt)
    if ns.guest then return end
    local l = ns.GearLevel("filter")
    if l > 0 then
        gear.filter = gear.filter or ns.Art(lay.gear, "u_filter1", "ARTWORK")
        ns.SetArt(gear.filter, "u_filter" .. l)
        Fit(gear.filter)
        Put(gear.filter, view.x + 3, view.y + view.h / 3)
        gear.filter:Show()
        if random() < dt * (0.6 + l * 0.6) then Part(view.x + 10 + random() * 4, view.y + view.h / 3, 3, -15, 5, nil, true) end
    end
    l = ns.GearLevel("fod")
    if l > 0 then
        gear.fod = gear.fod or ns.Art(lay.gear, "u_fod1", "ARTWORK")
        ns.SetArt(gear.fod, "u_fod" .. l)
        Fit(gear.fod)
        Put(gear.fod, view.r - 44, view.y + 1)
        gear.fod:Show()
    end
    if ns.GearLevel("krebs") > 0 then
        gear.krebs = gear.krebs or ns.Art(lay.pearls, "u_krebs1", "ARTWORK", 2)
        local goal, bd
        for _, p in ipairs(ns.Tank(t0).pearls) do local d = abs(p.x - crab.x); if not bd or d < bd then goal, bd = p, d end end
        local go = goal and bd > 3
        if go then crab.dir = goal.x > crab.x and 1 or -1; crab.x = crab.x + crab.dir * dt * 9 end
        crab.x = InX(crab.x, 12)
        local t = ns.SetArt(gear.krebs, go and clock * 5 % 2 < 1 and "u_krebs2" or "u_krebs1")
        if crab.dir < 0 then local a = ns.art[t.art]; t:SetTexCoord((a[1] + a[3]) / 512, a[1] / 512, a[2] / 512, (a[2] + a[4]) / 512) end
        Fit(t)
        Put(t, crab.x - t.w / 2, 165 + Clamp(ns.sand.Shift(crab.x), -30, 4))
        t:Show()
    end
    l = ns.GearLevel("magnet")
    if l > 0 then
        gear.magnet = gear.magnet or ns.Art(lay.glass, "u_magnet1", "ARTWORK", 2)
        ns.SetArt(gear.magnet, "u_magnet" .. l)
        magnet.t = magnet.t + dt
        local u, w = min(1, magnet.t / 2.6), view.w / 5
        local x = view.x + magnet.band * w + w / 2 - 10
        Fit(gear.magnet)
        Put(gear.magnet, x, view.y + u * (166 - view.y))
        gear.magnet:Show()
        if u < 1 and random() < dt * 24 then Part(x + random() * 20, view.y + u * (160 - view.y), (random() - 0.5) * 20, -10, 0.6, { 0.92, 1, 1 }) end
    end
    for _, t in pairs(gear) do if ns.GearLevel("filter") + ns.GearLevel("fod") + ns.GearLevel("krebs") + ns.GearLevel("magnet") == 0 then t:Hide() end end
end

---------------------------------------------------------------- plants and decorations
local SLICE = 3
local pokes = setmetatable({}, { __mode = "k" }) -- decorations that were just touched, and when
local function Poked(d, seconds) -- 1 right after the touch, then down to 0
    local at = pokes[d]
    return at and max(0, 1 - (clock - at) / seconds) or 0
end
local function UpdatePlants()
    for i = 1, slices.n or 0 do
        local t = slices[i]
        local shaken, p = Poked(t.p, 1.8), ns.sand.Pose(t.p)
        if t.i == 1 then
            local loose = ns.sand.Loose(t.p)
            p.bend = Clamp((ns.sand.Current(p.x, p.y - 16)) / 20, -1.3, 1.3)
            p.sway = loose > 0 and sin(clock * 1.7) * loose * 3 + p.bend * loose * 4 or 0
        end
        local x, y = round(p.x + p.sway), round(p.y)
        local dx = round(sin(clock * 1.1 + t.i * 0.42 + t.p.x * 0.7) * t.i * t.i * 0.028 + p.bend * t.i * t.i * 0.075 + (shaken > 0 and sin(clock * 13 - t.i * 0.5) * shaken * t.i * 0.42 or 0))
        if t.dx ~= dx or t.px ~= x or t.py ~= y then
            t.dx, t.px, t.py = dx, x, y
            Put(t, x - 13 + dx, y - t.i * SLICE)
        end
    end
end

-- Puts one decoration where the sand says it is. A tilted one is turned by moving its four corners, in steps of 7.5 degrees.
local function Place(f, hop, frame)
    local d, s, p = f.d, f.spec, ns.sand.Pose(f.d)
    local a = round(p.a / (pi / 24)) * pi / 24
    local x, y = round(p.x), round(p.y) - (hop or 0)
    if f.px == x and f.py == y and f.pa == a and f.frame == (frame or 0) and f.pk == S.k then return end
    f.px, f.py, f.pa, f.frame, f.pk = x, y, a, frame or 0, S.k
    local width = f.shadowWidth
    Put(f.shadow, x - width / 2, min(178, round(p.y)) - 2)
    f.shadow:SetShown(p.y > ns.sand.Floor(x) - 6)
    if s.plant then return end
    local key = f.frame > 0 and "kiste" .. f.frame or "d_" .. d.k
    ns.SetArt(f.pic, key)
    local art = ns.art[key]
    if d.f then f.pic:SetTexCoord((art[1] + art[3]) / 512, art[1] / 512, art[2] / 512, (art[2] + art[4]) / 512) end
    Fit(f.pic)
    local w, h = art[3], art[4]
    local c, n = cos(a), sin(a)
    local tall = a == 0 and h or s.h * abs(c) + s.w * abs(n)
    Put(f.pic, x - w / 2, y - tall / 2 - h / 2)
    for i = 1, 4 do -- top left, bottom left, top right, bottom right
        local cx, cy = (i > 2 and w or -w) / 2, (i % 2 == 1 and h or -h) / 2
        f.pic:SetVertexOffset(i, a == 0 and 0 or (cx * c + cy * n - cx) * S.k, a == 0 and 0 or (cy * c - cx * n - cy) * S.k)
    end
    if f.lamp then
        local lx, ly = 0, 27 - tall / 2
        Put(f.lamp, x + lx * c + ly * n - 42, y - tall / 2 - ly * c - 42)
    end
end

local function DrawDecor(wakeSupported)
    local tank = ns.Tank(t0)
    ns.sand.Decor(wakeSupported)
    local order = {}
    for i, d in ipairs(tank.decor) do order[i] = { d, i } end
    table.sort(order, function(a, b) if a[1].y ~= b[1].y then return a[1].y < b[1].y end return a[2] < b[2] end)
    slices.n, props.n, S.lampN = 0, 0, 0
    for rank, e in ipairs(order) do
        local d, spec = e[1], ns.decorBy[e[1].k]
        local f = Take(props, function()
            local frame = CreateFrame("Frame", nil, water)
            frame.shadow = ns.Art(frame, "skygge", "BACKGROUND")
            frame.pic = ns.Tex(frame, "Ting.tga", "ARTWORK")
            return frame
        end)
        local shadowWidth = max(8, round(spec.w * (spec.plant and 0.64 or 0.92)))
        Fit(f.shadow, shadowWidth, 4)
        f.shadowWidth = shadowWidth
        f.shadow:SetAlpha(spec.plant and 0.36 or 0.56)
        f:SetFrameLevel(water:GetFrameLevel() + (d.y >= 168 and 46 or 10) + rank)
        f.d, f.i, f.spec, f.lamp, f.px = d, e[2], spec, nil, nil
        f:SetAllPoints(water)
        f:Show()
        f.pic:SetShown(not spec.plant)
        if spec.plant then
            local a = ns.art["p_" .. d.k .. (e[2] % 3 == 2 and "Lav" or "")]
            for i = 1, a[4] / SLICE do
                local t = Take(slices, function() return ns.Tex(water, "Ting.tga", "ARTWORK") end)
                t:SetParent(f)
                local top = a[2] + a[4] - i * SLICE
                local l, r = a[1] / 512, (a[1] + a[3]) / 512
                if d.f then l, r = r, l end
                t:SetTexCoord(l, r, top / 512, (top + SLICE) / 512)
                t:SetSize(a[3] * S.k, SLICE * S.k)
                t.p, t.i, t.dx = d, i, nil
                t:Show()
            end
        else
            if spec.glow then
                S.lampN = S.lampN + 1
                local l = lamps[S.lampN]
                if not l then l = lay.top:CreateTexture(nil, "ARTWORK"); l:SetTexture(ns.MEDIA .. "Gloed.tga"); l:SetBlendMode("ADD"); lamps[S.lampN] = l end
                if d.k == "lygte" then l:SetVertexColor(1, 0.76, 0.38) elseif d.k == "kompas" then l:SetVertexColor(0.35, 1, 0.85) else l:SetVertexColor(0.6, 0.8, 1) end
                l.d = d
                l:SetSize(84 * S.k, 84 * S.k)
                l:Show()
                f.lamp = l
            end
        end
        Place(f)
    end
    for i = props.n + 1, #props do props[i]:Hide(); props[i].d = nil end
    for i = slices.n + 1, #slices do slices[i]:Hide() end
    for i = S.lampN + 1, #lamps do lamps[i]:Hide() end
    S.spots = {}
    for way in pairs(NEEDS) do S.spots[way] = ns.Spots(way, t0) end
    S.hose, S.tall = nil, {}
    for _, d in ipairs(tank.decor) do
        local s = ns.decorBy[d.k]
        if d.k == "slange" then S.hose = d end
        if not s.plant and s.h > 26 and s.w > 24 then S.tall[#S.tall + 1] = d end
    end
    S.pick:SetShown(false)
end

local function UpdateDecor(dt)
    for i = 1, props.n or 0 do
        local f = props[i]
        local hop = f.spec.plant and 0 or Poked(f.d, 0.45)
        hop = hop > 0 and round(sin(hop * math.pi) * 3) or 0
        local p = ns.sand.Pose(f.d)
        Place(f, hop, f.d.k == "kiste" and ns.sand.Chest(f.d, dt) or nil)
        if f.d.k == "slange" then
            if random() < dt * 9 then
                local u = ns.sand.Current(p.x, p.y - 20)
                ns.sand.Bubble(p.x + (random() - 0.5) * f.spec.w * 0.9, p.y - 4, u * 0.3, -20 - random() * 10)
            end
        elseif f.spec.bubbles and random() < dt * 0.6 then ns.sand.Bubble(p.x + random(-5, 5), p.y - 16, 0, -20 - random() * 8) end
        if f.spec.twinkle and random() < dt * 5 then
            local c = random(3)
            Part(p.x + random(-9, 9), p.y - random(8, 30), 0, 0, 0.7, c == 1 and { 1, 0.35, 0.35 } or c == 2 and { 1, 0.89, 0.35 } or { 0.42, 0.78, 1 }, false)
        end
        if S.edit and f.i == S.chosen then
            local w, h = ns.sand.Extent(f.d, p)
            w, h = w / 0.88 + 4, h / 0.94 + 4
            S.pick:SetSize(w * S.k, h * S.k)
            Put(S.pick, p.x - w / 2, p.y - h + 2)
            S.pick:Show()
        end
    end
    if not S.edit or not S.chosen then S.pick:Hide() end
end

-- A touched decoration answers: plants shake, lamps flare, chests let their air out, and whoever lives there looks up
local function Poke(index)
    local d = ns.Tank(t0).decor[index]
    local s = d and ns.decorBy[d.k]
    if not s or pokes[d] and clock - pokes[d] < 0.5 then return end
    pokes[d] = clock
    ns.Fire("sound", "tap")
    if d.k == "kiste" then ns.sand.Open(d) elseif d.k == "kompas" then ns.sand.TurnFlow() end
    d = ns.sand.Pose(d)
    if s.plant then for _ = 1, 5 do Part(d.x + random(-7, 7), d.y - random(8, s.h), 0, -14 - random() * 8, 3, nil, true) end
    else
        for _ = 1, 6 do Part(d.x + (random() - 0.5) * s.w, d.y - 1, (random() - 0.5) * 24, -6 - random() * 8, 0.7, { 0.91, 0.85, 0.66 }) end
        if s.bubbles then for _ = 1, 9 do Part(d.x + random(-6, 6), d.y - s.h + 2, 0, -18 - random() * 14, 5, nil, true) end end
        if s.glow or s.twinkle then for _ = 1, 8 do Part(d.x + random(-9, 9), d.y - random(8, s.h), 0, -3, 0.8, { 1, 0.89, 0.55 }, false) end end
    end
    local n = 0
    for _, f in ipairs(list) do
        local q = Body(f)
        if n < 3 and hypot(q.x - d.x, q.y - (d.y - s.h / 2)) < s.w / 2 + 26 and not Asleep(f) and not q.food and not q.pair and ns.Way(f) ~= "klo" then
            n = n + 1
            if ns.Trait(f) == "sky" then q.act = { k = "flee", t = 1.4, slow = 2, x = q.x + (q.x >= d.x and 50 or -50), y = q.y - 20 }
            else q.act = { k = "see", t = 2.5, x = d.x, y = d.y - s.h - 6 } end
        end
    end
end

---------------------------------------------------------------- light
-- Dusk falls slowly from 20 to 21 and dawn breaks from 5 to 6, so nobody thinks the tank is broken
local function Darkness()
    if ns.nightTest ~= nil then return ns.nightTest and 1 or 0 end
    if not ns.IsNight() then return 0 end
    local h, m = 12, 0
    if GetGameTime then h, m = GetGameTime() end
    m = (m or 0) / 60
    return h == 20 and m or h == 5 and 1 - m or 1
end

local function UpdateLight(dt)
    local goal = Darkness()
    if dark ~= goal then dark = goal > dark and min(1, dark + dt * 0.5) or max(0, dark - dt * 0.5) end
    S.nightTex:SetAlpha(dark * S.glass)
    S.nightTex:SetShown(dark > 0)
    local calm, options = Calm(), PhotoOptions()
    local sun = options and options.weather == false and 1 or ns.weather.sun
    for i, r in ipairs(rays) do
        local strength = calm and 0.082 or 0.13 + 0.057 * sin(clock * 0.5 + i * 2.1)
        r:SetVertexColor(1 - 0.35 * dark, 1 - 0.15 * dark, 0.8 + 0.2 * dark, strength * (1 - 0.6 * dark) * sun)
    end
    for i = 1, S.lampN or 0 do lamps[i]:SetAlpha((0.14 + 0.6 * dark) * (calm and 0.62 or (0.94 + 0.06 * sin(clock * 5 + i))) + 0.4 * Poked(lamps[i].d, 1.2)) end
    local a = floor(clock * (calm and 2 or 7)) % 128 / 128
    local w, x = camera.w / 128, (camera.x - view.x) / 128
    S.net[1]:SetTexCoord(x + a, x + a + w, 0, 1)
    S.net[2]:SetTexCoord(x + 0.37 - a, x + 0.37 - a + w, 0, 1)
    for i = 1, 2 do
        local strength = calm and 0.15 or 0.29 + 0.07 * sin(clock * 0.8 + i * 2)
        S.net[i]:SetAlpha(strength * (1 - 0.55 * dark) * S.glass * sun)
    end
    local o = floor(clock * (calm and 3 or 9)) % 64 / 64 + (camera.x - view.x) / 64
    S.surface:SetTexCoord(o, o + camera.w / 64, 0, 1)
end

---------------------------------------------------------------- something big in the distance
-- Now and then a huge shadow glides past far behind the plants. It never does anything.
local giant = { wait = 40 }
local function UpdateGiant(dt)
    local f = giant.f
    if not giant.on then
        giant.wait = giant.wait - dt
        if giant.wait > 0 then return end
        if not f then f = ns.NewFish(water); f:SetFrameLevel(water:GetFrameLevel() + 1); giant.f = f end
        local ids = {}
        for id in pairs(ns.db.album) do local s = ns.Shape(ns.species[id].look, 4); if s.half > 26 then ids[#ids + 1] = id end end
        if #ids == 0 then ids[1] = 13757 end
        giant.id = ns.species[ids[random(#ids)]] and ids[random(#ids)] or next(ns.species)
        giant.dir = random() < 0.5 and -1 or 1
        f.dir, f.sx, f.step = giant.dir, 1, 1
        f:Dress(giant.id, ns.Style(giant.id, "nat"), 4, S.k * 2, { 0.02, 0.13, 0.17 })
        f:SetAlpha(0.2)
        giant.x, giant.y, giant.on = giant.dir > 0 and view.x - f.shape.w or view.r + f.shape.w, view.y + view.h * (0.25 + random() * 0.3), true
        f:Show()
    end
    giant.x = giant.x + giant.dir * dt * 13
    f:Animate(floor(clock * 2) % 4 + 1)
    f:ClearAllPoints()
    f:SetPoint("CENTER", water, "TOPLEFT", round((giant.x - camera.x) * S.k), -round((giant.y - camera.y + sin(clock * 0.6) * 3) * S.k))
    if giant.dir > 0 and giant.x > view.r + f.shape.w or giant.dir < 0 and giant.x < view.x - f.shape.w then
        giant.on, giant.wait = false, 150 + random() * 300
        ns.Saw("giant")
        f:Hide()
    end
end
function S.CallGiant() giant.wait = 0 end

---------------------------------------------------------------- putting it on screen
local function Newcomer(f) -- falls in through the surface
    body[f.u] = { x = view.x + view.w * (0.3 + random() * 0.4), y = view.y + 12, vx = 0, vy = 46, dir = 1, turn = 1, tx = 160, ty = 100, wait = 2, beat = 0 }
    local r = ns.RANKS[ns.FishRank(f)]
    for _ = 1, 22 do Part(body[f.u].x, view.y + 9, (random() - 0.5) * 60, random() * 18, 1.1, { r[2], r[3], r[4] }) end
    for _ = 1, 6 do Part(body[f.u].x + random(-8, 8), view.y + 30, 0, -14, 3, nil, true) end
    if not (sel and not S.selTime) then S.Select(f.u, 6) end -- an open card stays
    Welcome(f)
end

-- Fish that were caught while the aquarium was closed: the newest few make their entrance when it is seen again
local late = {}
ns.On("catch", function(_, _, _, _, f)
    if not f or water and water:IsVisible() then return end
    late[#late + 1] = f.u
    if #late > 3 then table.remove(late, 1) end
end)
local function LateArrivals()
    if not late[1] or ns.guest or PhotoOptions() or ns.window.photo or clock < (S.lateAt or 0) then return end
    for i, u in ipairs(late) do
        local f = ns.FishBy(u)
        if not f or not f.tank then table.remove(late, i); return end
        if f.tank == t0 then
            table.remove(late, i)
            S.lateAt = clock + 1.2
            Newcomer(f)
            return
        end
    end
end

local function DrawFish()
    list = ns.InTank(t0)
    for f in pairs(dims) do dims[f] = nil end
    pools.fish.n = 0
    for i, f in ipairs(list) do
        local r = Take(pools.fish, function()
            local r = ns.NewFish(water)
            r.ground = ns.Art(lay.ground, "skygge", "ARTWORK")
            r.halo = lay.ground:CreateTexture(nil, "ARTWORK", nil, 2)
            r.halo:SetTexture(ns.MEDIA .. "Gloed.tga")
            r.halo:SetBlendMode("ADD")
            r.halo:SetPoint("CENTER", r, "CENTER")
            r.sign = ns.Art(lay.signs, "pil", "ARTWORK")
            r:HookScript("OnHide", function() r.ground:Hide(); r.halo:Hide(); r.sign:Hide(); end)
            return r
        end)
        local q, m = Body(f), Dim(f)
        -- in a crowd some ordinary fish keep further back
        local far = #list > 5 and f.u % 3 == 0 and ns.FishRank(f) < 3 and f.u ~= sel
        r.depth, r.level, r.now, r.cycle = far and 0.26 or 0, far and 8 or 28 + i, nil, nil
        r.dir, r.sx, r.step, r.f = q.dir, 1, 1, f
        r:Dress(f.id, ns.FishStyle(f), ns.Stage(f), S.k)
        r:Show()
        ns.SetArt(r.ground, m.half > 20 and "skygge" or "skyggeLille")
        r.ground:Show()
        local g = r.style.glow
        if g then
            r.halo:SetVertexColor(g[1], g[2], g[3])
            local effect = FX[r.style.effect] or FX.jewel
            r.halo:SetSize(m.len * 2.2 * S.k, m.len * effect.height * S.k)
        end
        r.halo:SetShown(g ~= nil and ShowParticle(false))
        if PhotoOptions() then PlaceFish(f, r, q, m) end
        shown[i] = r
    end
    for i = #list + 1, #shown do shown[i] = nil end
    Rest(pools.fish)
end

local function ForAll(fn) for _, p in ipairs(parts) do fn(p) end end

-- Everything again: after a new size, water, zoom or background
local SHINE = { { 0.30, 0.10 }, { 0.43, 0.025 }, { 0.90, 0.07 } } -- place and width, in parts of the view
S.glass = 1 -- how much of the background is seen; the world shows through the rest
function S.RefreshPhoto()
    if not water or not camera then return end
    local options = PhotoOptions()
    if not PhotoPaused() then
        if photoFishDirty then photoFishDirty = nil; DrawFish() end
        if photoDecorDirty then
            local wakeSupported = photoDecorDirty == "supports"
            photoDecorDirty = nil
            DrawDecor(wakeSupported)
        end
    end
    for _, p in ipairs(parts) do p:SetShown(p.life > 0 and ShowParticle(p.bubble)) end
    for _, r in ipairs(shown) do
        r.halo:SetShown(r.style.glow ~= nil and ShowParticle(false))
        if options then r.sign:Hide() end
    end
    if options then S.label:Hide(); S.sponge:Hide() end
    if ns.weather and ns.weather.RefreshPhoto then ns.weather.RefreshPhoto() end
    UpdateLight(0)
end

function S.Draw()
    if not water then return end
    local oldTank, oldScale = t0, displayScale
    t0 = ns.View()
    view = ns.window.resting and ns.SIZES[5] or ns.Size(t0)
    local options, crop = PhotoOptions(), ns.window.photoView
    local reframe = t0 == oldTank and oldScale and (options or wasPhoto)
    if options and crop then
        camera = { x = crop.x, y = crop.y, w = crop.w, h = crop.h, r = crop.x + crop.w }
    else camera = view end
    wasPhoto = options ~= nil
    local k = S.k
    displayScale = k
    if reframe then
        local ratio = k / oldScale
        for t in pairs(positioned) do
            if ratio ~= 1 then
                local w, h = t:GetSize()
                t:SetSize(w * ratio, h * ratio)
            end
            t.pk = nil -- snail/plant position caches are tied to the previous camera
            Put(t, t.sceneX, t.sceneY)
        end
    end
    water:SetSize(camera.w * k, camera.h * k)
    S.back:SetTexture(ns.MEDIA .. "Bag_" .. ns.Tank(t0).theme .. ".tga", "CLAMP", "CLAMP", "NEAREST")
    S.back:SetAlpha(S.glass)
    ns.sand.Redraw()
    lay.algae:SetShown(S.glass == 1)
    S.back:SetTexCoord(camera.x / 512, camera.r / 512, camera.y / 256, (camera.y + camera.h) / 256)
    for i = 1, 2 do S.net[i]:SetSize(camera.w * k, 32 * k); Put(S.net[i], camera.x, 148) end
    S.surface:SetSize(camera.w * k, 8 * k)
    Put(S.surface, camera.x, view.y)
    for i, r in ipairs(rays) do
        r:SetSize((18 + i % 3 * 9) * k, view.h * 0.92 * k)
        Put(r, view.x + 30 + (i - 1) * (view.w - 10) / #rays, view.y)
        r:SetVertexOffset(2, -44 * k, 0)
        r:SetVertexOffset(4, -30 * k, 0)
    end
    for i, g in ipairs(S.shine) do
        local at, wide = SHINE[i][1], SHINE[i][2]
        g:SetSize(view.w * wide * k, view.h * k)
        g:SetAlpha(S.glass)
        Put(g, view.x + view.w * at, view.y)
        g:SetVertexOffset(2, -view.h * 0.45 * k, 0)
        g:SetVertexOffset(4, -view.h * 0.45 * k, 0)
    end
    if reframe then
        for i, f in ipairs(list) do
            local r, m = shown[i], Dim(f)
            if r.k ~= k then
                r.k = k
                r:Layout()
                local effect = FX[r.style.effect] or FX.jewel
                if r.style.glow then r.halo:SetSize(m.len * 2.2 * k, m.len * effect.height * k) end
            end
            PlaceFish(f, r, Body(f), m)
        end
        if giant.on then
            local f = giant.f
            f.k = k * 2; f:Layout()
            f:ClearAllPoints()
            f:SetPoint("CENTER", water, "TOPLEFT", round((giant.x - camera.x) * k),
                -round((giant.y - camera.y + sin(clock * 0.6) * 3) * k))
        end
        S.RefreshPhoto()
        return
    end
    photoFishDirty, photoDecorDirty = nil, nil
    ForAll(function(p) p.life = 0; p:Hide() end)
    for _, p in ipairs(pellets) do p.live = false; p:Hide(); Fit(p) end
    for _, t in pairs(algae) do t.seen, t.v = nil, 0; t:Hide() end
    for _, t in pairs(gear) do t:Hide() end
    WipeSlime()
    crab.x = InX(crab.x, 12)
    if giant.on then giant.on, giant.wait = false, 60; giant.f:Hide() end
    ns.Eggs.Clear()
    ns.animals.Clear()
    ns.sand.Layout()
    DrawDecor()
    DrawFish()
    UpdateAlgae()
end

function S.Select(u, time)
    sel, S.selTime = u, time
    local f = u and ns.FishBy(u)
    if f and not time then
        if water and f.tank == t0 then
            if f.fd > 60 then Body(f).heart = 1.4 end
            Greet(f)
        end
        if not ns.guest then ns.Did("look", 1, u) end
    end
    ns.Fire("select", f, time)
end

---------------------------------------------------------------- the mouse
-- One hand does it all: click a fish to look, click the water to feed, drag to wipe, touch a pearl to take it.
local press
local function Point()
    local cx, cy = GetCursorPosition()
    local s = water:GetEffectiveScale()
    return (cx / s - water:GetLeft()) / S.k + camera.x, (water:GetTop() - cy / s) / S.k + camera.y
end

local function FishAt(x, y)
    local best, bd
    for _, f in ipairs(list) do
        local q, m = Body(f), Dim(f)
        local dx, dy = abs(x - q.x) / (m.half + 3), abs(y - q.y) / (max(m.up, m.down) + 3)
        if dx < 1 and dy < 1 and (not bd or dx + dy < bd) then best, bd = f, dx + dy end
    end
    return best
end

local function DecorAt(x, y)
    local best, by
    for i, d in ipairs(ns.Tank(t0).decor) do
        local s = ns.decorBy[d.k]
        local p = ns.sand.Pose(d)
        local w, h = s.w, s.h
        if p.a ~= 0 then w, h = ns.sand.Extent(d, p) end
        if abs(x - p.x) < w / 2 + 2 and y < p.y + 3 and y > p.y - h - 3 and (not by or d.y > by) then best, by = i, d.y end
    end
    return best
end

-- Someone tries to move a decoration without the Arrange button: say where it is, a few times at most
local function DecorHint()
    local db = ns.db
    if ns.guest or ns.window.immersive or (db.decorHints or 0) >= 4 or S.hintAt and clock - S.hintAt < 60 then return end
    S.hintAt, db.decorHints = clock, (db.decorHints or 0) + 1
    ns.Say(S.small and L("Vil du flytte pynten? Tryk på + for det store vindue, og tryk på Flyt pynt der.", "Want to move decorations? Press + for the large window, then press Arrange there.")
        or L("Vil du flytte pynten? Tryk på Flyt pynt, og træk den derhen, hvor den skal stå.", "Want to move decorations? Press Arrange and drag them to where they should stand."))
end
-- The same for somebody who drags in the sand: once per session, and only a few times in all
local function SandHint()
    local db = ns.db
    if S.sandHinted or ns.guest or S.small or ns.window.immersive or (db.intro or 1) ~= 0 or (db.sandHints or 0) >= 3 then return end
    S.sandHinted, db.sandHints = true, (db.sandHints or 0) + 1
    ns.Say(L("Vil du forme sandet? Tryk på Flyt pynt, og træk i sandet.", "Want to shape the sand? Press Arrange and drag in the sand."))
end

local function Down()
    local x, y = Point()
    press = { x = x, y = y, on = not S.edit and DecorAt(x, y) ~= nil, sand = not S.edit and y >= ns.sand.Floor(x) - 4 }
    if S.edit then
        S.chosen = DecorAt(x, y)
        local d = S.chosen and ns.Tank(t0).decor[S.chosen]
        press.d = d
        ns.Fire("chosen", d)
    end
end

local function Up()
    if not press then return end
    local x, y = Point()
    local p = press
    press = nil
    if p.held then ns.sand.Drop(p.held) end
    if S.edit then
        if p.moved then DrawDecor(); ns.CheckThemes(); ns.Fire("stats"); ns.Fire("chosen")
        elseif hypot(x - p.x, y - p.y) <= 3 then -- a click, not the end of a drag: finds and the filter answer here too
            if not ns.sand.Take(x, y) and not p.d and ns.sand.OnFilter(x, y) then ns.sand.TurnFlow() end
        end
        return
    end
    if p.moved then
        ns.Fire("stats")
        if not p.wiped then
            if p.on then DecorHint() elseif p.sand and hypot(x - p.x, y - p.y) > 12 then SandHint() end
        end
        return
    end
    if S.pickedAt and clock - S.pickedAt < 0.4 then return end -- the second half of a double-click
    if ns.Eggs.Click(x, y) or ns.animals.Click(x, y) then return end
    if not ns.guest and ns.sand.Take(x, y) then return end
    local f = FishAt(x, y)
    if f then
        if ns.window.immersive then
            S.Select(f.u)
            S.selTime = 4
        else
            local again = sel == f.u and not S.selTime
            S.Select(not again and f.u or nil)
            S.pickedAt = not again and clock or nil
        end
    else
        if not ns.guest and ns.sand.OnFilter(x, y) then ns.sand.TurnFlow(); return end
        for _, n in ipairs(ns.Tank(t0).snails) do
            if hypot(n.x - x, n.y - y) < 11 then
                Boop(n)
                ns.Say(ns.WaterClean(t0) >= ns.db.goal and L("Vandet er rent nok, så sneglen holder fri.", "The water is clean enough, so the snail has time off.")
                    or L("Sneglen spiser alger, til vandet er %d %% rent.", "The snail eats algae until the water is %d%% clean."):format(ns.db.goal))
                return
            end
        end
        if sel and not S.selTime then S.Select(nil) end -- the same click closes the card and does what it does
        if p.on and (ns.guest or (ns.db.intro or 1) == 0) then Poke(DecorAt(x, y)); DecorHint()
        else S.Feed(x, y) end
    end
end

local function UpdateMouse(dt)
    if PhotoOptions() or not water:IsMouseOver() and not press then
        mouse, hoverFish = nil, nil
        S.label:Hide()
        return
    end
    local x, y = Point()
    if not mouse then mouse = { x = x, y = y, idle = 9 } end
    if abs(mouse.x - x) + abs(mouse.y - y) > 0.5 then mouse.idle = 0 else mouse.idle = mouse.idle + dt end
    mouse.speed = hypot(mouse.x - x, mouse.y - y) / max(dt, 0.001)
    mouse.x, mouse.y = x, y
    if Follows() and mouse.idle < 4 and not press then
        local a, b, near, second = nil, nil, 100, 100
        for _, f in ipairs(list) do
            local q = Body(f)
            if ns.Trait(f) == "nysgerrig" and not q.food and not q.pair and not Asleep(f) and ns.Way(f) ~= "klo" then
                local d = hypot(x - q.x, y - q.y)
                if d < near then b, second, a, near = a, near, f, d
                elseif d < second then b, second = f, d end
            end
        end
        mouse.watch = mouse.watch or {}
        for id in pairs(mouse.watch) do mouse.watch[id] = nil end
        if a then mouse.watch[a.u] = true end
        if b and ns.window.immersive then mouse.watch[b.u] = true end
    else mouse.watch = nil end
    if press then
        if not press.moved and hypot(x - press.x, y - press.y) > 3 then press.moved = true end
        if press.moved then
            if S.edit then
                local d = press.d
                if d then
                    if not press.held then ns.sand.Remember(); press.held = d; ns.sand.Hold(d, press.x, press.y) end
                    ns.sand.Drag(d, x, y)
                elseif press.lx and (x ~= press.lx or y ~= press.ly) then -- empty sand: the hand shapes it
                    if not press.kept and y >= ns.sand.Floor(x) - 10 then press.kept = true; ns.sand.Remember() end
                    ns.sand.Shape(press.lx, press.ly, x, y, min(1.6, 0.5 + hypot(x - press.lx, y - press.ly) * 0.12))
                    ns.sand.Trace(press.lx, press.ly, x, y, 0.9, "drag")
                end
            else
                if press.lx then ns.sand.Trace(press.lx, press.ly, x, y, 0.8, "drag") end
                Fit(S.sponge)
                Put(S.sponge, x - 9, y - 6)
                WipeSlime(x, y, 14)
                if not ns.guest and ns.Wipe(t0, x, y, 17) > 0 then
                    press.wiped = true
                    for _ = 1, 3 do Part(x, y, (random() - 0.5) * 34, -14, 0.7, { 0.92, 1, 1 }) end
                    UpdateAlgae()
                end
            end
            press.lx, press.ly = x, y
        end
    end
    S.sponge:SetShown(press and press.moved and not S.edit and true or false)
    hoverFish = not press and not S.edit and FishAt(x, y) or nil
end

-- What answers a click under the pointer: something to remember it by, its name and what the click does
local function Thing(x, y)
    local d = ns.sand
    local find = d.FindAt(x, y)
    if find then return find, find.k == "perle" and L("Perle", "Pearl") or d.ShellName(find.s), L("klik for at samle op", "click to pick up") end
    local i = DecorAt(x, y)
    if not ns.guest and d.OnFilter(x, y) and not (S.edit and i) then return "filter", L("Filter", "Filter"), L("klik for at dreje strømmen", "click to turn the current") end
    if S.edit then return end -- a click there chooses the piece
    if ns.animals.Under(x, y) then return ns.animals.Thing(x, y) end
    for _, n in ipairs(ns.Tank(t0).snails) do
        if hypot(n.x - x, n.y - y) < 11 then return n, L("Snegl", "Snail"), L("klik for at sige hej", "click to say hello") end
    end
    if not i or not (ns.guest or (ns.db.intro or 1) == 0) then return end
    local t = ns.Tank(t0).decor[i]
    local spec = ns.decorBy[t.k]
    return t, ns.Named(spec), t.k == "kiste" and L("klik for at åbne", "click to open")
        or t.k == "kompas" and not ns.guest and ns.GearLevel("filter") > 0 and L("klik for at dreje strømmen", "click to turn the current")
        or spec.plant and L("klik for at ryste den", "click to shake it") or L("klik for at røre ved den", "click to touch it")
end

-- The name of a thing, above the pointer, or of the chosen piece while arranging
local function ThingLabel()
    local w = ns.window
    if w.photo or w.immersive or w.resting or press then return false end
    local key, name, does, x, above, below
    if not hoverFish and mouse and mouse.idle > 0.25 then
        key, name, does = Thing(mouse.x, mouse.y)
        if key then x, above, below = mouse.x, mouse.y - 6, mouse.y + 14 end
    end
    local d = not key and S.edit and S.chosen and ns.Tank(t0).decor[S.chosen]
    if d then
        local p, spec = ns.sand.Pose(d), ns.decorBy[d.k]
        key, name, x, above, below = d, ns.Named(spec), p.x, p.y - spec.h - 3, p.y + 4
    end
    if not key then return false end
    if S.label.u ~= key or S.label.does ~= does then
        S.label.u, S.label.does = key, does
        S.label.text:SetText(does and name .. "|cffa9c4cc · " .. does .. "|r" or name)
        S.label.text:SetTextColor(ns.COLOR.text[1], ns.COLOR.text[2], ns.COLOR.text[3])
    end
    local wide = S.label.text:GetStringWidth() + 12
    S.label:SetSize(wide, S.label.high)
    S.label:ClearAllPoints()
    local lx = Clamp((x - view.x) * S.k - wide / 2, 2, max(2, view.w * S.k - wide - 2))
    local ly = (above - view.y) * S.k - S.label.high
    if ly < 2 then ly = (below - view.y) * S.k end
    S.label:SetPoint("TOPLEFT", water, "TOPLEFT", round(lx), -round(ly))
    S.label:Show()
    return true
end

local function UpdateLabel()
    if ThingLabel() then return end
    local f = (not ns.window.immersive and hoverFish) or (sel and ns.FishBy(sel))
    if not f or f.tank ~= t0 or S.edit or ns.window.photo then S.label:Hide(); return end
    local q, m, c = Body(f), Dim(f), ns.RANKS[ns.FishRank(f)]
    local dress = f.look or ns.Worn(f)
    if S.label.u ~= f.u or S.label.dress ~= dress then
        S.label.u, S.label.dress = f.u, dress
        local _, trait = ns.Trait(f)
        local skin = f.look and L(unpack(ns.LOOKS[f.look])) or ns.Worn(f) ~= "nat" and ns.SkinName(ns.Worn(f)) -- its colours are not the species' own
        S.label.text:SetText(ns.FishName(f) .. "|cffa9c4cc · " .. (ns.Species(f) and ns.Species(f) .. " · " or "") .. (skin and skin .. " · " or "") .. L(trait[2], trait[3]) .. "|r")
        S.label.text:SetTextColor(c[2], c[3], c[4])
    end
    local w = S.label.text:GetStringWidth() + 12
    S.label:SetSize(w, S.label.high)
    S.label:ClearAllPoints()
    local x = Clamp((q.x - view.x) * S.k - w / 2, 2, view.w * S.k - w - 2)
    local y = (q.y - view.y + m.down + 5) * S.k
    if y > view.h * S.k - S.label.high - 2 then y = (q.y - view.y - m.up - 10) * S.k - S.label.high end
    S.label:SetPoint("TOPLEFT", water, "TOPLEFT", round(x), -round(y))
    S.label:Show()
end

-- What Hemmelig.lua needs from in here
S.kit = { Put = Put, Fit = Fit, Body = Body, Dim = Dim, Part = Part, Burst = Burst, InX = InX, lay = lay, rays = rays,
    view = function() return view end, list = function() return list end, clock = function() return clock end }

---------------------------------------------------------------- every frame
S.cost, S.ticks = 0, 0
local function Update(_, elapsed)
    if PhotoPaused() then
        acc, due = 0, 0
        return
    end
    acc, due = acc + elapsed, due + elapsed
    if due < STEP then return end
    due = min(due - STEP, STEP) -- what is left over counts for the next one, or 60 pictures a second would give 24 here and not 30
    local dt = min(acc, 0.1)
    acc = 0
    local t = debugprofilestop and debugprofilestop() or 0
    clock = clock + dt
    if S.selTime then S.selTime = S.selTime - dt; if S.selTime <= 0 then S.Select(nil) end end
    UpdateLight(dt)
    UpdateMouse(dt)
    LateArrivals()
    Share()
    ChoosePairs()
    for i, f in ipairs(list) do Swim(f, shown[i], dt) end
    Apart(dt)
    ns.sand.Update(dt, mouse, press)
    UpdatePlants()
    UpdateDecor(dt)
    UpdateFood(dt)
    UpdatePearls(dt)
    UpdateGear(dt)
    UpdateSnails(dt)
    UpdateParts(dt)
    UpdateGiant(dt)
    ns.weather.Update(dt)
    ns.Eggs.Update(dt)
    ns.animals.Update(dt)
    UpdateLabel()
    if #list > 0 and random() < dt * 0.7 then local q = Body(list[random(#list)]); Part(q.x + q.dir * 8, q.y - 3, 0, -16, 7, nil, true) end
    S.algaeAt = (S.algaeAt or 0) - dt
    if S.algaeAt < 0 then S.algaeAt = 0.5; UpdateAlgae() end
    if debugprofilestop then S.cost, S.ticks = S.cost + debugprofilestop() - t, S.ticks + 1 end
end

function S.Create(parent, font)
    water = CreateFrame("Button", nil, parent)
    S.water = water
    water:SetClipsChildren(true)
    water:RegisterForClicks("LeftButtonUp")
    water:SetScript("OnMouseDown", function(_, b) if PhotoOptions() then return end; if b == "LeftButton" then Down() elseif b == "RightButton" and not S.edit then S.Tap(Point()) end end)
    water:SetScript("OnMouseUp", function(_, b) if not PhotoOptions() and b == "LeftButton" then Up() end end)
    water:EnableMouseWheel(true)
    water:SetScript("OnMouseWheel", function(_, d) ns.window.Zoom(d) end)
    water:SetScript("OnHide", function() if press and press.held then ns.sand.Drop(press.held) end; press, mouse = nil, nil; ns.sand.Sleep() end)
    water:SetScript("OnUpdate", Update)
    S.back = ns.Tex(water, "Bag_soe.tga", "BACKGROUND", 0)
    S.back:SetAllPoints()
    lay.ground, lay.pearls, lay.gear, lay.parts = Layer(3), Layer(64), Layer(65), Layer(66)
    lay.light, lay.night, lay.top, lay.algae, lay.glass, lay.signs = Layer(68), Layer(69), Layer(70), Layer(72), Layer(74), Layer(76)
    lay.snails = Layer(67) -- inside the glass: light, night, algae and the shine of the pane all fall on them
    S.shine = {}
    for i = 1, 3 do
        local g = lay.glass:CreateTexture(nil, "BACKGROUND")
        g:SetColorTexture(1, 1, 1, 1)
        g:SetGradient("VERTICAL", CreateColor(0.8, 0.95, 1, 0.02), CreateColor(0.9, 1, 1, 0.13))
        S.shine[i] = g
    end
    S.net = {}
    for i = 1, 2 do
        local n = water:CreateTexture(nil, "BACKGROUND", nil, 2)
        n:SetTexture(ns.MEDIA .. "Lysnet.tga", "REPEAT", "CLAMP", "NEAREST")
        n:SetBlendMode("ADD")
        S.net[i] = n
    end
    S.surface = lay.light:CreateTexture(nil, "ARTWORK", nil, 3)
    S.surface:SetTexture(ns.MEDIA .. "Overflade.tga", "REPEAT", "CLAMP", "NEAREST")
    for i = 1, 6 do
        local r = lay.light:CreateTexture(nil, "ARTWORK")
        r:SetTexture(ns.MEDIA .. "Straale.tga", "CLAMP", "CLAMP", "NEAREST")
        r:SetBlendMode("ADD")
        rays[i] = r
    end
    S.nightTex = lay.night:CreateTexture(nil, "ARTWORK")
    S.nightTex:SetAllPoints()
    S.nightTex:SetColorTexture(1, 1, 1, 1)
    S.nightTex:SetGradient("VERTICAL", CreateColor(0.01, 0.03, 0.14, 0.46), CreateColor(0.04, 0.09, 0.28, 0.24))
    S.nightTex:Hide()
    for i = 1, 90 do local p = ns.Art(lay.parts, "prik", "ARTWORK"); p.life = 0; p:Hide(); parts[i] = p end
    for i = 1, 25 do local p = ns.Art(lay.pearls, "foder", "ARTWORK", 3); p:Hide(); pellets[i] = p end
    S.sponge = ns.Art(lay.signs, "svamp", "ARTWORK", 3)
    S.sponge:Hide()
    S.pick = lay.signs:CreateTexture(nil, "ARTWORK", nil, 1)
    S.pick:SetColorTexture(1, 1, 1, 0.22)
    S.pick:Hide()
    S.label = CreateFrame("Frame", nil, water)
    S.label:SetFrameLevel(water:GetFrameLevel() + 78)
    local bg = S.label:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.02, 0.09, 0.11, 0.78)
    S.label.text = font(S.label)
    S.label.text:SetPoint("CENTER")
    S.label:Hide()
    dark = Darkness()
end

ns.On("fish", function()
    if not water then return end
    if PhotoPaused() then photoFishDirty = true else DrawFish() end
end)
ns.On("grown", function(f)
    if PhotoPaused() then
        if f.tank == t0 then photoFishDirty = true end
    else
        dims[f] = nil
        if water and f.tank == t0 then DrawFish(); Body(f).heart = 3 end
    end
    ns.Say(L("%s er vokset!", "%s has grown!"):format(ns.FishName(f)))
end)
ns.On("friends", function(f, g) if water and f.tank == t0 then Body(f).act, Body(g).act = { k = "pal", t = 9, o = g }, nil end end)
ns.On("decor", function(wakeSupported)
    if not water then return end
    if PhotoPaused() then
        photoDecorDirty = wakeSupported and "supports" or photoDecorDirty or true
    else
        S.chosen = nil
        DrawDecor(wakeSupported)
    end
end)
ns.On("size", function() S.Draw() end)
-- Snails that can be seen eat when they get there
function ns.Crawling(t) return t == t0 and not ns.guest and not PhotoPaused() and water ~= nil and water:IsVisible() end
ns.On("scrape", function(t, band) if t == t0 then magnet.t, magnet.band = 0, band end end)
ns.On("feeder", function(t) if t == t0 and water and water:IsVisible() then for _ = 1, 5 do Part(view.r - 36 + random() * 8, view.y + 14, (random() - 0.5) * 22, 9 + random() * 8, 3, { 0.88, 0.6, 0.29 }) end end end)
ns.On("crab", function(t) if t == t0 and water and water:IsVisible() then Part(crab.x, 162, 0, -14, 0.8, { 1, 0.94, 0.96 }) end end)
function S.Arrive(f)
    if not water or f.tank ~= t0 then return end
    if PhotoPaused() then photoFishDirty = true; return end
    DrawFish()
    if water:IsVisible() then Newcomer(f) end
end
function S.Debug() return list, body, pellets, shown end
