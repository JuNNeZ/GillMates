-- Collection display with temporary swimming and feeding interactions.
local _, ns = ...
local L, C = ns.L, ns.COLOR
local min, max, floor, sin, sqrt, abs = math.min, math.max, math.floor, math.sin, math.sqrt, math.abs
local M = {}
ns.mega = M
local frame, tank, panel, swimmers, selected, groups, individuals, previous
local width, height, bottom, clock, pending
local schools, cells, active, cellColumns, cellRows, reachX, reachY
local CELL_SIZE, SCHOOL_LIMIT = 90, 8
local FOOD_LIFE = 12
local pellets, food = {}, nil
local largeFish
local followID, followIndex, highlightUntil
local habitatArt = {}
local decorPositions, critters, tracks, smudges = {}, {}, {}, {}
local settings, placing, zoom, cameraX, cameraY, requested
local arrival, decorScale, decorTick, viewX, viewY
local population, archiveTotal, desiredCount, snapshot, snapshotIndex, currentDay, RefreshStatus
local temporaryLiving, steeringStep, avoidStep, lightEffects, spritePreview
local MAX_ARCHIVE, MAX_SNAPSHOT = 500, 350
local MAX_VIEWS = 8
local ripples, rays, shadows = {}, {}, {}
local splash, nextSplash
local bubbles, sand, friends = {}, {}, {}
local dusk, dark, skyTime, flow, nightActive = false, 0, 0, 0, false
local AMBUSH = { lur = true, hule = true }
local NIGHT = { nat = true, hule = true }
local HABITATS = {
    surface = { 0.06, 0.94, 0.06, 0.34 },
    open = { 0.09, 0.91, 0.25, 0.66 },
    plants = { 0.19, 0.81, 0.63, 0.92, spread = 0.13 },
    rocks = { 0.34, 0.70, 0.72, 0.98, spread = 0.12 },
    bottom = { 0.02, 0.98, 0.74, 1 },
}
local HABITAT = {
    top = "surface", stime = "open", jag = "open", plante = "plants",
    hule = "rocks", sten = "rocks", revir = "rocks", nat = "rocks", bund = "bottom", klo = "bottom",
}
local DECOR = {
    { "p_tang", 0.19, 2 }, { "p_rodLav", 0.225, 2 },
    { "p_rod", 0.81, 2 }, { "p_tangLav", 0.777, 2 },
    { "d_sten", 0.34, -9 }, { "d_sten", 0.70, 2 },
    { "d_sten", 0.31, 2 }, { "d_sten", 0.37, 2 }, { "d_vrag", 0.53, 2 },
}
local FEED_DEPTH = { top = "surface", bund = "bottom", klo = "bottom" }

local function InArchive()
    return population.archive and not temporaryLiving and not spritePreview
end

local function SavedViews()
    if not ns.db.megaViews then ns.db.megaViews = {} end
    return ns.db.megaViews
end

local function AssignCatchShares(entries, seats, total)
    local remaining = seats
    for _, entry in ipairs(entries) do
        local weighted = entry.n * seats
        entry.slots = floor(weighted / total)
        entry.remainder = weighted % total
        remaining = remaining - entry.slots
    end
    -- Give the unfilled seats to the largest remainders. Identical counts use a stable species order.
    table.sort(entries, function(a, b)
        if a.remainder ~= b.remainder then return a.remainder > b.remainder end
        return a.id < b.id
    end)
    for i = 1, remaining do entries[i].slots = entries[i].slots + 1 end
end

