-- Animals that come by when the decorations suit them, and the small bubble over a fish that wishes for something.
local _, ns = ...
local L, S = ns.L, ns.scene
local floor, sin, abs, max, min, random = math.floor, math.sin, math.abs, math.max, math.min, math.random
local K, Clamp = S.kit, ns.Clamp
local G = {}
ns.animals = G

---------------------------------------------------------------- the animals
local function Has(t, ...)
    for _, d in ipairs(ns.Tank(t).decor) do
        for i = 1, select("#", ...) do if d.k == select(i, ...) then return true end end
    end
    return false
end
-- key, name, water, what calls it, how it moves: pixels a second, how high it swims (nil: along the sand)
local ANIMALS = {
    { "froe", "Frø", "Frog", "F", { "Tre planter i ferskvand", "Three plants in freshwater" }, function(t) return #ns.Spots("plante", t) > 2 end, speed = 26, high = 0.3 },
    { "skildpadde", "Skildpadde", "Turtle", "F", { "Drivtømmer og mindst 80 % rent ferskvand", "Driftwood and freshwater at least 80% clean" },
        function(t) return Has(t, "drivtoemmer") and ns.WaterClean(t) >= 80 end, speed = 11, high = 0.45 },
    { "salamander", "Salamander", "Newt", "F", { "En hule i ferskvand om natten", "A cave in freshwater at night" }, function(t) return ns.IsNight() and #ns.Spots("hule", t) > 0 end, speed = 13 },
    { "soehest", "Søhest", "Seahorse", "S", { "Tre planter i saltvand", "Three plants in saltwater" }, function(t) return #ns.Spots("plante", t) > 2 end, speed = 9, high = 0.5 },
    { "blaeksprutte", "Blæksprutte", "Octopus", "S", { "En skattekiste eller et skibsvrag i saltvand", "A treasure chest or a shipwreck in saltwater" },
        function(t) return Has(t, "kiste", "vrag") end, speed = 10 },
    { "vandmand", "Vandmand", "Jellyfish", "S", { "En lygte i saltvand om natten", "A lantern in saltwater at night" }, function(t) return ns.IsNight() and Has(t, "lygte", "s_i") end, speed = 8, high = 0.35 },
}
ns.ANIMALS = ANIMALS
G.PEARLS = 25 -- the first time each of them comes by
local by = {}
for _, a in ipairs(ANIMALS) do by[a[1]] = a end
function G.Name(a) return L(a[2], a[3]) end
function G.Count()
    local n = 0
    for key in pairs(ns.db.animals or {}) do if by[key] then n = n + 1 end end
    return n
end
-- For the album: who has been here, and what calls the rest
function G.Rows()
    local seen, cells = ns.db.animals or {}, {}
    for i, a in ipairs(ANIMALS) do
        local n = seen[a[1]]
        cells[i] = { art = "g_" .. a[1] .. "1", dim = not n, tip = n and G.Name(a) or L("Ikke set endnu", "Not seen yet"),
            tip2 = L(a[5][1], a[5][2]) .. (n and "\n" .. L("Besøg: %d", "Visits: %d"):format(n) or "") }
    end
    return { { head = L("Dyr på besøg, %d af %d", "Visiting animals, %d of %d"):format(G.Count(), #ANIMALS) },
        { text = L("De kommer forbi, mens akvariet er åbent, hvis pynten passer dem. Hold musen over et dyr for at se, hvad der lokker det.", "They come by while the aquarium is open, if the decorations suit them. Point at an animal to see what calls it.") }, { cells = cells } }
end

local guest, wait, pic = nil, 45, nil
local function Leave()
    if pic then pic:Hide() end
    guest = nil
end
-- The one to come next: those never seen before are three times as likely
local function Next(t)
    local pot, seen = {}, ns.db.animals or {}
    for _, a in ipairs(ANIMALS) do
        if a[4] == t and a[6](t) then for _ = 1, seen[a[1]] and 1 or 3 do pot[#pot + 1] = a end end
    end
    return #pot > 0 and pot[random(#pot)] or nil
end
local function Quiet() return ns.guest or S.edit or ns.window.photo or (ns.db.intro or 1) ~= 0 end
local function Seen(a)
    local db = ns.db
    db.animals = db.animals or {}
    local n = (db.animals[a[1]] or 0) + 1
    db.animals[a[1]] = n
    if n > 1 then return end
    db.pearls = db.pearls + G.PEARLS
    ns.Say(L("Nyt dyr på besøg: %s. +%d perler.", "New visiting animal: %s. +%d pearls."):format(G.Name(a), G.PEARLS), true)
    ns.Fire("sound", "goal")
    ns.Fire("stats")
    ns.CheckPrizes()
    ns.Fire("page")
end
function G.Call(key) -- somebody swims in from one side
    local a, v = by[key], K.view()
    if not a then return end
    pic = pic or ns.Art(K.lay.pearls, "g_froe1", "ARTWORK", 4)
    ns.SetArt(pic, "g_" .. key .. "1")
    local dir = random() < 0.5 and -1 or 1
    guest = { a = a, dir = dir, x = dir > 0 and v.x - pic.w or v.r, stop = v.x + v.w * (0.3 + random() * 0.4), rest = 7 + random() * 5, t = random() * 6, joy = 0,
        y = a.high and v.y + (v.h - 40) * a.high or nil }
end

local function UpdateAnimal(dt)
    if not guest then
        if Quiet() then return end
        wait = wait - dt
        if wait > 0 then return end
        wait = 30
        local a = Next(ns.db.view)
        if a then G.Call(a[1]); wait = 200 + random() * 240 end
        return
    end
    local g, v = guest, K.view()
    local a = g.a
    g.t, g.joy = g.t + dt, max(0, g.joy - dt)
    local resting = g.rest > 0 and (g.stop - g.x) * g.dir <= 0
    if resting then
        g.rest = g.rest - dt
        if not g.seen then g.seen = true; if not ns.guest then Seen(a) end end
    end
    local beat = g.t * (a[1] == "froe" and 1.1 or a[1] == "soehest" and 5 or 1.6) % 2 < 1
    local pace = resting and 0 or (a[1] == "froe" or a[1] == "vandmand") and (beat and 1.6 or 0.4) or 1 -- a kick and a glide
    g.x = g.x + g.dir * a.speed * pace * dt
    local name = "g_" .. a[1] .. ((resting and a[1] ~= "soehest" and a[1] ~= "vandmand" or not beat) and "1" or "2")
    ns.SetArt(pic, name)
    if g.dir < 0 then local c = ns.art[name]; pic:SetTexCoord((c[1] + c[3]) / 512, c[1] / 512, c[2] / 512, (c[2] + c[4]) / 512) end
    K.Fit(pic)
    if g.x > v.r + 2 and g.dir > 0 or g.x < v.x - pic.w - 2 and g.dir < 0 then Leave() return end
    local bob = g.joy > 0 and abs(sin(g.joy * 9)) * 5 or 0
    g.py = (g.y and g.y + sin(g.t * 0.9) * 4 or Clamp(ns.sand.Floor(g.x + pic.w / 2), 130, 174) - pic.h + 3) - bob
    K.Put(pic, g.x, g.py)
    pic:Show()
    if random() < dt * 0.35 then K.Part(g.x + (g.dir > 0 and pic.w - 4 or 4), g.py + 6, 0, -16, 6, nil, true) end
end
function G.Under(x, y) return guest and pic:IsShown() and x > guest.x and x < guest.x + pic.w and y > guest.py and y < guest.py + pic.h end
function G.Thing(x, y)
    if G.Under(x, y) then return guest, G.Name(guest.a), L("klik for at sige hej", "click to say hello") end
end

---------------------------------------------------------------- wishes
local SIGN = { hule = "oe_hule", sten = "oe_hule", plante = "oe_plante", revir = "oe_pynt", stime = "oe_stime" }
local bubble, sign, wish, pause = nil, nil, nil, 12
local asked = setmetatable({}, { __mode = "k" }) -- when a fish last wished aloud
local met = setmetatable({}, { __mode = "k" })   -- whether its wish was granted the last time we looked
local thanked = setmetatable({}, { __mode = "k" })
local function Hush()
    if bubble then bubble:Hide(); sign:Hide() end
    wish = nil
end
local function Bothered() return Quiet() or ns.window.immersive or ns.window.resting or not ns.db.opts.wishes end
function G.Wish(f) -- the bubble over one fish
    local name = SIGN[ns.Way(f)]
    if not name then return end
    if not bubble then
        bubble, sign = ns.Art(K.lay.signs, "oe_boble", "ARTWORK", 4), ns.Art(K.lay.signs, name, "ARTWORK", 5)
    end
    ns.SetArt(sign, name)
    K.Fit(bubble); K.Fit(sign)
    wish = { f = f, t = 7 }
    asked[f] = K.clock()
end
local function UpdateWish(dt)
    if wish then
        wish.t = wish.t - dt
        local f, v = wish.f, K.view()
        local q, m = K.Body(f), K.Dim(f)
        if wish.t <= 0 or f.tank ~= ns.db.view or q.hid or Bothered() or ns.WishMet(f) ~= false then Hush() return end
        local x, y = Clamp(q.x + q.dir * 6 - 8, v.x + 1, v.r - 18), max(v.y + 1, q.y - m.up - 21)
        wish.x, wish.y = x, y
        local a = min(1, wish.t * 2, (7 - wish.t) * 3)
        bubble:SetAlpha(a); sign:SetAlpha(a)
        K.Put(bubble, x, y); K.Put(sign, x + floor((17 - sign.w) / 2), y + floor((14 - sign.h) / 2))
        bubble:Show(); sign:Show()
        return
    end
    pause = pause - dt
    if pause > 0 then return end
    pause = (ns.db.opts.calm and 50 or 22) + random() * 15
    if Bothered() then return end
    local pot, now = {}, K.clock()
    for _, f in ipairs(K.list()) do
        if SIGN[ns.Way(f)] and not K.Body(f).hid and (not asked[f] or now - asked[f] > 180) and ns.WishMet(f) == false then pot[#pot + 1] = f end
    end
    if #pot > 0 then G.Wish(pot[random(#pot)]) end
end
-- A fish whose wish comes true shows it, once
local function Thanks()
    if not ns.db or ns.guest then return end
    local names = {}
    for _, f in ipairs(ns.db.fish) do
        if f.tank then
            local now = ns.WishMet(f)
            if now and met[f] == false and not thanked[f] then
                thanked[f] = true
                names[#names + 1] = ns.FishName(f)
                if f.tank == ns.db.view then K.Body(f).heart = 3 end
            end
            met[f] = now
        end
    end
    if #names > 0 and (ns.db.intro or 1) == 0 then
        local more = #names > 3 and #names - 3 or 0
        local text = table.concat(names, ", ", 1, min(3, #names))
        ns.Say(more > 0 and L("Ønske opfyldt: %s og %d mere.", "Wish granted: %s and %d more."):format(text, more) or L("Ønske opfyldt: %s.", "Wish granted: %s."):format(text))
    end
end
ns.On("decor", Thanks)
ns.On("fish", Thanks)

---------------------------------------------------------------- called by the scene
function G.Update(dt)
    UpdateAnimal(dt)
    UpdateWish(dt)
end
function G.Click(x, y)
    if wish and wish.x and x > wish.x and x < wish.x + 17 and y > wish.y and y < wish.y + 18 then
        local u = wish.f.u
        Hush()
        S.Select(u) -- the card says what it wishes for, and where to get it
        return true
    end
    if not G.Under(x, y) then return false end
    guest.joy = 1.05
    K.Part(guest.x + pic.w / 2 - 4, guest.py - 4, 0, -10, 1.6, nil, nil, "hjerte")
    ns.Fire("sound", "tap")
    return true
end
function G.Clear()
    Hush()
    Leave()
end
