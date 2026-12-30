-- Ten secrets. Some follow the calendar, others are found. ns.Eggs.Try(n) shows one for a short while without saving anything.
local _, ns = ...
local L, S, U, C = ns.L, ns.scene, ns.U, ns.COLOR
local floor, sin, abs, max, min, random = math.floor, math.sin, math.abs, math.max, math.min, math.random
local K = S.kit
local E = {}
ns.Eggs = E

ns.SECRETS = { -- name, picture for the album
    { "JuNNeZ-fisken", "The JuNNeZ fish", fish = "jz" }, { "Murloc-gæsten", "The murloc guest", art = "murloc1" }, { "Gummianden", "The rubber duck", art = "gumand" },
    { "Spøgelsesfisken", "The ghost fish", fish = "spo" }, { "Flaskeposten", "Message in a bottle", art = "flaske" }, { "Den Gamle", "The Old One", fish = "nat", shadow = { 0.10, 0.30, 0.36 } },
    { "Navnetricket", "The name trick", fish = "nemo" }, { "Guldsneglen", "The golden snail", art = "s_guld1" }, { "Fredag den 13.", "Friday the 13th", art = "fredag" },
    { "Diskofisken", "Disco fish", art = "kugle" },
}

local test, testLeft, show = nil, 0, {} -- show: the pictures, made the first time they are needed

function E.Found(n)
    local eggs = ns.db.eggs
    if test == n or eggs.found[n] then return end
    eggs.found[n] = 1
    ns.Gain(20)
    ns.Say(L("Hemmelighed fundet: %s.", "Secret found: %s."):format(L(ns.SECRETS[n][1], ns.SECRETS[n][2])))
    ns.Fire("sound", "goal")
end

local function Art(name, layer, sub)
    if not show[name] then show[name] = ns.Art(K.lay[layer], name, "ARTWORK", sub or 4) end
    return show[name]
end
local function Face(t, name, dir)
    ns.SetArt(t, name)
    if dir < 0 then local a = ns.art[name]; t:SetTexCoord((a[1] + a[3]) / 512, a[1] / 512, a[2] / 512, (a[2] + a[4]) / 512) end
    K.Fit(t)
end
local function Hit(t, x, y, more) return t and t.on and x > t.px - more and x < t.px + t.w + more and y > t.py - more and y < t.py + t.h + more end
local function At(t, x, y) t.on, t.px, t.py = true, x, y; K.Put(t, x, y); t:Show() end
local function Away(t) if t then t.on = nil; t:Hide() end end

---------------------------------------------------------------- speech
local bubble
local function Quiet() if bubble then bubble.left = 0; bubble:Hide() end end
-- where: function that returns the point above the speaker, or nil when it is gone
local function Speak(text, where, time)
    if S.small then return end
    if not bubble then
        bubble = CreateFrame("Frame", nil, S.water)
        bubble:SetFrameLevel(S.water:GetFrameLevel() + 82)
        bubble.box = ns.Box(bubble, { 0.96, 0.98, 0.94 }, { 1, 1, 1 }, { 0.10, 0.22, 0.26 })
        bubble.text = ns.Text(bubble, 13, { 0.06, 0.14, 0.18 })
        bubble.text:SetShadowColor(0, 0, 0, 0)
        bubble.text:SetPoint("CENTER")
        bubble.text:SetJustifyH("CENTER")
    end
    bubble.text:SetWidth(0)
    bubble.text:SetText(text)
    if bubble.text:GetStringWidth() > U(190) then bubble.text:SetWidth(U(190)) end
    bubble.w, bubble.h = math.ceil(min(bubble.text:GetStringWidth(), U(192))) + U(16), math.ceil(bubble.text:GetStringHeight()) + U(12)
    bubble:SetSize(bubble.w, bubble.h)
    bubble.where, bubble.left = where, time or 4
end
E.Speak = Speak

local function UpdateBubble(dt)
    if not bubble or bubble.left <= 0 then return end
    bubble.left = bubble.left - dt
    local x, y = bubble.where()
    if not x or bubble.left <= 0 then Quiet() return end
    local v, w, h = K.view(), bubble.w, bubble.h
    bubble:ClearAllPoints()
    bubble:SetPoint("TOPLEFT", S.water, "TOPLEFT", ns.Clamp(ns.Round((x - v.x) * S.k - w / 2), 2, v.w * S.k - w - 2), -max(2, ns.Round((y - v.y) * S.k - h - 4)))
    bubble:Show()