local function ArchiveStock(live, total)
    if total == 0 then return end
    desiredCount = max(1, floor(total * population.percent / 100 + 0.5))
    local limit = min(population.limit, desiredCount)
    local candidates = {}
    for _, g in ipairs(groups) do
        if g.caught > 0 then candidates[#candidates + 1] = { id = g.id, n = g.caught, group = g } end
    end
    AssignCatchShares(candidates, limit, total)
    for _, candidate in ipairs(candidates) do
        local g = candidate.group
        if candidate.slots > 0 then
            AssignCatchShares(g.variants, candidate.slots, g.caught)
            for _, variant in ipairs(g.variants) do
                local owned = live[variant.id]
                for i = 1, variant.slots do
                    local living = owned and owned[i]
                    local fish = living or { id = variant.id, u = -(variant.id * 1000 + i), sk = "nat", lv = 6, st = 3 }
                    individuals[#individuals + 1] = { id = fish.id, fish = fish, group = g, archived = not living }
                end
            end
        end
    end
end

-- A weighed trophy belongs with the species it is drawn as: Yellowtail with Yellowtail, Salmon with Salmon
local function Kin(id)
    local spec = ns.species[id]
    local look = spec and spec.trophy and ns.looks["n" .. id]
    local drawn = look and look.kin and tonumber(look.kin:match("%d+"))
    if drawn and ns.species[drawn] then return drawn end
    return spec and (ns.species[spec.kin] and spec.kin or id)
end

local function Collect()
    groups, individuals = {}, {}
    archiveTotal, desiredCount = 0, 0
    local byID, live, archive = {}, {}, InArchive()
    local function Group(id)
        local g = byID[id]
        if not g then
            g = { id = id, names = {}, count = 0, caught = 0, best = 0, F = 0, S = 0, pond = 0 }
            byID[id], groups[#groups + 1] = g, g
        end
        return g
    end
    if spritePreview then
        local ids = {}
        for id, s in pairs(ns.species) do if s.kin == id and not s.mystery then ids[#ids + 1] = id end end
        table.sort(ids)
        for i, id in ipairs(ids) do
            local g = Group(id)
            g.names[1], g.caught, g.shown = ns.species[id].name:lower(), ns.Caught(id), 1
            g.best, g.zone = ns.Best(id)
            local entry = { id = id, fish = { id = id, u = -i, sk = "nat", lv = 6, st = 4 }, group = g }
            g.first, individuals[i] = entry, entry
        end
        return
    end
    for _, f in ipairs(ns.db.fish) do
        if ns.species[f.id] then
            local g = Group(Kin(f.id))
            g.count = g.count + 1
            local place = (f.tank == "F" or f.tank == "S") and f.tank or "pond"
            g[place] = g[place] + 1
            if not live[f.id] then live[f.id] = {} end
            live[f.id][#live[f.id] + 1] = f
            if not archive and not snapshot then
                individuals[#individuals + 1] = { id = f.id, fish = f }
            end
        end
    end
    if snapshot then
        for i, item in ipairs(snapshot.fish) do
            if ns.species[item.id] and ns.skinBy[item.sk] then
                local group = Group(Kin(item.id))
                individuals[#individuals + 1] = {
                    id = item.id, fish = { id = item.id, u = -i, sk = item.sk, look = item.look, st = item.stage, lv = 6 },
                    group = group, archived = true, still = item,
                }
            end
        end
    end
    for id, spec in pairs(ns.species) do
        local n = ns.Caught(id)
        archiveTotal = archiveTotal + n
        local kin = Kin(id)
        local g = byID[kin] or (n > 0 and archive and Group(kin))
        if g then
            g.names[#g.names + 1] = spec.name:lower()
            g.caught = g.caught + n
            if archive and n > 0 then
                g.variants = g.variants or {}
                g.variants[#g.variants + 1] = { id = id, n = n }
            end
            local best, zone = ns.Best(id)
            if best > g.best then g.best, g.zone = best, zone end
        end
    end
    if archive and not snapshot then ArchiveStock(live, archiveTotal) end
    for _, entry in ipairs(individuals) do
        local g = entry.group or byID[Kin(entry.id)]
        entry.group = g
        g.first = g.first or entry
        g.shown = (g.shown or 0) + 1
    end
end

-- The full-screen controls already use the aquarium frame's scale.
local function Text(parent, size, color) return ns.Text(parent, size, color, nil, true) end
local function Button(parent) return ns.Button(parent, nil, true) end
local function Translate(set, da, en)
    local function Update() set(L(da, en)) end
    frame.translations[#frame.translations + 1] = Update
    Update()
end

local function Label(text, da, en)
    Translate(function(value) text:SetText(value) end, da, en)
end

local function ButtonLabel(button, da, en, click, tip, fit)
    Translate(function(value)
        local width = button.Set(value, click, { tip = tip and L(tip[1], tip[2]) })
        if fit then button:SetWidth(width) end
    end, da, en)
end

local function CatchShare(group)
    local share = ("%.1f"):format(100 * group.caught / max(1, archiveTotal))
    if ns.Lang() == "da" then share = share:gsub("%.", ",") end
    return share
end
local function UpdateFollow()
    if followIndex then
        local f = swimmers[followIndex].sprite
        frame.marker:ClearAllPoints()
        frame.marker:SetPoint("TOP", f, "TOP", 0, -2)
        frame.marker:Show()
    else
        frame.marker:Hide()
    end
    frame.follow:SetShown(followIndex ~= nil)
end

local function Details()
    panel.name:SetText(selected and ns.species[(selected.group or selected).id].name or L("Vælg en fisk", "Choose a fish"))
    if not selected then
        panel.facts:SetText(#individuals == 0 and L("Der er ingen levende fisk endnu.", "There are no living fish yet.")
            or L("Klik på en fisk for at se din fangst og hvor den bor.", "Click a fish to see your catch and where it lives."))
        panel.fish:Hide()
        return
    end
    local g, f = selected.group or selected, selected.fish
    local best, zone = g.best, g.zone
    local info = {
        L("Fanget i alt: %s", "Total caught: %s"):format(ns.Num(g.caught)),
        L("Levende: %s", "Living: %s"):format(ns.Num(g.count)),
        L("Ferskvand: %d · Saltvand: %d · Reserve: %d", "Fresh: %d · Salt: %d · Reserve: %d"):format(g.F, g.S, g.pond),
        best > 0 and L("Rekord: %s", "Record: %s"):format(ns.Weight(best)) or L("Ingen registreret vægt", "No recorded weight"),
    }
    if InArchive() and not snapshot then
        info[#info + 1] = L("Her: %s fisk · %s %% af loggen", "Here: %s fish · %s%% of the log")
            :format(ns.Num(g.shown or 0), CatchShare(g))
    elseif best > 0 and zone and zone ~= "?" then
        info[#info + 1] = zone
    end
    if selected.still then info[#info + 1] = L("Fisk fra et gemt ugeblik", "Fish in a saved weekly view")
    elseif selected.archived then info[#info + 1] = L("Fangst fra loggen · vist som eksempel", "Logged catch shown as a representative fish")
    elseif f then info[#info + 1] = ns.FishName(f) .. " · " .. ns.SkinName(ns.Worn(f)) end
    panel.facts:SetText(table.concat(info, "\n"))
    panel.fish:Show()
    panel.follow:SetShown(f ~= nil and not snapshot)
    if not f then
        ns.Portrait(panel.fish, g.id, ns.Style(g.id, "nat"), panel.pic, nil, 3)
        return
    end
    local style = selected.still and selected.still.natural and ns.Style(f.id, "nat") or ns.FishStyle(f)
    ns.Portrait(panel.fish, f.id, style, panel.pic, nil, 3)
    local following = followID == f.u
    panel.follow.Set(following and L("Stop med at følge", "Stop following")
        or L("Følg denne fisk", "Follow this fish"), panel.toggleFollow, { lit = following })
end

local function Fraction(n) return n - floor(n) end

local function DecorX(i)
    if i == 2 then return decorPositions[1] + 0.035 end
    if i == 4 then return decorPositions[3] - 0.033 end
    if i == 7 then return decorPositions[5] - 0.03 end
    if i == 8 then return decorPositions[5] + 0.03 end
    return decorPositions[i]
end

local function HabitatCenter(h, side)
    if h == HABITATS.plants then return DecorX(side == 1 and 1 or 3) end
    return DecorX(side == 1 and 5 or 6)
end

local function HabitatPoint(q, x, y)
    local h = NIGHT[q.way] and nightActive and HABITATS.open or q.habitat
    if h then
        if h.spread then
            x = ns.Clamp(HabitatCenter(h, q.habitatSide) + (x * 2 - 1) * h.spread, 0, 1)
        else
            x = h[1] + x * (h[2] - h[1])
        end
        y = h[3] + y * (h[4] - h[3])
    end
    return q.rx + x * (width - 2 * q.rx), q.ry + y * (bottom - 2 * q.ry)
end

local function Waypoint(q)
    q.turn = q.turn + 1
    local x = Fraction(sin(q.seed * 1.87 + q.turn * 8.19) * 43758.54)
    local y = Fraction(sin(q.seed * 3.17 + q.turn * 4.93) * 26741.37)
    q.tx, q.ty = HabitatPoint(q, x, y)
    if q.habitat == HABITATS.rocks and q.turn % 4 == 0 then
        local arch = DecorX(5) * width
        local side = q.x > arch and -1 or 1
        q.tx = ns.Clamp(arch + side * (88 + q.rx), q.rx, width - q.rx)
        q.ty = max(q.ry, bottom - q.ry - 24)
    end
    q.goalUntil = clock + 7 + q.seed % 7
end

local function SchoolSpot(q)
    local s = q.school
    local spacing = 1 - s.feed * 0.28
    local along = q.along * spacing * (1 + s.narrow * 0.32)
    local across = q.across * spacing * (1.08 - s.narrow * 0.63)
    local lag = q.turnLag
    local hx, hy = s.hx + (s.tailX - s.hx) * lag, s.hy + (s.tailY - s.hy) * lag
    local x = s.x + hx * along - hy * across
    local y = s.y + hy * along + hx * across
    if s.split > 0 then
        local lane = s.offset + (q.across < 0 and -1 or 1) * s.clearance
        local cross = (x - s.x) * s.nx + (y - s.y) * s.ny
        local shift = (lane - cross + q.across * 0.35) * s.split
        x, y = x + s.nx * shift, y + s.ny * shift
    end
    return ns.Clamp(x, q.rx, width - q.rx), ns.Clamp(y, q.ry, bottom - q.ry)
end

local function CoversPointer(region, cx, cy)
    if not region:IsShown() then return false end
    local left, top = region:GetLeft(), region:GetTop()
    if not left or not top then return false end
    local scale = region:GetEffectiveScale()
    local x, y = cx / scale - left, top - cy / scale
    return x >= 0 and y >= 0 and x <= region:GetWidth() and y <= region:GetHeight()
end

local function WaterCursor()
    local cx, cy = GetCursorPosition()
    local left, top = tank:GetLeft(), tank:GetTop()
    if not left or not top then return end
    local scale = tank:GetEffectiveScale()
    local x, y = cx / scale - left, top - cy / scale
    if x < 0 or x > width or y < 0 or y > bottom or not CoversPointer(frame.viewport, cx, cy) then return end
    if CoversPointer(panel, cx, cy) or CoversPointer(frame.edit, cx, cy) or CoversPointer(frame.controls, cx, cy)
        or CoversPointer(frame.speciesPanel, cx, cy) or CoversPointer(frame.speciesButton, cx, cy) then return end
    return x, y
end

local function ReactToCursor(q, x, y, mx, my, dt)
    local ox, oy = 0, 0
    if mx then
        local dx, dy = mx - x, my - y
        local distance = sqrt(dx * dx + dy * dy)
        if q.reaction == "nysgerrig" and distance > 38 and distance < 165 then
            local pull = min(52, distance - 38) * min(1, (165 - distance) / 55) / distance
            ox, oy = dx * pull, dy * pull
        elseif q.reaction == "sky" and distance < 112 then
            local s = q.school
            local spread = 1 - distance / 112
            if distance < 1 then
                local side = q.index % 2 == 0 and 1 or -1
                dx, dy, distance = s.hy * side, -s.hx * side, 1
            end
            ox = ((x - s.x) * 0.32 - dx / distance * 28) * spread
            oy = ((y - s.y) * 0.32 - dy / distance * 28) * spread
        end
    end
    local blend = min(1, dt * 2)
    local attention = 1 - q.school.feed
    q.cursorX = q.cursorX + (ox * attention - q.cursorX) * blend
    q.cursorY = q.cursorY + (oy * attention - q.cursorY) * blend
    return ns.Clamp(x + q.cursorX, q.rx, width - q.rx), ns.Clamp(y + q.cursorY, q.ry, bottom - q.ry)
end

local function ClearFood()
    food = nil
    for _, p in ipairs(pellets) do p:Hide() end
end

local function PlacePellet(p)
    local x, y = ns.Round(p.x), ns.Round(p.y)
    if x == p.drawX and y == p.drawY then return end
    p.drawX, p.drawY = x, y
    p:SetPoint("CENTER", tank, "TOPLEFT", x, -y)
end

local function DropFood(x, y)
    food = { x = x, y = y, age = 0, suspended = true }
    splash, nextSplash = { x = x, untilTime = clock + 2.2 }, clock + 9 -- the food breaks the surface
    for i, p in ipairs(pellets) do
        p.x = ns.Clamp(x + (i - 4.5) * 13, 4, width - 4)
        p.y = ns.Clamp(y + (i % 3 - 1) * 14, 4, bottom - (i > 5 and 24 or 4))
        p.sink = i > 5 and max(10, (bottom - 24 - p.y) / (6 + (i - 6) * 0.45)) or (i <= 2 and 3 or 8)
        p:SetAlpha(1)
        PlacePellet(p)
        p:Show()
    end
end

local function UpdateFood(dt)
    food.age = food.age + dt
    if food.age >= FOOD_LIFE then ClearFood(); return end
    food.y = min(bottom - 4, food.y + dt * 7)
    food.x = ns.Clamp(food.x + flow * dt * 0.42, 4, width - 4)
    local visible = false
    food.suspended, food.surface, food.sunk = false, nil, nil
    for i, p in ipairs(pellets) do
        if p:IsShown() then
            p.y = min(bottom - (i > 5 and 24 or 4), p.y + dt * p.sink)
            p.x = ns.Clamp(p.x + flow * dt * (i > 5 and 0.24 or 0.5), 4, width - 4)
            if i <= 5 then
                food.suspended = true
                if i <= 2 and (not food.surface or p.y < food.surface.y) then food.surface = p end
            elseif not food.sunk or p.y > food.sunk.y then
                food.sunk = p
            end
            p:SetAlpha(min(1, FOOD_LIFE - food.age))
            PlacePellet(p)
            visible = true
        end
    end
    if not visible then ClearFood() end
end

local function FoodSteer(q, vx, vy, radius, speed, reach)
    if not food or food.age < (q.shy and 2.4 or 0) then return vx, vy, 0 end
    local x, y = food.x, food.y
    if q.diet == "bottom" then
        if not food.sunk or food.age < 2.6 then return vx, vy, 0 end
        local side = q.x <= food.sunk.x and 1 or -1
        x = food.sunk.x - side * min(q.mouth * 0.82, 45)
        y = min(max(food.sunk.y - q.hitOffset, bottom * 0.82), bottom - q.ry)
    elseif not food.suspended then
        return vx, vy, 0
    elseif q.diet == "surface" then
        if food.surface then
            x, y = food.surface.x, max(q.ry, food.surface.y)
            speed = speed * 1.25
        elseif not q.shy then
            return vx, vy, 0
        end
    end
    local dx, dy = x - q.x, y - q.y
    local distance = sqrt(dx * dx + dy * dy)
    local pull = ns.Clamp((radius - distance) / 115, 0, 1) * min(1, (FOOD_LIFE - food.age) * 0.65)
    local d = max(reach, distance)
    return vx + (dx / d * speed - vx) * pull, vy + (dy / d * speed * 0.86 - vy) * pull, pull
end

local function Bite(q)
    if food.age < (q.shy and 2.4 or 0.4) or clock < q.biteUntil or abs(q.x - food.x) > q.hitX + 58
        or (q.diet ~= "bottom" and abs(q.y - food.y) > 46) then return end
    local mouth = q.x + q.sprite.dir * q.mouth
    for i, p in ipairs(pellets) do
        local edible = q.diet == "bottom" and i > 5 and p.y >= bottom * 0.78 and food.age >= 2.6
            or q.diet ~= "bottom" and i <= 5 and (q.diet ~= "surface" or i <= 2 or (q.shy and not food.surface))
        if edible and p:IsShown() and abs(mouth - p.x) <= 11 and abs(q.y + q.hitOffset - p.y) <= (i > 5 and max(11, q.ry - 22) or 11) then
            p:Hide()
            q.biteUntil = clock + 0.38
            return
        end
    end
end

-- Compare the projected paths in fish-sized coordinates. Keep the chosen lanes through the pass.
local function SplitSchool(s, dt)
    local threat, best
    for _, o in ipairs(largeFish) do
        if o.school ~= s and o.hitX >= s.hitX * 1.55 and o.hitY >= s.hitY then
            local rx, ry = o.hitX + s.hitX + 35, o.hitY + s.hitY + 22
            local dx, dy, dvx, dvy = o.x - s.x, o.y - s.y, o.vx - s.vx, o.vy - s.vy
            if abs(dx) < rx + abs(dvx) * 2.4 and abs(dy) < ry + abs(dvy) * 2.4 then
                local x, y, vx, vy = dx / rx, dy / ry, dvx / rx, dvy / ry
                local t = ns.Clamp(-(x * vx + y * vy) / max(0.001, vx * vx + vy * vy), 0, 2.4)
                local d = (x + vx * t) ^ 2 + (y + vy * t) ^ 2
                if d < 1 and (o == s.obstacle or not best or d < best) then
                    threat, best = o, d
                    if o == s.obstacle then break end
                end
            end
        end
    end
    if threat then
        if s.obstacle ~= threat then
            s.nx, s.ny = -s.hy, s.hx
            s.clearance = abs(s.nx) * threat.hitX + abs(s.ny) * threat.hitY + s.hitY + 14
        end
        local offset = (threat.x - s.x) * s.nx + (threat.y - s.y) * s.ny
        s.offset = ns.Clamp(offset, -s.clearance * 0.75, s.clearance * 0.75)
        s.obstacle, s.splitUntil = threat, clock + 0.45
    end
    local passing = s.obstacle and clock < s.splitUntil
    s.split = s.split + ((passing and 1 or 0) - s.split) * min(1, dt * (passing and 3 or 1.2))
    if not passing and s.split < 0.01 then s.split, s.obstacle = 0, nil end
end

local function SteerSchools(dt)
    local a = min(1, dt * 0.9)
    for _, s in ipairs(schools) do
        local dx, dy = s.tx - s.x, s.ty - s.y
        if dx * dx + dy * dy < 35 * 35 or clock >= s.goalUntil then
            Waypoint(s)
            dx, dy = s.tx - s.x, s.ty - s.y
        end
        local d = max(1, sqrt(dx * dx + dy * dy))
        local vx, vy = dx / d * s.speed, dy / d * s.speed * 0.68
        local pull
        vx, vy, pull = FoodSteer(s, vx, vy, 345, 43, 44)
        s.feed = s.feed + (pull - s.feed) * a
        s.vx = s.vx + (vx - s.vx) * a
        s.vy = s.vy + (vy - s.vy) * a
        s.x = ns.Clamp(s.x + s.vx * dt, s.rx, width - s.rx)
        s.y = ns.Clamp(s.y + s.vy * dt, s.ry, bottom - s.ry)
        local speed = sqrt(s.vx * s.vx + s.vy * s.vy)
        if speed > 2 then s.hx, s.hy = s.vx / speed, s.vy / speed end
        local x = s.x / width
        local plants = max(0, 1 - min(abs(x - DecorX(1)), abs(x - DecorX(3))) / 0.12)
        local cover = plants * ns.Clamp((s.y / bottom - 0.48) / 0.23, 0, 1)
        s.narrow = s.narrow + (cover - s.narrow) * min(1, dt * 2)
        s.tailX = s.tailX + (s.hx - s.tailX) * min(1, dt * 1.3)
        s.tailY = s.tailY + (s.hy - s.tailY) * min(1, dt * 1.3)
        SplitSchool(s, dt)
    end
end

-- Neighbors come from nearby bins. All steering sees the same positions and velocities.
local function IndexFish()
    for _, bucket in ipairs(active) do bucket.n = 0 end
    for i = #active, 1, -1 do active[i] = nil end
    for i = 1, #individuals do
        local q = swimmers[i]
        local x, y = floor(q.x / CELL_SIZE), floor(q.y / CELL_SIZE)
        local key = y * cellColumns + x + 1
        local bucket = cells[key]
        if not bucket then bucket = { n = 0 }; cells[key] = bucket end
        if bucket.n == 0 then active[#active + 1] = bucket end
        bucket.n = bucket.n + 1
        bucket[bucket.n] = q
    end
end

local function Avoid(q, vx, vy)
    local ax, ay = 0, 0
    local qx, qy, index = q.x, q.y, q.index
    local wide, high = q.hitX * 0.78 + 7, q.hitY * 0.85 + 6
    local rangeX, rangeY = q.hitX + reachX + 115, q.hitY + reachY + 90
    local left, right = max(0, floor((qx - rangeX) / CELL_SIZE)), min(cellColumns - 1, floor((qx + rangeX) / CELL_SIZE))
    for cy = max(0, floor((qy - rangeY) / CELL_SIZE)), min(cellRows - 1, floor((qy + rangeY) / CELL_SIZE)) do
        for cx = left, right do
            local bucket = cells[cy * cellColumns + cx + 1]
            for i = 1, bucket and bucket.n or 0 do
                local o = bucket[i]
                -- Most neighbors are far above or below, so the height is tested first. Plain comparisons are
                -- used because this runs for every pair of fish.
                local dy, ry = o.y - qy, high + o.hitY * 0.85
                local dvy = o.vy - vy
                local gap = ry + (dvy < 0 and -dvy or dvy) * 0.85
                if dy < gap and dy > -gap and o ~= q then
                    local dx, rx = o.x - qx, wide + o.hitX * 0.78
                    local dvx = o.vx - vx
                    gap = rx + (dvx < 0 and -dvx or dvx) * 0.85
                    if dx < gap and dx > -gap then
                        local nx, ny = dx / rx, dy / ry
                        local ux, uy = dvx / rx, dvy / ry
                        local speed = ux * ux + uy * uy
                        local ahead = -(nx * ux + ny * uy) / (speed > 0.001 and speed or 0.001)
                        if ahead < 0 then ahead = 0 elseif ahead > 0.85 then ahead = 0.85 end
                        local fx, fy = nx + ux * ahead, ny + uy * ahead
                        local d = fx * fx + fy * fy
                        if d < 1 then
                            local pressure = (1 - d) * 23
                            local side = dy > 0 and -1 or 1
                            if dy < 3 and dy > -3 then
                                if vx * o.vx < 0 then side = vx >= 0 and 1 or -1
                                else side = index < o.index and 1 or -1 end
                            end
                            ax = ax - (nx < -1 and -1 or nx > 1 and 1 or nx) * pressure * 0.68
                            ay = ay + side * pressure
                        end
                    end
                end
            end
        end
    end
    return ns.Clamp(ax, -24, 24), ns.Clamp(ay, -29, 29)
end

local function Place(q)
    local x, y = ns.Round(q.x - q.rx), ns.Round(q.y - q.ry)
    if x == q.px and y == q.py then return end
    q.px, q.py = x, y
    q.sprite:SetPoint("TOPLEFT", tank, "TOPLEFT", x, -y)
end

local function SandPuff(q)
    if lightEffects then return end
    local n = 0
    for i, p in ipairs(sand) do
        if not p:IsShown() then
            p.x = q.x + q.sprite.dir * q.mouth + i % 5 * 4 - 8
            p.y = min(bottom + 2, q.y + q.hitY * 0.6)
            p.age = 0.75 + i % 4 * 0.16
            p:SetAlpha(0)
            PlacePellet(p)
            p:Show()
            n = n + 1
            if n == 4 then return end
        end
    end
end

local function Now() return GetServerTime and GetServerTime() or time() end

local function DrawDecor(dt)
    local ease = min(1, dt * 2.4)
    for i, x in pairs(decorPositions) do
        local target = (snapshot and snapshot.positions or settings.positions)[i] or DECOR[i][2]
        decorPositions[i] = x + (target - x) * ease
    end
    local decor = snapshot or settings
    local trimmed, cleaned = decor.trim, decor.wipe
    local when = snapshot and snapshot.time or decorTick
    local trim = trimmed and ns.Clamp(1 - (when - trimmed) / 86400, 0, 1) or 0
    for i, art in ipairs(habitatArt) do
        local spec = DECOR[i]
        local x = ns.Round(DecorX(i) * width)
        local h = ns.Round(art.h * decorScale * (i <= 4 and 1 - trim * 0.32 or 1))
        if x ~= art.lastX or h ~= art.lastH then
            art.lastX, art.lastH = x, h
            art:SetSize(art.w * decorScale, h)
            art:ClearAllPoints()
            art:SetPoint("BOTTOM", tank, "TOPLEFT", x, -bottom - spec[3] * decorScale)
        end
    end
    if not lightEffects then
        local growth = cleaned and ns.Clamp((when - cleaned) / 43200, 0, 1) or 1
        for _, spot in ipairs(smudges) do spot:SetAlpha(0.38 * growth) end
    end
end

local function DrawCritters(dt)
    for i, p in ipairs(critters) do
        local snail = i <= 2
        local t = clock * (snail and 0.11 or 0.34) + i * 1.7
        local home = DecorX(i == 3 and 5 or 9)
        p.x = width * (snail and (i == 1 and 0.045 or 0.953) or home) + sin(t) * (snail and 16 or 53)
        p.y = snail and bottom * (0.58 + 0.18 * sin(t * 0.68)) or bottom + 7 + sin(t * 2) * 4
        local art = (snail and "s_guld" or "u_krebs") .. (floor(clock * (snail and 1.4 or 5)) % 2 + 1)
        if p.art ~= art then ns.SetArt(p, art) end
        PlacePellet(p)
        if not snail and clock >= p.trackAt then
            p.trackAt = clock + 1.3
            local mark = tracks[p.trackIndex]
            p.trackIndex = p.trackIndex + 1
            if p.trackIndex > (i == 3 and 5 or 10) then p.trackIndex = i == 3 and 1 or 6 end
            mark.x, mark.y, mark.life = p.x, p.y + 7, 5
            PlacePellet(mark)
            mark:Show()
        end
    end
    for _, p in ipairs(tracks) do
        if p:IsShown() then
            p.life = p.life - dt
            if p.life <= 0 then p:Hide() else p:SetAlpha(min(0.6, p.life / 5)) end
        end
    end
end

local function DrawLightAndSplash()
    local night = 1 - dark * 0.9
    for i, t in ipairs(rays) do
        t:SetPoint("TOPLEFT", tank, "TOPLEFT", ns.Round(width * i / (#rays + 1) + sin(clock * 0.74 + i) * 24),
            -bottom - 12 - i % 3 * 17)
        t:SetAlpha((0.08 + 0.055 * sin(clock * 1.65 + i)) * night)
    end
    if clock >= nextSplash then
        local closest
        for i = 1, #individuals do
            local q = swimmers[i]
            if not closest or q.y < closest.y then closest = q end
        end
        if closest then splash = { x = closest.x, untilTime = clock + 2.2 } end
        nextSplash = clock + (lightEffects and 20 or 9) + floor(clock) % 6
    end
    for i, p in ipairs(ripples) do
        local age = splash and 2.2 - (splash.untilTime - clock) - (i - 1) * 0.28
        local show = age and age >= 0 and age < 1.6
        if show then
            p.x, p.y = splash.x, 12
            local size = floor(age * 19) + 2
            p:SetSize(size * 3, size)
            p:SetAlpha((1 - age / 1.6) * 0.72)
            PlacePellet(p)
        end
        p:SetShown(show and true or false)
    end
end

local function DrawWater(dt)
    DrawDecor(dt)
    flow = 9 * sin(clock * 0.39) + 4 * sin(clock * 0.92 + 1)
    if clock >= skyTime then
        local h, m = 12, 0
        if GetGameTime then h, m = GetGameTime() end
        local hour = h + (m or 0) / 60
        frame.night = max(ns.Clamp((hour - 18) / 3, 0, 1), ns.Clamp((7 - hour) / 3, 0, 1))
        skyTime = clock + 2
        decorTick = Now()
    end
    local target = dusk and 0.82 or frame.night
    dark = dark + (target - dark) * min(1, dt * 0.7)
    frame.shade:SetAlpha(dark * 0.48)
    if nightActive ~= (dark > 0.52) then
        nightActive = dark > 0.52
        for i = 1, #individuals do
            local q = swimmers[i]
            if NIGHT[q.way] then q.goalUntil = clock + q.seed % 4 end
        end
    end
    for i, art in ipairs(habitatArt) do
        if i <= 4 then
            local bend = ns.Round(flow * (0.50 + i * 0.06))
            if bend ~= art.bend then
                art:SetVertexOffset(1, bend, 0)
                art:SetVertexOffset(3, bend, 0)
                art.bend = bend
            end
        end
    end
    if lightEffects then return end
    DrawLightAndSplash()
    DrawCritters(dt)
    for i, p in ipairs(bubbles) do
        p.x = p.x + flow * dt * 0.75
        p.y = p.y - dt * (12 + i % 4 * 4)
        if p.y < 5 then
            p.x, p.y = width * (0.06 + Fraction(i * 0.618 + clock * 0.013) * 0.88), bottom
        end
        p:SetAlpha(min(0.52, p.y / 50))
        PlacePellet(p)
    end
    for _, p in ipairs(sand) do
        if p:IsShown() then
            p.age = p.age - dt
            if p.age <= 0 then p:Hide()
            else
                p.x, p.y = p.x + flow * dt * 0.52, p.y - dt * 9
                p:SetAlpha(min(0.65, p.age))
                PlacePellet(p)
            end
        end
    end
end

local function UpdateFriends(dt)
    for _, pair in ipairs(friends) do
        local a, b = pair.a, pair.b
        local dx, dy = a.x - b.x, a.y - b.y
        local canMeet = not food and (not a.school or a.school.split < 0.2) and (not b.school or b.school.split < 0.2)
        if pair.finish and (clock >= pair.finish or not canMeet or dx * dx + dy * dy > 305 ^ 2) then
            pair.finish, pair.ready = nil, clock + 16
            if pair.heart then pair.heart:Hide() end
        end
        if not pair.finish and canMeet and clock >= pair.ready and dx * dx + dy * dy < 190 ^ 2 then
            pair.finish = clock + 7
            local vx, vy = a.vx + b.vx, a.vy + b.vy
            local d = sqrt(vx * vx + vy * vy)
            pair.hx, pair.hy = d > 4 and vx / d or a.sprite.dir, d > 4 and vy / d or 0
            if not pair.heart then
                if not a.palHeart then
                    a.palHeart = ns.Art(a.sprite, "hjerte", "OVERLAY", 6)
                    a.palHeart:SetSize(14, 12)
                    a.palHeart:SetPoint("TOP", 0, -4)
                end
                pair.heart = a.palHeart
            end
            pair.heart:Show()
        elseif pair.finish and clock >= pair.finish - 5 then
            pair.heart:Hide()
        end
        local target = pair.finish and 1 or 0
        pair.weight = pair.weight + (target - pair.weight) * min(1, dt * 1.6)
        pair.x, pair.y = (a.x + b.x) * 0.5, (a.y + b.y) * 0.5
        if pair.finish then
            local mx = min(130, width * 0.2)
            local my = min(100, bottom * 0.2)
            if (pair.x < mx and pair.hx < 0) or (pair.x > width - mx and pair.hx > 0) then pair.hx = -pair.hx end
            if (pair.y < my and pair.hy < 0) or (pair.y > bottom - my and pair.hy > 0) then pair.hy = -pair.hy end
        end
    end
end

local function AmbientSteer(q, vx, vy)
    if food then return vx, vy end
    local pair = q.pair
    if pair and pair.weight > 0.01 then
        local side = pair.a == q and -1 or 1
        local gap = side * (pair.a.hitY + pair.b.hitY + 18) * 0.64
        local x, y = pair.x - pair.hy * gap, pair.y + pair.hx * gap
        local ax = pair.hx * 28 + ns.Clamp((x - q.x) * 0.6, -34, 34)
        local ay = pair.hy * 20 + ns.Clamp((y - q.y) * 0.6, -33, 33)
        return vx + (ax - vx) * pair.weight, vy + (ay - vy) * pair.weight
    end
    if q.school then return vx, vy end
    local phase = (clock + q.seed % 19) % 19
    local speed = NIGHT[q.way] and (0.72 + dark * 0.44) or (1 - dark * 0.35)
    if AMBUSH[q.way] then
        if phase < 3.2 then speed = speed * 0.13
        elseif phase < 4.7 then speed = speed * 1.8 end
    elseif (q.way == "bund" or q.way == "klo") and q.y > bottom * 0.78 and phase < 2.8 then
        if not q.digging then SandPuff(q) end
        q.digging = true
        return vx * 0.18, vy * 0.18
    end
    q.digging = false
    return vx * speed, vy * speed
end

local function Shelter(q, vx, vy)
    q.shelter = false
    if not (q.shy or q.curious) or q.school or food or q.pair and q.pair.finish then return vx, vy end
    local phase = (clock + q.seed % 27) % 27
    if q.y < bottom * 0.56 or (q.shy and phase > 5.2)
        or (q.curious and (phase < 5.5 or phase > 8.5)) then return vx, vy end
    local roots = DecorX(q.habitatSide == 1 and 1 or 3) * width
    local dx = roots - q.x
    if abs(dx) > 160 then return vx, vy end
    local peek = phase >= 3.5
    local tx = roots + (peek and (q.habitatSide == 1 and 38 or -38) or 0)
    local ty = bottom - q.ry - (peek and 34 or 16)
    q.shelter = q.shy and not peek and abs(dx) < 70
    return ns.Clamp((tx - q.x) * 0.62, -38, 38), ns.Clamp((ty - q.y) * 0.62, -34, 34)
end

local function Signal(q)
    if food or q.shelter or q.signalAt > clock or q.pair and q.pair.finish then return end
    q.signalAt = clock + 12 + q.seed % 9
    local rx, ry = q.hitX + reachX + 40, q.hitY + reachY + 9
    for cy = max(0, floor((q.y - ry) / CELL_SIZE)), min(cellRows - 1, floor((q.y + ry) / CELL_SIZE)) do
        for cx = max(0, floor((q.x - rx) / CELL_SIZE)), min(cellColumns - 1, floor((q.x + rx) / CELL_SIZE)) do
            local bucket = cells[cy * cellColumns + cx + 1]
            for i = 1, bucket and bucket.n or 0 do
                local o = bucket[i]
                local dx = o.x - q.x
                if o ~= q and q.kind == o.kind and not o.shelter and not (o.pair and o.pair.finish)
                    and o.signalUntil <= clock and abs(o.y - q.y) < q.hitY + o.hitY + 9
                    and abs(dx) > q.hitX + o.hitX - 4 and abs(dx) < q.hitX + o.hitX + 40 then
                    local untilTime = clock + (q.shy and 0.65 or q.curious and 1.4 or 1.05)
                    q.signalUntil, o.signalUntil = untilTime, untilTime
                    q.signalDir = dx > 0 and 1 or -1
                    o.signalDir = -q.signalDir
                    o.signalAt = clock + 16
                    return
                end
            end
        end
    end
end

local function ViewCamera(dt)
    local z = zoom and 2 or 1
    local q = zoom and followIndex and swimmers[followIndex]
    local x = q and ns.Clamp(q.x, width * 0.25, width * 0.75) or width * 0.5
    local y = q and ns.Clamp(q.y, height * 0.25, height * 0.75) or height * 0.5
    cameraX = cameraX + (x - cameraX) * min(1, dt * 4)
    cameraY = cameraY + (y - cameraY) * min(1, dt * 4)
    local left, top = ns.Round(width / (2 * z) - cameraX), ns.Round(cameraY - height / (2 * z))
    if left ~= viewX or top ~= viewY then
        viewX, viewY = left, top
        tank:SetPoint("TOPLEFT", frame.viewport, "TOPLEFT", left, top)
    end
end

local function ToggleZoom(on)
    zoom = on and followIndex ~= nil or false
    placing = nil
    frame.edit:Hide()
    tank:SetScale(zoom and 2 or 1)
    if not zoom then cameraX, cameraY = width * 0.5, height * 0.5 end
    ViewCamera(1)
    frame.zoom.Set(zoom and L("Hele akvariet", "Full aquarium") or L("Nærbillede", "Close-up"),
        function() ToggleZoom(not zoom) end, { lit = zoom })
end

local function StartArrival(index)
    local q = swimmers[index]
    local right = q.x > width * 0.5
    q.x = right and width - q.rx or q.rx
    q.vx, q.vy = right and -28 or 28, 0
    q.entryX = ns.Clamp(q.x + (right and -185 or 185), q.rx, width - q.rx)
    q.entryUntil = clock + 5.5
    if not q.entryMark then
        q.entryMark = ns.Art(q.sprite, "fx_star", "OVERLAY", 7)
        q.entryMark:SetSize(15, 21)
        q.entryMark:SetPoint("TOP", 0, -2)
    end
    q.entryMark:Show()
    Place(q)
    arrival = q
end

local function LocalMotion(q, vx, vy)
    local arch = abs(q.x - DecorX(5) * width)
    if arch < 104 and q.y > bottom * 0.77 and not food and not q.shelter then
        local influence = 1 - arch / 104
        local speed = 0.64 + q.seed % 7 * 0.10
        vx = vx * (1 + (speed - 1) * influence)
        vy = vy + (q.seed % 2 == 0 and -1 or 1) * 9 * influence
    end
    if splash and clock < splash.untilTime then
        local x = abs(q.x - splash.x)
        local y = q.y / bottom
        if x < 128 and y < 0.31 then
            vy = vy + (1 - x / 128) * (1 - y / 0.31) * 37 * ((splash.untilTime - clock) / 2.2)
        end
    end
    return vx, vy
end

local function FloorShadows()
    local i = 0
    for k = 1, #individuals do
        local q = swimmers[k]
        local gap = bottom - q.y
        if q.hitX >= 28 and gap < 175 then
            i = i + 1
            local p = shadows[i]
            local diameter = max(20, q.hitX - gap * 0.09)
            p:SetSize(diameter * 2, max(4, diameter * 0.32))
            p.x, p.y = q.x + 5, bottom + 19 + q.level
            p:SetAlpha((1 - gap / 175) * (0.32 - dark * 0.17))
            PlacePellet(p)
            p:Show()
            if i == #shadows then break end
        end
    end
    for j = i + 1, #shadows do shadows[j]:Hide() end
end

local function SetEffects(light)
    lightEffects = light == true
    for _, pool in ipairs({ rays, bubbles, critters, smudges }) do
        for _, p in ipairs(pool) do p:SetShown(not lightEffects) end
    end
    if lightEffects then
        splash = nil
        for _, pool in ipairs({ shadows, tracks, ripples, sand }) do
            for _, p in ipairs(pool) do p:Hide() end
        end
    end
end

local function Layer(q)
    local seed = q.school and q.school.seed or q.seed
    local depth = sin(clock * 0.19 + seed * 1.17) + q.y / bottom * 0.55
    local level = (q.shelter or depth < -0.22) and 2 or depth > 0.64 and 8 or 4
    if level ~= q.level then
        q.level = level
        q.sprite:SetFrameLevel(tank:GetFrameLevel() + level)
    end
end

local function ClearHighlights()
    if not highlightUntil then return end
    highlightUntil = nil
    for i = 1, #individuals do
        if swimmers[i].match then swimmers[i].match:Hide() end
    end
end

local function HighlightSpecies(matches)
    ClearHighlights()
    local count, first = 0, nil
    for i, entry in ipairs(individuals) do
        if matches[entry.group] then
            local q = swimmers[i]
            if not q.match then
                q.match = ns.Art(q.sprite, "fx_arcane", "OVERLAY", 7)
                q.match:SetSize(15, 15)
                q.match:SetPoint("TOP", 0, -2)
            end
            q.match:Show()
            count = count + 1
            first = first or entry
        end
    end
    if count > 0 then highlightUntil = clock + 8 end
    return count, first
end

local function OpenSpecies(entry)
    frame.search:ClearFocus()
    selected = entry
    panel:Show()
    Details()
end

local function RefreshSpecies()
    local overview = frame.speciesPanel
    if not overview:IsShown() or overview.comparing then return end
    local shownGroups, rows = {}, {}
    for _, g in ipairs(groups) do
        if g.first or (InArchive() and not snapshot and g.caught > 0) then
            shownGroups[#shownGroups + 1] = g
        end
    end
    table.sort(shownGroups, function(a, b)
        if a.caught ~= b.caught then return a.caught > b.caught end
        return a.id < b.id
    end)
    for _, g in ipairs(shownGroups) do
        rows[#rows + 1] = {
            title = ns.species[g.id].name,
            sub = L("%s fanget · %s %% af loggen · %s her", "%s caught · %s%% of log · %s here")
                :format(ns.Num(g.caught), CatchShare(g), ns.Num(g.shown or 0)),
            click = function()
                HighlightSpecies({ [g] = true })
                OpenSpecies(g.first or g)
            end,
        }
    end
    if #rows == 0 then
        rows[1] = { text = L("Ingen arter i denne visning.", "No species in this view.") }
    end
    overview.list.Set(rows)
end

local function SearchSpecies()
    local query = frame.search:GetText():lower():match("^%s*(.-)%s*$")
    frame.hint:SetShown(query == "")
    if query == "" then
        ClearHighlights()
        frame.matches:SetText("")
        return
    end
    local matches, exact = {}, {}
    if snapshot then
        for _, entry in ipairs(individuals) do matches[entry.group] = false end
    end
    for _, g in ipairs(groups) do
        if not snapshot or matches[g] ~= nil then
            for _, name in ipairs(g.names) do
                if name == query then exact[g] = true end
                if name:find(query, 1, true) then matches[g] = true end
            end
        end
    end
    if next(exact) then matches = exact end
    local onlyGroup, groupCount = nil, 0
    for group, matched in pairs(matches) do
        if matched then
            onlyGroup = group
            groupCount = groupCount + 1
        end
    end
    local count, first = HighlightSpecies(matches)
    frame.matches:SetText(groupCount > 0 and L("%s fisk", "%s fish"):format(ns.Num(count))
        or L("Ingen fundet", "No matches"))
    return first or (groupCount == 1 and onlyGroup or nil)
end

local function Snapshots()
    if not ns.db.megaWeek then ns.db.megaWeek = {} end
    return ns.db.megaWeek
end

local function CaptureSpecies()
    local stats = {}
    for _, group in ipairs(groups) do
        if group.shown then stats[group.id] = { shown = group.shown } end
    end
    for id in pairs(ns.db.seen) do
        local base = Kin(id)
        if base then
            local n, best = ns.Caught(id), ns.Best(id)
            if n > 0 then
                local entry = stats[base] or {}
                entry.caught = (entry.caught or 0) + n
                entry.best = max(entry.best or 0, best)
                stats[base] = entry
            end
        end
    end
    return stats
end

local function SnapshotSpecies(view)
    if view.stats then return view.stats, true end
    local stats = {}
    for _, fish in ipairs(view.fish) do
        local id = Kin(fish.id)
        if id then
            local entry = stats[id] or { shown = 0 }
            entry.shown = entry.shown + 1
            stats[id] = entry
        end
    end
    return stats, #view.fish == view.count
end

local function CompareWeeks(newer, older)
    local newerStats, newerComplete = SnapshotSpecies(newer)
    local olderStats, olderComplete = SnapshotSpecies(older)
    local datedCatches = newer.stats and older.stats
    local complete = newerComplete and olderComplete
    local rows = {
        { head = L("%s til %s", "%s to %s"):format(ns.albumPlus.FormatDay(older.day), ns.albumPlus.FormatDay(newer.day)) },
        { text = L("Fisk i visningen: %s til %s", "Fish in view: %s to %s"):format(ns.Num(older.count), ns.Num(newer.count)) },
    }
    if not datedCatches then
        rows[#rows + 1] = { text = L("Fangsttal og rekorder kan først sammenlignes mellem to nye ugeblik.",
            "Catch totals and records require two snapshots that saved catch history.") }
    end
    if not complete then
        rows[#rows + 1] = { text = L("Et ældre ugeblik gemte kun et udsnit. Ændringer pr. art kan derfor ikke sammenlignes endnu.",
            "An older snapshot stored a sample. Changes by species are unavailable for this pair.") }
    end
    local ids, seen = {}, {}
    for _, stats in ipairs({ newerStats, olderStats }) do
        for id in pairs(stats) do
            if ns.species[id] and not seen[id] then ids[#ids + 1] = id; seen[id] = true end
        end
    end
    table.sort(ids, function(a, b) return ns.species[a].name < ns.species[b].name end)
    local unchanged = #rows
    for _, id in ipairs(ids) do
        local a, b = olderStats[id] or {}, newerStats[id] or {}
        local before, after = a.shown or 0, b.shown or 0
        local caughtBefore, caughtAfter = a.caught or 0, b.caught or 0
        local facts = {}
        if complete and before ~= after then
            facts[#facts + 1] = L("I visningen: %s til %s", "In view: %s to %s"):format(ns.Num(before), ns.Num(after))
        end
        if datedCatches and caughtAfter > caughtBefore then
            facts[#facts + 1] = caughtBefore == 0 and L("Ny art i fangstloggen", "New species in catch log")
                or L("+%s fanget", "+%s caught"):format(ns.Num(caughtAfter - caughtBefore))
        end
        if datedCatches and (b.best or 0) > (a.best or 0) then
            facts[#facts + 1] = L("Ny rekord: %s", "New record: %s"):format(ns.Weight(b.best))
        end
        if #facts > 0 then rows[#rows + 1] = { title = ns.species[id].name, sub = table.concat(facts, " · ") } end
    end
    if #rows == unchanged and complete then
        rows[#rows + 1] = { text = L("Ingen ændringer i de tal, der kan sammenlignes.", "No changes in comparable totals.") }
    end
    return rows
end

-- Weeks since a Monday long ago
local function WeekOf(day)
    local y, m, d = floor(day / 10000), floor(day / 100) % 100, day % 100
    if m < 3 then y, m = y - 1, m + 12 end
    return floor((365 * y + floor(y / 4) - floor(y / 100) + floor(y / 400) + floor((153 * m - 457) / 5) + d - 307) / 7)
end

local function CaptureView()
    if snapshot or spritePreview or clock < 2 or #individuals == 0 then return end
    local d = ns.Today()
    local day = d.year * 10000 + d.month * 100 + d.day
    if currentDay == day then return end
    currentDay = day
    local list = Snapshots()
    if list[1] and list[1].day == day then return end
    -- One view for each week. The view of this week follows along until the week is over.
    if list[1] and WeekOf(list[1].day) == WeekOf(day) then table.remove(list, 1) end
    local state = { day = day, time = Now(), dark = dark, count = #individuals, positions = {},
        trim = settings.trim, wipe = settings.wipe, fish = {}, stats = CaptureSpecies() }
    for i, x in pairs(decorPositions) do state.positions[i] = x end
    local count = min(MAX_SNAPSHOT, #individuals)
    for i = 1, count do
        local index = 1 + floor((i - 1) * #individuals / count)
        local q, f = swimmers[index], individuals[index].fish
        state.fish[i] = { id = f.id, sk = ns.Worn(f), look = f.look, stage = q.stage, natural = ns.db.opts.naturals,
            x = q.x / width, y = q.y / bottom, dir = q.sprite.dir, level = q.level }
    end
    table.insert(list, 1, state)
    if #list > 7 then table.remove(list) end
    RefreshStatus(true)
end

-- One clock for the whole tank. Its motion and positions are separate from the real tanks.
local ShowName
local nameTick = 0
local function Update(_, elapsed)
    if snapshot then return end
    pending = pending + elapsed
    local total = #individuals
    if pending < (total > 360 and 0.067 or total > 250 and 0.05 or 0.04) then return end
    local dt = min(pending, 0.1)
    pending, clock = 0, clock + dt
    if highlightUntil and clock >= highlightUntil then ClearHighlights() end
    DrawWater(dt)
    if #individuals == 0 then return end
    if food then UpdateFood(dt) end
    UpdateFriends(dt)
    if arrival and clock >= arrival.entryUntil then arrival.entryMark:Hide(); arrival = nil end
    SteerSchools(dt)
    local mx, my
    nameTick = (nameTick + 1) % 4
    if #schools > 0 or nameTick == 0 then mx, my = WaterCursor() end
    if nameTick == 0 then ShowName(mx, my) end
    IndexFish()
    -- Integrate all fish every step. In a crowd, predictive steering takes turns between
    -- batches. It looks 0.85 seconds ahead, so a turn every quarter second is enough. Keep it
    -- current for the tracked fish, entries and feeding clusters.
    steeringStep = (steeringStep + 1) % 4
    local batches = total > 400 and 4 or total > 200 and 3 or total > 120 and 2 or 1
    avoidStep = (avoidStep + 1) % batches
    for i = 1, total do
        local q = swimmers[i]
        local vx, vy
        if q.school then
            local x, y = SchoolSpot(q)
            if q.reaction then x, y = ReactToCursor(q, x, y, mx, my, dt) end
            local s = q.school
            local lateral = s.split * 26
            local hesitation = food and q.shy and food.age < 2.4 and s.feed * 0.7 or 0
            vx = (s.vx + ns.Clamp((x - q.x) * 0.7, -25 - lateral, 25 + lateral)) * (1 - hesitation)
            vy = (s.vy + ns.Clamp((y - q.y) * 0.7, -21 - lateral, 21 + lateral)) * (1 - hesitation)
        else
            local dx, dy = q.tx - q.x, q.ty - q.y
            if dx * dx + dy * dy < 100 or clock >= q.goalUntil then
                Waypoint(q)
                dx, dy = q.tx - q.x, q.ty - q.y
            end
            local distance = max(1, sqrt(dx * dx + dy * dy))
            vx, vy = dx / distance * q.speed, dy / distance * q.speed * 0.78
            vx, vy = FoodSteer(q, vx, vy, q.diet and 320 or 225, 40, q.diet == "bottom" and 14 or 28)
        end
        vx, vy = AmbientSteer(q, vx, vy)
        vx, vy = Shelter(q, vx, vy)
        vx, vy = LocalMotion(q, vx, vy)
        if arrival == q then
            vx = ns.Clamp((q.entryX - q.x) * 0.92, -58, 58)
            vy = 0
        else
            Signal(q)
            if clock < q.signalUntil then vx, vy = vx * 0.5, vy * 0.5 end
        end
        local feeding = food and abs(q.x - food.x) < 110 and abs(q.y - food.y) < 95
        if not q.avoidX or i % batches == avoidStep or i == followIndex or arrival == q or feeding then
            q.avoidX, q.avoidY = Avoid(q, vx, vy)
        end
        q.steerX, q.steerY = ns.Clamp(vx + q.avoidX, -62, 62), ns.Clamp(vy + q.avoidY, -45, 45)
    end
    local a = min(1, dt * 1.7)
    for i = 1, #individuals do
        local q = swimmers[i]
        q.vx = q.vx + (q.steerX - q.vx) * a
        q.vy = q.vy + (q.steerY - q.vy) * a
        q.x = ns.Clamp(q.x + q.vx * dt, q.rx, width - q.rx)
        q.y = ns.Clamp(q.y + q.vy * dt, q.ry, bottom - q.ry)
        local f = q.sprite
        if clock < q.signalUntil and not food then
            if f.dir ~= q.signalDir then
                f.dir = q.signalDir
                f:Layout()
            end
        elseif abs(q.vx) > 4 then
            local dir = q.vx > 0 and 1 or -1
            if f.dir ~= dir then
                f.dir = dir
                f:Layout()
            end
        end
        if food then Bite(q) end
        f:Animate(floor(clock * q.beat + q.seed) % 4 + 1)
        if clock < q.biteUntil or clock < q.signalUntil or i % 4 == steeringStep then
            local breath = floor(clock * 2 + q.seed) % 5
            local gape = clock < q.biteUntil and 3 or breath == 1 and 2 or breath == 2 and 3 or 1
            f:Face(gape, 1, 0, clock < q.signalUntil and 4 or floor(clock * 4 + q.seed) % 4 + 1)
            if f.style.colors2 then f:Colour((1 + sin(clock * 1.4 + q.seed)) / 2) end
        end
        Layer(q)
        Place(q)
    end
    if not lightEffects then FloorShadows() end
    if zoom then ViewCamera(dt) end
    if clock % 2 < dt then CaptureView() end
end

local function SelectFish(index)
    OpenSpecies(individuals[index])
end

local function ToggleFollow()
    local id = selected.fish.u
    if followID == id then
        followID, followIndex = nil, nil
    else
        followID, followIndex = id, selected.index
    end
    UpdateFollow()
    if not followIndex and zoom then ToggleZoom(false) end
    frame.zoom:SetShown(followIndex ~= nil)
    Details()
end

local function FishAt(x, y)
    local nearest, level, distance
    for i = 1, #individuals do
        local q = swimmers[i]
        local dx = (x - q.x) / q.hitX
        local dy = (y - q.y - q.hitOffset) / q.hitY
        local d = dx * dx + dy * dy
        if d <= 1 and (not nearest or q.level > level or q.level == level and d < distance) then
            nearest, level, distance = i, q.level, d
        end
    end
    return nearest
end

local function SelectAt(x, y)
    local nearest = FishAt(x, y)
    if nearest then SelectFish(nearest) end
    return nearest ~= nil
end

-- The name of the fish under the pointer
local tagged
ShowName = function(x, y)
    local i = x and not placing and FishAt(x, y) or nil
    if i == tagged and (not i or frame.tag:IsShown()) then return end
    tagged = i
    frame.tag:SetShown(i ~= nil)
    if not i then return end
    local f = individuals[i].fish
    frame.tag.text:SetText(ns.FishName(f) .. (ns.Species(f) and " · " .. ns.Species(f) or ""))
    frame.tag:SetSize(frame.tag.text:GetStringWidth() + 12, 20)
    frame.tag:ClearAllPoints()
    frame.tag:SetPoint("BOTTOM", swimmers[i].sprite, "TOP", 0, 3)
end

local function ClickTank()
    frame.search:ClearFocus() -- the keys go back to the game
    local x, y = WaterCursor()
    if not x then return end
    if placing then
        settings.positions[placing] = ns.Clamp(x / width, 0.09, 0.91)
        placing = nil
        frame.edit.hint:SetText(L("Vælg pynt for at flytte den.", "Choose a decoration to move it."))
        for i = 1, #individuals do
            local q = swimmers[i]
            if q.habitat == HABITATS.plants or q.habitat == HABITATS.rocks then q.goalUntil = clock + q.seed % 5 end
        end
        return
    end
    if #individuals > 0 and not SelectAt(x, y) and not snapshot then DropFood(x, y) end
end

local function RefreshViews()
    local controls, views = frame.controls, SavedViews()
    controls.viewIndex = ns.Clamp(controls.viewIndex or 1, 1, max(1, #views))
    local view = views[controls.viewIndex]
    controls.viewName:SetText(view and view.name or L("Ingen gemte visninger", "No saved views"))
    controls.viewCount:SetText(view and ("%d/%d"):format(controls.viewIndex, #views) or "")
    return view
end

local function StepView(step)
    local controls = frame.controls
    local count = #SavedViews()
    if count < 2 then return end
    controls.viewIndex = (controls.viewIndex - 1 + step) % count + 1
    RefreshViews()
end

local function SaveView()
    local controls, views = frame.controls, SavedViews()
    local name = controls.viewInput:GetText():gsub("[%c|]", ""):match("^%s*(.-)%s*$")
    controls.viewInput:ClearFocus()
    if name == "" then
        controls.viewMessage:SetText(L("Skriv et navn først.", "Enter a name first."))
        return
    end
    local index = #views + 1
    for i, view in ipairs(views) do
        if view.name:lower() == name:lower() then index = i; break end
    end
    if index > MAX_VIEWS then
        controls.viewMessage:SetText(L("Slet en visning først, eller gem med samme navn.",
            "Delete a view first or save with the same name."))
        return
    end
    views[index] = {
        name = name, archive = population.archive == true,
        percent = population.percent, limit = population.limit, naturals = ns.db.opts.naturals == true,
    }
    controls.viewIndex = index
    controls.viewInput:SetText("")
    controls.viewMessage:SetText(L("Visning gemt.", "View saved."))
    RefreshViews()
end

local function ApplyView()
    local view = RefreshViews()
    if not view then return end
    local natural = view.naturals or nil
    local changed = natural ~= ns.db.opts.naturals
    ns.db.opts.naturals = natural
    M.Population(view.archive, view.percent, view.limit)
    if changed then ns.Fire("fish") end
    frame.controls.viewMessage:SetText(L("Visning valgt.", "View applied."))
end

local function DeleteView()
    local controls = frame.controls
    if not RefreshViews() then return end
    table.remove(SavedViews(), controls.viewIndex)
    controls.viewMessage:SetText(L("Visning slettet.", "View deleted."))
    RefreshViews()
end

local function Build()
    frame = CreateFrame("Frame", "GillMatesMegaAquarium", UIParent)
    frame.translations = {}
    frame:Hide()
    frame:SetIgnoreParentScale(true)
    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:EnableMouse(true)
    local wall = ns.Fill(frame, C.ink, "BACKGROUND")
    wall:SetAllPoints()
    frame.viewport = CreateFrame("Frame", nil, frame)
    frame.viewport:SetPoint("TOPLEFT", 12, -45)
    frame.viewport:SetClipsChildren(true)
    tank = CreateFrame("Button", nil, frame.viewport)
    tank:SetClipsChildren(true)
    tank:RegisterForClicks("LeftButtonUp")
    tank:SetScript("OnClick", ClickTank)
    tank:SetScript("OnUpdate", Update)
    local water = ns.Tex(tank, "Bag_lag.tga", "BACKGROUND")
    water:SetAllPoints()
    water:SetTexCoord(0, 320 / 512, 0, 180 / 256)
    local foreground = CreateFrame("Frame", nil, tank)
    foreground:SetAllPoints()
    foreground:SetFrameLevel(tank:GetFrameLevel() + 6)
    for i, spec in ipairs(DECOR) do habitatArt[i] = ns.Art(foreground, spec[1], "ARTWORK") end
    for i = 1, 3 do
        local p = ns.Art(tank, "vejr_ring", "OVERLAY")
        p:Hide()
        ripples[i] = p
    end
    for i = 1, 8 do
        local t = ns.Fill(tank, { 0.95, 0.87, 0.62 }, "BORDER")
        t:SetSize(66 + i % 3 * 18, 2 + i % 2)
        rays[i] = t
    end
    for i = 1, 12 do
        local p = ns.Art(tank, "skygge", "ARTWORK", 0)
        p:Hide()
        shadows[i] = p
    end
    for i = 1, 4 do
        local p = ns.Art(tank, i <= 2 and "s_guld1" or "u_krebs1", "ARTWORK", 2)
        p:SetSize(p.w * 1.5, p.h * 1.5)
        critters[i] = p
    end
    for i = 1, 10 do
        local p = ns.Art(tank, "prik", "ARTWORK", 1)
        p:SetSize(3, 2)
        p:SetVertexColor(0.49, 0.36, 0.19)
        p:Hide()
        tracks[i] = p
    end
    for i = 1, 5 do
        local p = ns.Art(tank, "fx_mist", "OVERLAY")
        p:SetSize(18, 18)
        p:SetVertexColor(0.28, 0.57, 0.3)
        smudges[i] = p
    end
    for i = 1, 14 do
        local p = ns.Art(tank, i % 3 == 0 and "b3" or "b2", "BORDER")
        p:SetSize(p.w, p.h)
        bubbles[i] = p
    end
    for i = 1, 12 do
        local p = ns.Art(tank, "prik", "OVERLAY")
        p:SetSize(3, 3)
        p:SetVertexColor(0.9, 0.71, 0.42)
        p:Hide()
        sand[i] = p
    end
    local lighting = CreateFrame("Frame", nil, tank)
    lighting:SetAllPoints()
    lighting:SetFrameLevel(tank:GetFrameLevel() + 9)
    frame.shade = ns.Fill(lighting, { 0.022, 0.048, 0.15 }, "OVERLAY")
    frame.shade:SetAllPoints()
    frame.shade:SetAlpha(0)
    for i = 1, 8 do
        local p = ns.Art(tank, "foder", "OVERLAY", 3)
        p:SetSize(9, 6)
        p:Hide()
        pellets[i] = p
    end
    panel = CreateFrame("Frame", nil, frame)
    panel:SetFrameLevel(tank:GetFrameLevel() + 18)
    panel:EnableMouse(true)
    panel.box = ns.Box(panel, C.deep, C.woodLight, C.woodDark)
    panel.name = Text(panel, 19, C.gold); panel.name:SetPoint("TOPLEFT", 12, -14)
    panel.pic = CreateFrame("Frame", nil, panel)
    panel.pic:SetPoint("TOPLEFT", 8, -54)
    panel.pic:SetClipsChildren(true)
    panel.fish = ns.NewFish(panel.pic)
    panel.facts = Text(panel, 14); panel.facts:SetPoint("TOPLEFT", 12, -179); panel.facts:SetSpacing(4)
    panel.toggleFollow = ToggleFollow
    panel.follow = Button(panel)
    panel.follow:SetPoint("BOTTOMLEFT", 12, 12)
    local closePanel = Button(panel)
    ButtonLabel(closePanel, "×", "×", function() selected = nil; panel:Hide() end, { "Luk artskort", "Close species card" })
    closePanel:SetSize(25, 24); closePanel:SetPoint("TOPRIGHT", -7, -7)
    swimmers = {}
    frame.title = Text(frame, 23, C.gold); frame.title:SetPoint("TOPLEFT", 14, -10)
    frame.title:SetText("MEGAQUARIUM")
    local searchBox = CreateFrame("Frame", nil, frame)
    frame.searchBox = searchBox
    searchBox:SetPoint("TOPRIGHT", -12, -9)
    ns.Box(searchBox, C.deep, C.line, C.ink)
    local search = CreateFrame("EditBox", nil, searchBox)
    frame.search = search
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    ns.SetFont(search, 15, true)
    search:SetTextColor(1, 1, 1)
    search:SetPoint("TOPLEFT", 9, -2)
    search:SetPoint("BOTTOMRIGHT", -119, 2)
    frame.hint = Text(searchBox, 15, C.soft)
    frame.hint:SetPoint("LEFT", 9, 0)
    Label(frame.hint, "Søg efter en art", "Find a species")
    frame.matches = Text(searchBox, 13, C.soft)
    frame.matches:SetPoint("RIGHT", -33, 0)
    search:SetScript("OnTextChanged", SearchSpecies)
    search:SetScript("OnEnterPressed", function(self)
        local match = SearchSpecies()
        if match then OpenSpecies(match) end
        self:ClearFocus()
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEditFocusGained", function() frame.hint:Hide() end)
    search:SetScript("OnEditFocusLost", function(self) frame.hint:SetShown(self:GetText() == "") end)
    local reset = Button(searchBox)
    ButtonLabel(reset, "×", "×", function() search:SetText(""); SearchSpecies(); search:ClearFocus() end,
        { "Ryd søgning", "Clear search" })
    reset:SetSize(24, 22)
    reset:SetPoint("RIGHT", -3, 0)
    local overview = CreateFrame("Frame", nil, frame)
    frame.speciesPanel = overview
    overview:SetPoint("TOPLEFT", 12, -86)
    overview:SetFrameLevel(tank:GetFrameLevel() + 16)
    overview:EnableMouse(true)
    ns.Box(overview, C.deep, C.line, C.ink)
    local heading = Text(overview, 16, C.gold)
    overview.heading = heading
    heading:SetPoint("TOPLEFT", 10, -8)
    Label(heading, "Artsoversigt", "Species overview")
    overview.list = ns.List(overview)
    overview.list:SetPoint("TOPLEFT", 8, -31)
    overview:Hide()
    local species = Button(frame)
    frame.speciesButton = species
    species:SetHeight(24)
    species:SetFrameLevel(tank:GetFrameLevel() + 16)
    species:SetPoint("TOPLEFT", 12, -52)
    ButtonLabel(species, "Artsoversigt", "Species overview", function()
        frame.edit:Hide()
        frame.controls:Hide()
        placing = nil
        overview:SetShown(overview.comparing or not overview:IsShown())
        overview.comparing = nil
        heading:SetText(L("Artsoversigt", "Species overview"))
        RefreshSpecies()
    end, nil, true)
    frame.marker = CreateFrame("Frame", nil, tank)
    frame.marker:SetFrameLevel(tank:GetFrameLevel() + 10)
    frame.marker:SetSize(15, 9)
    local mark = ns.Art(frame.marker, "fx_gold", "OVERLAY")
    mark:SetAllPoints()
    frame.marker:Hide()
    frame.tag = CreateFrame("Frame", nil, tank)
    frame.tag:SetFrameLevel(tank:GetFrameLevel() + 11)
    ns.Fill(frame.tag, C.ink, "BACKGROUND", 0, 0.78):SetAllPoints()
    frame.tag.text = Text(frame.tag, 13, C.text); frame.tag.text:SetPoint("CENTER")
    frame.tag:Hide()
    frame.status = Text(frame, 13, C.soft); frame.status:SetPoint("BOTTOMLEFT", 14, 14)
    local close = Button(frame)
    ButtonLabel(close, "Luk", "Close", M.Close, nil, true)
    close:SetHeight(24); close:SetPoint("BOTTOMRIGHT", -14, 9)
    frame.follow = Button(frame)
    ButtonLabel(frame.follow, "Fisk du følger", "Tracked fish", function()
        if followIndex then SelectFish(followIndex) end
    end, nil, true)
    frame.follow:SetHeight(24)
    frame.follow:SetPoint("RIGHT", close, "LEFT", -8, 0)
    frame.zoom = Button(frame)
    frame.zoom:SetSize(108, 24)
    frame.zoom:SetPoint("RIGHT", frame.follow, "LEFT", -7, 0)
    local edit = CreateFrame("Frame", nil, frame)
    frame.edit = edit
    edit:SetPoint("TOPLEFT", 12, -49)
    edit:SetFrameLevel(tank:GetFrameLevel() + 16)
    edit:EnableMouse(true)
    ns.Box(edit, C.deep, C.line, C.ink)
    edit.hint = Text(edit, 13)
    edit.hint:SetPoint("TOPLEFT", 10, -8)
    local actions = {
        { 1, "Planter A", "Plants A" }, { 3, "Planter B", "Plants B" }, { 5, "Klippebue", "Rock arch" },
        { 9, "Vragtræ", "Driftwood" }, { "trim", "Beskær", "Trim" }, { "wipe", "Puds ruden", "Clean glass" },
    }
    for i, action in ipairs(actions) do
        local action = action
        local b = Button(edit)
        b:SetSize(84, 23)
        b:SetPoint("TOPLEFT", 8 + ((i - 1) % 3) * 89, -29 - floor((i - 1) / 3) * 28)
        ButtonLabel(b, action[2], action[3], function()
            if type(action[1]) == "number" then
                placing = action[1]
                edit.hint:SetText(L("Klik i vandet for at placere.", "Click the water to place it."))
            else
                settings[action[1]], decorTick = Now(), Now()
                placing = nil
                edit.hint:SetText(action[1] == "trim" and L("Planterne er beskåret.", "Plants trimmed.") or L("Ruden er pudset.", "Glass cleaned."))
            end
        end)
    end
    edit:SetSize(279, 87)
    edit:Hide()
    local remodel = Button(frame)
    ButtonLabel(remodel, "Indret og plej", "Arrange and care", function()
        if zoom then ToggleZoom(false) end
        if snapshot then return end
        frame.controls:Hide()
        overview:Hide()
        placing = nil
        edit.hint:SetText(L("Vælg pynt for at flytte den.", "Choose a decoration to move it."))
        edit:SetShown(not edit:IsShown())
    end, nil, true)
    remodel:SetHeight(24)
    remodel:SetPoint("LEFT", frame.title, "RIGHT", 12, 0)
    frame.remodel = remodel
    local controls = CreateFrame("Frame", nil, frame)
    frame.controls = controls
    controls:SetSize(365, 306)
    controls:SetPoint("TOPLEFT", 12, -49)
    controls:SetFrameLevel(tank:GetFrameLevel() + 17)
    controls:EnableMouse(true)
    ns.Box(controls, C.deep, C.line, C.ink)
    controls.note = Text(controls, 13)
    controls.note:SetPoint("TOPLEFT", 10, -8)
    controls.note:SetWidth(344)
    controls.mode = Button(controls)
    controls.mode:SetSize(146, 23)
    controls.mode:SetPoint("TOPLEFT", 8, -43)
    controls.natural = Button(controls)
    controls.natural:SetSize(165, 23)
    controls.natural:SetPoint("LEFT", controls.mode, "RIGHT", 7, 0)
    local function TargetField(da, en, x, maxValue)
        local caption = Text(controls, 13)
        caption:SetPoint("TOPLEFT", x, -77)
        Label(caption, da, en)
        local edit = CreateFrame("EditBox", nil, controls)
        edit:SetAutoFocus(false)
        edit:SetMaxLetters(3)
        ns.SetFont(edit, 14, true)
        edit:SetTextColor(1, 1, 1)
        edit:SetPoint("LEFT", caption, "RIGHT", 8, 0)
        edit:SetSize(52, 23)
        ns.Fill(edit, C.ink):SetAllPoints()
        edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        edit:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            local value = tonumber(self:GetText())
            if value then
                if maxValue == 100 then M.Population(nil, value)
                else M.Population(nil, nil, value) end
            end
        end)
        return edit
    end
    controls.percent = TargetField("Andel (%)", "Share (%)", 10, 100)
    controls.cap = TargetField("Maks. fisk", "Max fish", 146, MAX_ARCHIVE)
    local apply = Button(controls)
    ButtonLabel(apply, "Anvend", "Apply", function()
        controls.percent:ClearFocus()
        controls.cap:ClearFocus()
        M.Population(nil, tonumber(controls.percent:GetText()), tonumber(controls.cap:GetText()))
    end)
    apply:SetSize(67, 23)
    apply:SetPoint("TOPRIGHT", -8, -72)
    local older, newer, now = Button(controls), Button(controls), Button(controls)
    controls.older, controls.newer, controls.now = older, newer, now
    older:SetSize(92, 23); older:SetPoint("TOPLEFT", 8, -109)
    newer:SetSize(92, 23); newer:SetPoint("LEFT", older, "RIGHT", 6, 0)
    now:SetSize(120, 23); now:SetPoint("LEFT", newer, "RIGHT", 6, 0)
    local viewHeading = Text(controls, 15, C.gold)
    viewHeading:SetPoint("TOPLEFT", 10, -147)
    Label(viewHeading, "Gemte visninger", "Saved views")
    local function ViewButton(x, y, w)
        local b = Button(controls)
        b:SetSize(w, 23)
        b:SetPoint("TOPLEFT", x, y)
        return b
    end
    ButtonLabel(ViewButton(8, -171, 24), "<", "<", function() StepView(-1) end, { "Forrige visning", "Previous view" })
    ButtonLabel(ViewButton(38, -171, 24), ">", ">", function() StepView(1) end, { "Næste visning", "Next view" })
    controls.viewName = Text(controls, 13)
    controls.viewName:SetPoint("TOPLEFT", 69, -174)
    controls.viewName:SetWidth(143)
    controls.viewName:SetWordWrap(false)
    controls.viewCount = Text(controls, 12, C.soft)
    controls.viewCount:SetPoint("TOPRIGHT", -123, -175)
    ButtonLabel(ViewButton(250, -171, 51), "Indlæs", "Load", ApplyView)
    ButtonLabel(ViewButton(307, -171, 50), "Slet", "Delete", DeleteView)
    local inputLabel = Text(controls, 13, C.soft)
    inputLabel:SetPoint("TOPLEFT", 10, -209)
    Label(inputLabel, "Navn", "Name")
    local viewInput = CreateFrame("EditBox", nil, controls)
    controls.viewInput = viewInput
    viewInput:SetAutoFocus(false)
    viewInput:SetMaxLetters(24)
    viewInput:SetText("")
    viewInput:SetSize(154, 23)
    viewInput:SetPoint("TOPLEFT", 56, -204)
    ns.SetFont(viewInput, 14, true)
    viewInput:SetTextColor(1, 1, 1)
    ns.Fill(viewInput, C.ink):SetAllPoints()
    viewInput:SetScript("OnEnterPressed", SaveView)
    viewInput:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    ButtonLabel(ViewButton(217, -204, 140), "Gem nuværende", "Save current", SaveView,
        { "Et eksisterende navn erstatter den gemte visning.", "Using an existing name replaces that saved view." })
    controls.viewMessage = Text(controls, 12, C.soft)
    controls.viewMessage:SetWidth(345)
    controls.viewMessage:SetPoint("TOPLEFT", 10, -232)
    controls.effects = ViewButton(8, -267, 140)
    controls.compare = ViewButton(155, -267, 202)
    controls:SetScript("OnHide", function()
        viewInput:ClearFocus()
        controls.viewMessage:SetText("")
    end)
    controls:Hide()
    local function UpdateSpeciesButton()
        species:SetShown(not edit:IsShown() and not controls:IsShown())
    end
    for _, menu in ipairs({ edit, controls }) do
        menu:HookScript("OnShow", UpdateSpeciesButton)
        menu:HookScript("OnHide", UpdateSpeciesButton)
    end
    local views = Button(frame)
    frame.viewsButton = views
    ButtonLabel(views, "Visning og ugeblik", "View and weekly views", function()
        frame.edit:Hide()
        overview:Hide()
        placing = nil
        controls:SetShown(not controls:IsShown())
    end, nil, true)
    views:SetHeight(24)
    views:SetPoint("LEFT", remodel, "RIGHT", 8, 0)
    local light = Button(frame)
    local function PaintLight()
        light.Set(dusk and L("Følg døgnrytme", "Follow day cycle") or L("Skumring", "Dusk"),
            function() dusk = not dusk; PaintLight() end, { lit = dusk })
    end
    frame.paintLight = PaintLight
    PaintLight()
    light:SetSize(118, 24)
    light:SetPoint("RIGHT", frame.zoom, "LEFT", -8, 0)
    function frame.escape()
        if zoom then ToggleZoom(false)
        elseif frame.controls:IsShown() then frame.controls:Hide()
        elseif overview:IsShown() then overview:Hide()
        elseif snapshot then M.Weekly(0)
        elseif frame.edit:IsShown() then frame.edit:Hide(); placing = nil
        else M.Close() end
    end
    frame:SetScript("OnHide", function()
        ClearFood()
        ClearHighlights()
        if arrival then arrival.entryMark:Hide(); arrival = nil end
        zoom, placing = false, nil
        frame.edit:Hide()
        frame.controls:Hide()
        overview:Hide()
        frame.controls.percent:ClearFocus()
        frame.controls.cap:ClearFocus()
        for _, pair in ipairs(friends) do
            if pair.heart then pair.heart:Hide() end
        end
        frame.search:ClearFocus()
        frame.marker:Hide()
        ns.CatchEscape(frame)
        local restore = previous
        previous = nil
        if restore then ns.window.Show(restore) end
    end)
    tinsert(UISpecialFrames, "GillMatesMegaAquarium")
end

local function FormSchools(byKind)
    for _, fish in pairs(byKind) do
        local size = math.ceil(#fish / math.ceil(#fish / SCHOOL_LIMIT))
        for first = 1, #fish, size do
            local last = min(#fish, first + size - 1)
            if last > first then
                local gapX, gapY = 26, 19
                for i = first, last do
                    gapX = max(gapX, fish[i].hitX * 1.64 + 9)
                    gapY = max(gapY, fish[i].hitY * 1.75 + 7)
                end
                local lead = fish[first]
                local rx, ry = min(width * 0.35, gapX + lead.rx), min(bottom * 0.35, gapY + lead.ry)
                local s = { x = ns.Clamp(lead.x, rx, width - rx), y = ns.Clamp(lead.y, ry, bottom - ry),
                    rx = rx, ry = ry, seed = lead.seed, turn = 0, speed = 26 + lead.seed % 8, feed = 0,
                    hitX = lead.hitX, hitY = lead.hitY, split = 0, habitat = lead.habitat,
                    habitatSide = lead.habitatSide, narrow = 0 }
                Waypoint(s)
                local dx, dy = s.tx - s.x, s.ty - s.y
                local d = max(1, sqrt(dx * dx + dy * dy))
                s.hx, s.hy = dx / d, dy / d
                s.tailX, s.tailY = s.hx, s.hy
                s.vx, s.vy = s.hx * s.speed, s.hy * s.speed * 0.68
                schools[#schools + 1] = s
                for i = first, last do
                    local q, slot = fish[i], i - first
                    q.school = s
                    q.along = (1 - floor(slot / 3) - (slot % 3) * 0.09) * gapX
                    q.turnLag = min(0.78, slot * 0.12)
                    q.across = ((slot % 3) - 1 + (floor(slot / 3) % 2) * 0.25) * gapY
                    q.x, q.y = SchoolSpot(q)
                    q.vx, q.vy = s.vx, s.vy
                    Place(q)
                end
            end
        end
    end
end

local function Stock()
    schools, cells, active, largeFish = {}, {}, {}, {}
    cellColumns, cellRows = floor(width / CELL_SIZE) + 1, floor(bottom / CELL_SIZE) + 1
    reachX, reachY = 0, 0
    steeringStep, avoidStep = 0, 0
    followIndex = nil
    local byKind, byUID = {}, {}
    friends = {}
    local amount = #individuals
    local scale = amount <= 40 and width >= 1000 and 2 or 1
    local stageLimit = amount * 2500 * scale * scale > width * bottom and 2 or 4
    for i, entry in ipairs(individuals) do
        local q = swimmers[i]
        if not q then q = { sprite = ns.NewFish(tank) }; swimmers[i] = q end
        local f = q.sprite
        local fish = entry.fish
        local still = entry.still
        local style = (spritePreview or still and still.natural) and ns.Style(fish.id, "nat") or ns.FishStyle(fish)
        local stage = still and still.stage or min(ns.Stage(fish), stageLimit)
        q.stage = stage
        f.dir, f.sx, f.sy, f.step, f.flap, f.depth, f.folded = i % 2 == 0 and 1 or -1, 1, 1, 1, 2, 0, false
        if still then f.dir = still.dir end
        f:Dress(fish.id, style, stage, scale)
        local s = f.shape
        q.level = (scale == 2 or s.len > 55) and 7 or 2 + i % 4
        f:SetFrameLevel(tank:GetFrameLevel() + q.level)
        q.rx, q.ry = s.w * scale / 2, s.h * scale / 2
        q.hitX, q.hitY = (s.half + 2) * scale, (s.up + s.down) * scale / 2 + 2
        q.hitOffset = (s.down - s.up) * scale / 2

        q.vx, q.vy, q.seed, q.turn, q.px, q.py = 0, 0, fish.u, 0, nil, nil
        q.speed = 22 + i % 23
        q.beat = 5 + i % 4
        q.school, q.index = nil, i
        q.pair, q.digging, q.shelter = nil, false, false
        q.kind, q.signalAt, q.signalUntil = entry.group.id, 4 + fish.u % 14, 0
        byUID[fish.u] = q
        q.reaction, q.cursorX, q.cursorY = nil, 0, 0
        q.avoidX, q.avoidY = nil, nil
        q.mouth, q.biteUntil = s.mouth * scale, 0
        reachX, reachY = max(reachX, q.hitX), max(reachY, q.hitY)
        local way, trait = ns.Way(fish), ns.Trait(fish)
        entry.index = i
        if fish.u == followID then followIndex = i end
        q.habitat = HABITATS[HABITAT[way]]
        q.habitatSide = entry.group.id % 2 + 1
        q.x, q.y = HabitatPoint(q, Fraction(i * 0.618034), Fraction(i * 0.414214))
        q.way, q.shy, q.curious, q.diet = way, trait == "sky", trait == "nysgerrig", FEED_DEPTH[way]
        if q.hitX >= 25 then largeFish[#largeFish + 1] = q end
        if not still and way == "stime" then
            local id = entry.group.id
            local school = byKind[id]
            if not school then school = {}; byKind[id] = school end
            if trait == "sky" or trait == "nysgerrig" then q.reaction = trait end
            school[#school + 1] = q
        end
        Waypoint(q)
        if still then
            q.x = ns.Clamp(still.x * width, q.rx, width - q.rx)
            q.y = ns.Clamp(still.y * bottom, q.ry, bottom - q.ry)
            q.level = still.level or 4
            f:SetFrameLevel(tank:GetFrameLevel() + q.level)
        end
        Place(q)
        f:Show()
    end
    FormSchools(byKind)
    for i, entry in ipairs(individuals) do
        local q, other = swimmers[i], byUID[entry.fish.pal]
        if other and other.index > i and individuals[other.index].fish.pal == entry.fish.u then
            local pair = { a = q, b = other, ready = 5 + q.seed % 9, weight = 0 }
            q.pair, other.pair = pair, pair
            friends[#friends + 1] = pair
        end
    end
    if not followIndex then followID = nil end
    UpdateFollow()
    frame.zoom:SetShown(followIndex ~= nil)
    for i = amount + 1, #swimmers do swimmers[i].sprite:Hide() end
end

RefreshStatus = function(keepInput)
    local c = frame.controls
    local text
    if spritePreview then
        text = L("Spriteprøve · %d eksempelfisk", "Sprite preview · %d sample fish"):format(#individuals)
    elseif snapshot then
        text = L("Ugeblik fra %s · %d fisk", "Weekly view from %s · %d fish"):format(ns.albumPlus.FormatDay(snapshot.day), #individuals)
    elseif InArchive() then
        text = L("Viser %s af %s fangster · ønsket %s · loft %d", "Showing %s of %s catches · requested %s · cap %d")
            :format(ns.Num(#individuals), ns.Num(archiveTotal), ns.Num(desiredCount), population.limit)
    else
        text = #individuals > 0 and L("%s levende fisk · %d arter · klik i vandet for at fodre eller på en fisk for fangsttal",
            "%s living fish · %d species · click the water to feed or a fish for catch totals"):format(ns.Num(#individuals), #groups)
            or L("Der er ingen levende fisk endnu.", "There are no living fish yet.")
    end
    frame.status:SetText(text)
    c.note:SetText(snapshot and text or InArchive() and text
        or L("Vælg en visning. Loftet gælder fangstloggen.", "Choose a view. The cap applies to logged catches."))
    local archive = InArchive()
    c.mode.Set(archive and L("Alle fangster", "All catches") or L("Levende fisk", "Living fish"),
        function() M.Population(not archive) end, { lit = archive,
            tip = L("Pladser fordeles efter arternes andel af alle registrerede fangster.",
                "Display slots follow the species shares in your catch history.") })
    c.natural.Set(L("Kun naturfarver", "Natural colours only"), function()
        ns.db.opts.naturals = not ns.db.opts.naturals or nil
        M.Refresh()
        ns.Fire("fish")
    end, { lit = ns.db.opts.naturals })
    if not keepInput then
        c.percent:SetText(tostring(population.percent))
        c.cap:SetText(tostring(population.limit))
    end
    local index = snapshotIndex or 0
    c.older.Set(L("Ældre ugeblik", "Older view"), function() M.Weekly(index + 1) end, { off = index >= #Snapshots() })
    c.newer.Set(L("Nyere ugeblik", "Newer view"), function() M.Weekly(index - 1) end, { off = index < 2 })
    c.now.Set(L("Tilbage til nu", "Back to live"), function() M.Weekly(0) end, { off = index == 0 })
    local newer = max(index, 1)
    local views = Snapshots()
    c.compare.Set(L("Sammenlign ugeblik", "Compare weekly views"), function()
        local overview = frame.speciesPanel
        overview.heading:SetText(L("Sammenlign ugeblik", "Compare weekly views"))
        overview.comparing = true
        c:Hide()
        overview:Show()
        overview.list.Set(CompareWeeks(views[newer], views[newer + 1]))
    end, { off = newer >= #views, tip = L("Sammenligner det valgte ugeblik med det nærmeste ældre. Fra nuvisningen bruges de to nyeste.",
        "Compares the selected snapshot with the next older one. From the live view it uses the two newest snapshots.") })
    c.effects.Set(L("Lette effekter", "Light effects"), function()
        ns.db.megaLightEffects = not lightEffects or nil
        SetEffects(ns.db.megaLightEffects)
        RefreshStatus(true)
    end, { lit = lightEffects, off = snapshot ~= nil,
        tip = L("Skjuler bl.a. bobler og skygger. Fisk og fodring fortsætter.",
            "Hides effects such as bubbles and shadows. Fish and feeding keep working.") })
    RefreshViews()
    frame.remodel:SetShown(not snapshot and not spritePreview)
    frame.viewsButton:SetShown(not spritePreview)
end

function M.Refresh()
    if not frame or not frame:IsShown() then return end
    ClearFood()
    ClearHighlights()
    frame.tag:Hide()
    if arrival then arrival.entryMark:Hide(); arrival = nil end
    for _, pair in ipairs(friends) do if pair.heart then pair.heart:Hide() end end
    ToggleZoom(false)
    selected = nil
    panel:Hide()
    for i, spec in ipairs(DECOR) do
        decorPositions[i] = ns.Clamp((snapshot and snapshot.positions or settings.positions)[i] or spec[2], 0.06, 0.94)
    end
    DrawDecor(0)
    Collect()
    Stock()
    if snapshot then
        frame.follow:Hide()
        frame.zoom:Hide()
        frame.shade:SetAlpha(snapshot.dark * 0.48)
        for _, pool in ipairs({ shadows, ripples, sand }) do
            for _, p in ipairs(pool) do p:Hide() end
        end
    else
        frame.shade:SetAlpha(dark * 0.48)
    end
    SearchSpecies()
    RefreshSpecies()
    RefreshStatus()
end

-- A fish that is caught while the view is open swims in at once. The others stay where they are.
local function Join(uid)
    if not frame or not frame:IsShown() or snapshot or spritePreview or InArchive() then return end
    local at, open = {}, selected and selected.fish and selected.fish.u
    for i, entry in ipairs(individuals) do
        local q = swimmers[i]
        at[entry.fish.u] = { q.x, q.y, q.vx, q.vy, q.sprite.dir }
    end
    ClearHighlights()
    frame.tag:Hide()
    if arrival then arrival.entryMark:Hide(); arrival = nil end
    for _, pair in ipairs(friends) do if pair.heart then pair.heart:Hide() end end
    Collect()
    Stock()
    local middle = {}
    local new
    for i, entry in ipairs(individuals) do
        local q, was = swimmers[i], at[entry.fish.u]
        if entry.fish.u == uid then new = i end
        if was then
            q.x, q.y = ns.Clamp(was[1], q.rx, width - q.rx), ns.Clamp(was[2], q.ry, bottom - q.ry)
            q.vx, q.vy = was[3], was[4]
            if q.sprite.dir ~= was[5] then q.sprite.dir = was[5]; q.sprite:Layout() end
            Place(q)
            if q.school then
                local c = middle[q.school] or { 0, 0, 0 }
                middle[q.school] = c
                c[1], c[2], c[3] = c[1] + q.x, c[2] + q.y, c[3] + 1
            end
        end
        if entry.fish.u == open then selected = entry end
    end
    for s, c in pairs(middle) do s.x, s.y = ns.Clamp(c[1] / c[3], s.rx, width - s.rx), ns.Clamp(c[2] / c[3], s.ry, bottom - s.ry) end
    if new then StartArrival(new); ns.extras.TakeArrival() end
    if panel:IsShown() then Details() end
    RefreshSpecies()
    RefreshStatus(true)
end
ns.On("catch", function(_, _, _, _, f) if f then C_Timer.After(0, function() Join(f.u) end) end end)

function M.Population(archive, percent, cap)
    spritePreview = nil
    temporaryLiving = nil
    if archive ~= nil then population.archive = archive end
    if percent then population.percent = ns.Clamp(floor(percent), 1, 100) end
    if cap then population.limit = ns.Clamp(floor(cap), 1, MAX_ARCHIVE) end
    snapshot, snapshotIndex = nil, nil
    M.Refresh()
end

function M.Weekly(index)
    if index < 0 then return end
    spritePreview = nil
    if index == 0 then snapshot, snapshotIndex = nil, nil
    else
        local view = Snapshots()[index]
        if not view then return end
        snapshot, snapshotIndex = view, index
    end
    M.Refresh()
end

local function PrepareView(screenWidth)
    ns.CheckFont()
    for _, update in ipairs(frame.translations) do update() end
    frame.paintLight()
    SetEffects(ns.db.megaLightEffects)
    frame.speciesButton:Show()
    local toolbar = frame.title:GetStringWidth() + frame.remodel:GetWidth() + frame.viewsButton:GetWidth()
    frame.searchBox:SetSize(max(148, min(420, screenWidth - toolbar - 70)), 28)
    local overview = frame.speciesPanel
    local panelWidth, panelHeight = min(390, floor(screenWidth * 0.49)), min(420, height - 90)
    overview:SetSize(panelWidth, panelHeight)
    overview.list.Resize(panelWidth - 16, panelHeight - 39)
end

function M.Show(preview)
    if InCombatLockdown() or ns.window.photo or ns.window.immersive or (frame and frame:IsShown()) then return end
    spritePreview = preview == true
    previous = ns.window.IsShown() and ns.window.mode or nil
    if not frame then Build() end
    ns.window.Hide()
    local w, h = GetPhysicalScreenSize()
    frame:SetScale(768 / h)
    width, height, clock, pending = w - 24, h - 86, 0, 0
    bottom = floor(height * 0.84)
    snapshot, snapshotIndex, currentDay = nil, nil, nil
    population = ns.db.megaPopulation or { archive = false, percent = 100, limit = 250 }
    population.percent = ns.Clamp(floor(population.percent or 100), 1, 100)
    population.limit = ns.Clamp(floor(population.limit or 250), 1, MAX_ARCHIVE)
    ns.db.megaPopulation = population
    temporaryLiving = requested ~= nil and population.archive
    splash, nextSplash = nil, 10
    for _, pool in ipairs({ shadows, ripples }) do for _, p in ipairs(pool) do p:Hide() end end
    settings = ns.db.megaDecor or { positions = {} }
    ns.db.megaDecor = settings
    decorTick = Now()
    for i, spec in ipairs(DECOR) do
        decorPositions[i] = ns.Clamp(settings.positions[i] or spec[2], 0.06, 0.94)
        habitatArt[i].lastX = nil
    end
    frame.viewport:SetSize(width, height)
    tank:SetSize(width, height)
    ToggleZoom(false)
    for i, p in ipairs(smudges) do
        p.x, p.y = width * Fraction(i * 0.733), bottom * Fraction(i * 0.328)
        PlacePellet(p)
    end
    for i, p in ipairs(critters) do p.trackIndex, p.trackAt = i == 3 and 1 or 6, 0 end
    for _, p in ipairs(tracks) do p:Hide() end
    PrepareView(w)
    dark, skyTime, flow, nightActive = 0, 0, 0, false
    frame.shade:SetAlpha(0)
    for i, p in ipairs(bubbles) do
        p.x, p.y = width * (0.06 + Fraction(i * 0.618) * 0.88), bottom * Fraction(i * 0.723)
        PlacePellet(p)
    end
    for _, p in ipairs(sand) do p:Hide() end
    decorScale = max(1, min(3, floor(h / 380)))
    DrawDecor(0)
    local side = min(290, floor(w * 0.32))
    panel:SetSize(side, min(350, height - 20)); panel:SetPoint("TOPRIGHT", -24, -57)
    panel.name:SetWidth(side - 46)
    panel.pic:SetSize(side - 16, 110)
    panel.follow:SetSize(side - 24, 24)
    panel.facts:SetWidth(side - 24)
    selected = nil
    panel:Hide()
    Collect()
    Stock()
    local new = not spritePreview and not InArchive() and ns.extras.TakeArrival()
    for i, entry in ipairs(individuals) do
        if entry.fish.u == new then StartArrival(i) end
        if entry.fish.u == requested then
            followID, followIndex = requested, i
            UpdateFollow()
            frame.zoom:Show()
            SelectFish(i)
        end
    end
    requested = nil
    frame.search:SetText("")
    SearchSpecies()
    RefreshStatus()
    ns.CatchEscape(frame, frame.escape)
    frame:Show()
end

local function FollowFish(uid)
    for i, entry in ipairs(individuals) do
        if entry.fish.u == uid then
            followID, followIndex = uid, i
            UpdateFollow()
            frame.zoom:Show()
            SelectFish(i)
            return true
        end
    end
end

function M.Find(uid)
    if not uid or ns.guest or not ns.FishBy(uid) then return end
    if frame and frame:IsShown() then
        if not spritePreview and not snapshot and FollowFish(uid) then return end
        spritePreview = nil
        snapshot, snapshotIndex = nil, nil
        temporaryLiving = population.archive
        M.Refresh()
        FollowFish(uid)
    else
        requested = uid
        M.Show()
        requested = nil
    end
end

function M.Close(restore)
    if not frame or not frame:IsShown() then return end
    if restore == false then previous = nil end
    frame:Hide()
end

function M.Toggle()
    if frame and frame:IsShown() then M.Close() else M.Show() end
end

function M.PreviewSprites()
    if frame and frame:IsShown() then
        spritePreview = not spritePreview
        snapshot, snapshotIndex = nil, nil
        frame.controls:Hide()
        frame.edit:Hide()
        placing = nil
        M.Refresh()
    else
        M.Show(true)
    end
end