end

local function Above(f)
    return function()
        if f.tank ~= ns.View() then return end
        local q = K.Body(f)
        return q.x, q.y - K.Dim(f).up - 3
    end
end

---------------------------------------------------------------- 1 and 7: the JuNNeZ fish and names that do something
local function Name(f) return f.name and f.name:lower() end
local JUNNEZ = { "Hej! Ik ar de skonest fisk in akvaren.", "Ar der mor fodder?", "Vatteren ar dejlig idag.", "Skrub glasen, so ik kan se thu.", "Thu ar de best fisker, ik kenna.",
    "Mid ogenglas se ik al.", "Min mustak ar fin idag." } -- the fish always speaks JuNNeZsk

function E.IsJuNNeZ(f) return f.sk == "jz" or test == 1 and f == K.list()[1] end
local function Talks(f) return E.IsJuNNeZ(f) or Name(f) == "junnez" end
local function Talk(f)
    if Talks(f) then Speak(ns.JunnezDay() and random() < 0.5 and "Tillyk mid dagen!" or JUNNEZ[random(#JUNNEZ)], Above(f), 5)
    elseif Name(f) == "nemo" then Speak(L("Har nogen set min far?", "Has anyone seen my dad?"), Above(f))
    elseif Name(f) == "dory" or test == 7 then
        K.Body(f).wait = -1 -- forgets where it was going
        Speak(L("Hvor var det nu, jeg skulle hen?", "Where was I going again?"), Above(f))
    else return end
    return true
end
function E.Named(f)
    local n = Name(f)
    if n == "nemo" or n == "dory" or n == "junnez" then E.Found(7); Talk(f) end
end

local talk = 6
local function UpdateTalk(dt)
    talk = talk - dt
    if talk > 0 then return end
    talk = test and 6 or 25 + random() * 45
    local who = {}
    for _, f in ipairs(K.list()) do if Talks(f) or Name(f) == "nemo" or Name(f) == "dory" then who[#who + 1] = f end end
    if test == 7 then who[1] = who[1] or K.list()[1] end
    if #who > 0 and not (bubble and bubble.left > 0) then Talk(who[random(#who)]) end
end

---------------------------------------------------------------- 2: a murloc looks in
local mur
local function Shout(text, time) -- with the call the murlocs have in the game
    mur.shout = 1.6
    ns.Fire("sound", "murloc")
    Speak(text, function() return mur and mur.x, 126 end, time)
end
local function UpdateMurloc(dt)
    local w, v = ns.db.eggs.wait, K.view()
    if not mur then
        if test ~= 2 then
            w.murloc = w.murloc - dt
            if w.murloc > 0 then return end
            w.murloc = 3600 * (0.75 + random() * 1.75)
        elseif E.shown then return end
        E.shown = test == 2
        local dir = random() < 0.5 and 1 or -1
        mur = { dir = dir, x = dir > 0 and v.x - 20 or v.r + 20, goal = v.x + v.w * (0.35 + random() * 0.3), stay = 5 }
        Art("murloc1", "gear")
        E.Found(2)
    end
    local m, t = mur, show.murloc1
    local there = (m.goal - m.x) * m.dir <= 0
    if there and m.stay > 0 then
        if m.stay == 5 then
            Shout("Mrglglgl!", 3)
            local p = ns.Tank().pearls
            if test ~= 2 and #p < 15 then
                p[#p + 1] = { x = floor(m.x + m.dir * 21), y = 160, g = 171 }
                ns.Say(L("Murlocen lagde en perle til dig.", "The murloc left you a pearl."))
            end
        end
        m.stay = m.stay - dt
    else m.x = m.x + m.dir * dt * 15 end
    m.shout = max(0, (m.shout or 0) - dt)
    local walks = not (there and m.stay > 0) and K.clock() * 4 % 2 < 1
    Face(t, m.shout > 0 and m.shout * 6 % 2 < 1.4 and "murloc3" or walks and "murloc2" or "murloc1", m.dir)
    At(t, m.x - t.w / 2, 174 - t.h)
    if m.x < v.x - 22 or m.x > v.r + 22 then Away(t); mur = nil end
end

---------------------------------------------------------------- 3: the rubber duck
local duck
local function UpdateDuck(dt)
    local eggs, v = ns.db.eggs, K.view()
    local mine = eggs.duck >= 10
    if mine and eggs.duckTank ~= ns.View() and test ~= 3 then Away(show.gumand); duck = nil; return end
    if not duck then
        if test ~= 3 and not mine then
            eggs.wait.duck = eggs.wait.duck - dt
            if eggs.wait.duck > 0 then return end
            eggs.wait.duck = 60 * (10 + random() * 20)
        end
        duck = { dir = 1, x = mine and v.x + v.w / 2 or v.x - 16, hop = 0 }
        Art("gumand", "parts")
    end
    local t = show.gumand
    duck.x, duck.hop = duck.x + duck.dir * dt * 7, max(0, duck.hop - dt * 2)
    Face(t, "gumand", duck.dir)
    At(t, duck.x - t.w / 2, v.y + 1 + sin(K.clock() * 1.6) * 1.2 + abs(sin(duck.hop * 6)) * 5)
    if mine then
        if duck.x > v.r - 14 then duck.dir = -1 elseif duck.x < v.x + 14 then duck.dir = 1 end
    elseif duck.x > v.r + 14 then Away(t); duck = nil end
end
local function Quack()
    local eggs = ns.db.eggs
    duck.hop = 1
    Speak(L("Rap!", "Quack!"), function() if duck then return duck.x, K.view().y + 34 end end, 1.2)
    ns.Fire("sound", "quack")
    if test == 3 or eggs.duck >= 10 then return end
    eggs.duck = eggs.duck + 1
    if eggs.duck == 10 then
        eggs.duckTank = ns.View()
        E.Found(3)
        ns.Say(L("Gummianden bliver boende hos dig.", "The rubber duck is staying with you."))
    end
end

---------------------------------------------------------------- 4: a ghost at midnight, when the pumpkins glow
local ghost = { wait = 3 }
function E.GhostTime()
    local d, h = ns.Today(), GetGameTime()
    return (d.month == 10 and d.day >= 18 or d.month == 11 and d.day == 1) and (h == 23 or h == 0)
end
local function UpdateGhost(dt)
    local g, v = ghost, K.view()
    if not g.on then
        g.wait = g.wait - dt
        if g.wait > 0 then return end
        if not (test == 4 or E.GhostTime()) then g.wait = 1; return end
        local id = K.list()[1] and K.list()[1].id or 6303
        local f = show.ghost or ns.NewFish(S.water)
        show.ghost = f
        f:SetFrameLevel(S.water:GetFrameLevel() + 60)
        g.dir = random() < 0.5 and 1 or -1
        f.dir, f.sx, f.step = g.dir, 1, 1
        f:Dress(id, ns.Style(id, "spo"), 3, S.k)
        g.x, g.y, g.on = g.dir > 0 and v.x - f.shape.half or v.r + f.shape.half, v.y + v.h * (0.3 + random() * 0.25), true
        f:Show()
        E.Found(4)
    end
    local f, c = show.ghost, K.clock()
    g.x = g.x + g.dir * dt * 12
    g.at = g.y + sin(c * 0.9) * 9
    f:SetAlpha(0.34 + 0.14 * sin(c * 2))
    f:Animate(floor(c * 3) % 4 + 1)
    f:ClearAllPoints()
    f:SetPoint("CENTER", S.water, "TOPLEFT", ns.Round((g.x - v.x) * S.k), -ns.Round((g.at - v.y) * S.k))
    if random() < dt * 5 then K.Part(g.x - g.dir * f.shape.half, g.at + random(-4, 4), -g.dir * 4, -3, 1.4, { 0.81, 1, 0.96 }) end
    if (g.x - v.x - v.w / 2) * g.dir > v.w / 2 + f.shape.half then g.on, g.wait = nil, 90 + random() * 120; f:Hide() end
end
local function Boo()
    local eggs, d = ns.db.eggs, ns.Today()
    ghost.on, ghost.wait = nil, 90
    show.ghost:Hide()
    K.Burst(ghost.x, ghost.at, 24, { 0.81, 1, 0.96 }, 50)
    local night = d.month * 100 + d.day
    if test == 4 or eggs.ghost == night then return end
    eggs.ghost = night
    ns.db.pearls = ns.db.pearls + 3
    ns.Say(L("Et spøgelse! Det efterlod %d perler.", "A ghost! It left %d pearls behind."):format(3))
    ns.Fire("sound", "pearl")
    ns.Fire("stats")
end

---------------------------------------------------------------- 5: letters in bottles
local LETTERS = {
    function() return L("Hvis du læser dette, så send flere orme. Hilsen en sulten fisk.", "If you are reading this, send more worms. Yours, a hungry fish.") end,
    function() return "Hej thu! Minna at fodda fisksen ond drinka nok vatter." end,
    function() return L("Jeg har ledt efter den store fangst i ti år. Den var bag mig hele tiden.", "I looked for the big catch for ten years. It was behind me all along.") end,
    function() return L("Den, der klikker ti gange på en and, får en ven for livet.", "Click a duck ten times and you have a friend for life.") end,
    function() return L("Skattekortet lå også i flasken, men det blev vådt.", "The treasure map was in the bottle too, but it got wet.") end,
    function() return "Ik finded en perl, men so komed snegelen ond taked it." end,
    function() return L("Dans ved akvariet. Fiskene elsker det.", "Dance by the aquarium. The fish love it.") end,
    function() return L("Murlocer banker aldrig på.", "Murlocs never knock.") end,
    function() return L("Hold øje med vandet ved midnat, når græskarrene lyser.", "Watch the water at midnight when the pumpkins glow.") end,
    function() return L("Den 23. juli bider der noget helt særligt på krogen.", "On the 23rd of July something very special takes the hook.") end,
    function() return "Vi ses de 23. juli. Tak kak mid til fisksen." end,
}
ns.LETTERS = LETTERS
-- Every letter found so far. Saves from before they were kept only know how far the bottles had come
function E.ReadLetters()
    local eggs, out = ns.db.eggs, {}
    for i, text in ipairs(LETTERS) do
        if eggs.read and eggs.read[i] or i <= (eggs.letter or 0) then out[#out + 1] = text() end
    end
    return out
end
local letter
local function Letter()
    local eggs = ns.db.eggs
    if not letter then
        letter = CreateFrame("Frame", nil, S.water)
        letter:SetFrameLevel(S.water:GetFrameLevel() + 92)
        letter:EnableMouse(true)
        letter.box = ns.Box(letter, { 0.93, 0.85, 0.66 }, { 1, 0.96, 0.82 }, { 0.45, 0.30, 0.16 }, 3)
        letter.text = ns.Text(letter, 14, { 0.23, 0.14, 0.08 })
        letter.text:SetShadowColor(0, 0, 0, 0)
        letter.text:SetSpacing(3)
        letter.shut = ns.Button(letter)
    end
    local n = (eggs.letter or 0) % #LETTERS + 1
    if test ~= 5 then
        eggs.letter, eggs.read = n, eggs.read or {}
        eggs.read[n] = true
    end
    local w = min(U(300), K.view().w * S.k - U(20))
    letter.text:SetWidth(w - U(32)); letter.text:SetText(LETTERS[n]())
    letter.text:ClearAllPoints(); letter.text:SetPoint("TOPLEFT", U(16), -U(14))
    local h = math.ceil(letter.text:GetStringHeight())
    letter:SetSize(w, h + U(58)); letter:ClearAllPoints(); letter:SetPoint("CENTER")
    local b = letter.shut.Set(L("Luk", "Close"), function() letter:Hide() end)
    letter.shut:SetSize(b, U(24)); letter.shut:ClearAllPoints(); letter.shut:SetPoint("TOP", 0, -(h + U(24)))
    letter:Show()
end
local function Day() local d = ns.Today(); return d.year * 10000 + d.month * 100 + d.day end
function E.BottleDay()
    local db, day = ns.db, Day()
    local eggs = db.eggs
    if not eggs.first then eggs.first = day end
    return eggs.first ~= day and eggs.bottle ~= day and (db.intro or 1) == 0 and (not eggs.found[5] or ns.Hash(day, "flaske", 1) < 0.4)
end
local bottle, asked = nil, 0
local function UpdateBottle(dt)
    asked = asked - dt
    if asked <= 0 then asked = 5; E.bottleHere = test == 5 or E.BottleDay() end
    if not E.bottleHere or bottle == "open" then if bottle ~= "open" then Away(show.flaske); bottle = nil end return end
    local v = K.view()
    if not bottle then bottle = { x = K.InX(v.x + 30 + random() * (v.w - 60), 20), y = v.y + 6 }; Art("flaske", "gear") end
    bottle.y = min(164, bottle.y + dt * 16)
    Face(show.flaske, "flaske", 1)
    At(show.flaske, bottle.x, bottle.y + (bottle.y < 164 and sin(K.clock() * 2) * 2 or 0))
    if random() < dt * 0.8 then K.Part(bottle.x + 3 + random() * 10, bottle.y + random() * 5, 0, 0, 0.5, nil, false) end
end
local function Open()
    Away(show.flaske)
    bottle, E.bottleHere = nil, false
    asked = 5
    if test ~= 5 then
        ns.db.eggs.bottle = Day()
        ns.db.pearls = ns.db.pearls + 2
        E.Found(5)
        ns.Fire("stats")
    else E.Stop() end
    ns.Fire("sound", "pearl")
    Letter()
end

---------------------------------------------------------------- 6: something very old
local old = {}
local function UpdateOld(dt)
    local v, w = K.view(), ns.db.eggs.wait
    if not old.on then
        if test ~= 6 then
            if ns.db.casts < 10000 then return end
            w.old = w.old - dt
            if w.old > 0 then return end
            w.old = 60 * (20 + random() * 40)
        elseif E.shown then return end
        E.shown = test == 6
        local f = show.old or ns.NewFish(S.water)
        show.old = f
        f:SetFrameLevel(S.water:GetFrameLevel() + 2)
        old.dir = random() < 0.5 and 1 or -1
        f.dir, f.sx, f.step = old.dir, 1, 1
        f:Dress(6364, ns.Style(6364, "nat"), 4, S.k * 3, { 0.01, 0.07, 0.10 })
        local s = f.shape
        old.half = s.w * 1.5
        old.x, old.y, old.on = old.dir > 0 and v.x - old.half or v.r + old.half, v.y + v.h * 0.55, true
        for i, n in ipairs({ "eye", "pupil" }) do
            if not show[n] then show[n] = K.lay.ground:CreateTexture(nil, "ARTWORK", nil, i); show[n]:SetTexture(ns.MEDIA .. "Gloed.tga"); show[n]:SetBlendMode("ADD") end
            show[n]:SetVertexColor(1, i == 1 and 0.55 or 0.9, i == 1 and 0.15 or 0.6)
            show[n]:Show()
        end
        f:Show()
        E.Found(6)
        ns.Say(L("Noget meget gammelt glider forbi.", "Something very old glides past."))
    end
    local f, c = show.old, K.clock()
    old.x = old.x + old.dir * dt * 22
    local y = old.y + sin(c * 0.4) * 4
    f:SetAlpha(0.42)
    f:Animate(floor(c) % 4 + 1)
    f:ClearAllPoints()
    f:SetPoint("CENTER", S.water, "TOPLEFT", ns.Round((old.x - v.x) * S.k), -ns.Round((y - v.y) * S.k))
    local ex, ey, open = old.x + old.dir * f.shape.mouth * 3 * 0.78, y - f.shape.up * 3 * 0.12, c % 6 > 0.25
    for n, z in pairs({ eye = 34, pupil = 10 }) do
        show[n]:SetSize(z * S.k, z * S.k)
        show[n]:SetAlpha(open and 0.85 or 0.1)
        K.Put(show[n], ex - z / 2, ey - z / 2)
    end
    if (old.x - v.x - v.w / 2) * old.dir > v.w / 2 + old.half then old.on = nil; f:Hide(); show.eye:Hide(); show.pupil:Hide() end
end

---------------------------------------------------------------- 8: the golden snail (ns.NewSnail decides, the scene draws it)
local function UpdateGold(dt)
    local n = 0
    for _, s in ipairs(ns.Tank().snails) do
        if s.k == "guld" then
            n = n + 1
            E.Found(8)
            if random() < dt * 1.2 then K.Part(s.x + random(-8, 8), s.y + random(-8, 8), 0, 0, 0.6, { 1, 0.92, 0.5 }, false) end
        end
    end
    local S, v = ns.scene, K.view()
    if test == 8 then
        S.visitor = S.visitor or { k = "guld", x = v.x + v.w * 0.35, y = 130, tx = v.x + v.w * 0.75, ty = 80 }
        local s = S.visitor
        if random() < dt * 1.5 then K.Part(s.x + random(-8, 8), s.y + random(-8, 8), 0, 0, 0.6, { 1, 0.92, 0.5 }, false) end
    else S.visitor = nil end
end

---------------------------------------------------------------- 9: Friday the 13th
function E.Backwards()
    local d = ns.Today()
    return test == 9 or d.day == 13 and d.wday == 6
end
local told
local function UpdateFriday()
    E.back = E.Backwards()
    if not E.back or #K.list() == 0 then return end
    E.Found(9)
    local day = test == 9 and "test" or Day()
    if told ~= day then told = day; ns.Say(L("Alle fisk svømmer baglæns i dag.", "All fish swim backwards today.")) end
end

---------------------------------------------------------------- 10: disco
local function Hue(h)
    h = h % 1 * 6
    local x = 1 - abs(h % 2 - 1)
    if h < 1 then return 1, x, 0.2 elseif h < 2 then return x, 1, 0.2 elseif h < 3 then return 0.2, 1, x elseif h < 4 then return 0.2, x, 1 elseif h < 5 then return x, 0.2, 1 end
    return 1, 0.2, x
end
function E.Dance()
    if not ns.window.IsShown() then return end
    E.disco = 25
    E.Found(10)
end
local function UpdateDisco(dt)
    if not E.disco then return end
    E.disco = E.disco - dt
    local ball, v, c = Art("kugle", "top", 5), K.view(), K.clock()
    if E.disco <= 0 then E.disco = nil; Away(ball); if show.string then show.string:Hide() end return end
    if not show.string then show.string = K.lay.top:CreateTexture(nil, "ARTWORK", nil, 4); show.string:SetColorTexture(0.8, 0.85, 0.95, 0.8) end
    local down = min(1, (25 - E.disco) / 1.5, E.disco / 1.2)
    local y = v.y - 18 + down * 34
    Face(ball, "kugle", floor(c * 6) % 2 == 0 and 1 or -1)
    At(ball, v.x + v.w / 2 - ball.w / 2, y)
    show.string:SetSize(S.k, max(1, ns.Round((y - v.y) * S.k)))
    K.Put(show.string, v.x + v.w / 2, v.y)
    show.string:SetShown(y > v.y)
    for i, r in ipairs(K.rays) do
        local a, b, d = Hue(c * 0.35 + i / #K.rays)
        r:SetVertexColor(a, b, d, 0.55 * down * (0.7 + 0.3 * sin(c * 7 + i * 1.7)))
    end
    if random() < dt * 16 then K.Part(v.x + random() * v.w, v.y + 10 + random() * (v.h - 30), 0, 6, 0.8, { Hue(random()) }, false) end
end

---------------------------------------------------------------- the scene calls these
local slow = 0
function E.Update(dt)
    UpdateBubble(dt)
    UpdateDisco(dt)
    slow = slow - dt
    if slow <= 0 then slow = 2; E.back = E.Backwards(); if not ns.guest then UpdateFriday() end end
    if ns.guest then return end
    if test then testLeft = testLeft - dt; if testLeft <= 0 then E.Stop() end end
    UpdateTalk(dt)
    UpdateMurloc(dt)
    UpdateDuck(dt)
    UpdateGhost(dt)
    UpdateBottle(dt)
    UpdateOld(dt)
    UpdateGold(dt)
end

-- A click in the water. True when it hit a secret.
function E.Click(x, y)
    if ns.guest then return end
    if Hit(show.gumand, x, y, 2) then Quack() return true end
    if Hit(show.flaske, x, y, 3) then Open() return true end
    if Hit(show.murloc1, x, y, 1) then Shout("Aaaaaughibbrgubugbugrguburgle!", 2.5) return true end
    if ghost.on and abs(x - ghost.x) < show.ghost.shape.half and abs(y - ghost.at) < show.ghost.shape.up + 4 then Boo() return true end
end

-- New size, water or guest: everything out of the way
function E.Clear()
    mur, duck, bottle, asked = nil, nil, nil, 0
    ghost.on, ghost.wait, old.on = nil, 5, nil
    for _, t in pairs(show) do t.on = nil; t:Hide() end
    if letter then letter:Hide() end
    Quiet()
end

function E.Stop() test, E.shown = nil, nil; E.Clear(); E.back = E.Backwards(); ns.Fire("fish") end
function E.Try(n)
    if not ns.SECRETS[n] or ns.guest then return false end
    E.Stop()
    test, testLeft, talk, slow, ghost.wait = n, 20, 1, 0, 0
    if n == 6 then testLeft = 40 elseif n == 10 then E.Dance() end
    ns.Fire("fish")
    return true
end
function E.Test() return test end

function E.Start()
    if C_ChatInfo and C_ChatInfo.PerformEmote then
        hooksecurefunc(C_ChatInfo, "PerformEmote", function(name)
            if issecretvalue and issecretvalue(name) then return end
            if type(name) == "string" and name:upper() == "DANCE" then E.Dance() end
        end)
    end
end
