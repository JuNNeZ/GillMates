-- The window: an aquarium on a wooden cabinet with a panel beside it, and a small version for when you fish.
local _, ns = ...
local L, C, U = ns.L, ns.COLOR, ns.U
local floor, max, min = math.floor, math.max, math.min
local round = ns.Round
local S = ns.scene

local W = { mode = "big", tab = "fisk" }
ns.window = W
local win, water, rim, head, tools, panel, list, cabinet, toast, naming
local physW, physH = 1920, 1080
local message, messageAt = nil, 0
local photoTools, photoMatte, photoButtons, photoText
local targetText, immersiveMatte

---------------------------------------------------------------- sizes
local PANEL = 400
function ns.MaxZoom()
    return max(2, min(floor((physW * 0.96 - U(PANEL) - U(60)) / 320), floor((physH * 0.94 - U(170)) / 180)))
end
local function BigZoom()
    local z = ns.db.opts.zoom
    if z > 0 then return min(z, ns.MaxZoom()) end
    return max(2, min(ns.MaxZoom(), floor(physH * 0.52 / 180)))
end

-- The top bar moves the window, so a good piece of it always stays on the screen
local function Reach(l, t)
    local w = W.headWide or U(520)
    local keep = min(U(120), w)
    return round(ns.Clamp(l, keep - w, physW - keep)), round(ns.Clamp(t, U(36), physH))
end

-- A panel that opens beyond the right edge moves the window left, and back again when it closes
local nudge
local function Inside()
    local l, t = win:GetLeft(), win:GetTop()
    if not l then return end
    if nudge and math.abs(l - nudge.to) > 1 then nudge = nil end -- it has been moved since
    local home = nudge and nudge.from or l
    local x = home
    if panel:IsShown() then x = max(0, min(home, round(physW - win:GetWidth()))) end
    nudge = x ~= home and { from = home, to = x } or nil
    if x == l then return end
    win:ClearAllPoints(); win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", round(x), round(t))
end

-- Edges on whole screen pixels keep the pixels square
local function Snap()
    local l, t = win:GetLeft(), win:GetTop()
    if not l then return end
    l, t = Reach(l, t)
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", round(l), round(t))
    ns.db.opts[W.mode == "small" and "smallAt" or "bigAt"] = { round(l), round(t) }
end

local function PlaceSaved()
    local at = ns.db.opts[W.mode == "small" and "smallAt" or "bigAt"]
    local w, h = win:GetSize()
    win:ClearAllPoints()
    if at then
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", Reach(at[1], at[2]))
    elseif W.mode == "small" then
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", U(40), round(physH * 0.62))
    else
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", round((physW - w) / 2), round((physH + h) / 2))
    end
    Inside()
end

---------------------------------------------------------------- wood
-- Boards drawn from plain colours, so they fit any size
local function Boards(f)
    f.wood = f.wood or {}
    local n = 0
    local function Piece(c, x, y, w, h, a)
        if w < 1 or h < 1 then return end
        n = n + 1
        local t = f.wood[n]
        if not t then t = f:CreateTexture(nil, "BACKGROUND"); f.wood[n] = t end
        t:SetDrawLayer("BACKGROUND", min(7, a and 2 or n < 2 and 0 or 1))
        t:SetColorTexture(c[1], c[2], c[3], a or 1)
        t:SetSize(w, h)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", x, -y)
        t:Show()
    end
    return Piece, function() for i = n + 1, #f.wood do f.wood[i]:Hide() end end
end

local function Paint() -- the wood that was chosen in the shop
    local c = ns.Wood().c
    C.wood, C.woodLight, C.woodDark = c[1], c[2], c[3]
    head.back:SetColorTexture(c[3][1], c[3][2], c[3][3], 1)
    head.top:SetColorTexture(c[2][1], c[2][2], c[2][3], 1)
    head.low:SetColorTexture(c[3][1] * 0.5, c[3][2] * 0.5, c[3][3] * 0.5, 1)
    panel.box.Paint(C.ink, C.woodLight, C.woodDark)
    if cabinet.plate then
        local d = c[3]
        cabinet.plate.box.Paint({ d[1] * 0.7, d[2] * 0.7, d[3] * 0.7 }, { d[1] * 0.4, d[2] * 0.4, d[3] * 0.4 }, C.woodLight)
    end
end

local function DrawCabinet(w, h, p) -- p: size of a pixel in the drawing
    local P, Done = Boards(cabinet)
    P(C.woodDark, 0, 0, w, h)
    P(C.woodLight, 0, 0, w, p, 0.999)
    P(C.wood, 0, p, w, p * 3, 0.999)
    local y, row, bh = p * 5, 0, p * 14
    while y < h - p do
        local th = min(bh - p, h - p - y)
        P(C.wood, p, y, w - p * 2, th, 0.92)
        P(C.woodLight, p, y, w - p * 2, p, 0.45)
        for i = 0, floor(w / (p * 60)) do -- grain and joints
            local x = p * ((i * 61 + row * 37) % floor(w / p - 24) + 4)
            P(C.woodDark, x, y + p * (3 + (i * 5 + row * 3) % 7), min(p * (10 + (i * 7) % 12), w - x - p * 2), min(p, th), 0.35)
        end
        local jx = p * ((row * 97 + 50) % floor(w / p - 20) + 8)
        P(C.woodDark, jx, y, p, th, 0.8)
        P({ 0.10, 0.06, 0.04 }, jx - p * 3, y + p * 5, p, p, 0.8)
        P({ 0.10, 0.06, 0.04 }, jx + p * 3, y + p * 5, p, p, 0.8)
        y, row = y + bh, row + 1
    end
    Done()
end

---------------------------------------------------------------- header
local TOOLS = {}
-- How the fish in the small window are doing, on average. nil without fish or on a visit
local function Care()
    local fish, food, mood = ns.guest and {} or ns.InTank(ns.db.view), 0, 0
    if #fish == 0 then return end
    local clean = ns.WaterClean(ns.db.view)
    for _, f in ipairs(fish) do food, mood = food + f.fd, mood + ns.Mood(f, clean) end
    food, mood = round(food / #fish), round(mood / #fish)
    return L("Mæthed %d %%", "Fullness %d%%"):format(food) .. " · " .. L("Humør %d %%", "Mood %d%%"):format(mood), min(food, mood)
end

local function Stats()
    local db = ns.db
    local t = ns.View()
    head.level:SetText(L("Niveau %d", "Level %d"):format(db.level))
    head.bar.Set(db.xp / ns.NeedXP(db.level), U(90), U(9), C.gold)
    head.pearls:SetText(ns.Num(db.pearls))
    head.food:SetText(ns.Num(db.food))
    local clean = ns.WaterClean(t)
    head.clean:SetText(L("Vand %d %%", "Water %d%%"):format(clean))
    if W.mode ~= "small" and not ns.guest then -- a shorter bar when the numbers would run in under the buttons
        local used = max(U(120), ceil(head.title:GetStringWidth()) + U(28)) + U(8 + 14 + 5 + 14 + 5 + 14 + 8)
            + head.pearlIcon:GetWidth() + head.foodIcon:GetWidth() + 3 * (U(36) - U(10)) + U(14)
        for _, text in ipairs({ head.level, head.pearls, head.food, head.clean }) do used = used + ceil(text:GetStringWidth()) end
        head.bar.Set(db.xp / ns.NeedXP(db.level), ns.Clamp((W.headWide or U(520)) - used, U(24), U(90)), U(9), C.gold)
    end
    local c = clean < 55 and C.bad or clean < 80 and C.gold or C.good
    head.clean:SetTextColor(c[1], c[2], c[3])
    if W.mode == "small" then
        local text, worst = Care()
        cabinet.care:SetText(text or "")
        cabinet.care:SetTextColor(unpack(worst and (worst < 38 and C.bad or worst < 60 and C.gold) or C.soft))
    end
end

-- When the tank is small the cabinet has room for a plate with the jobs of the day
local function Plate()
    local p = cabinet.plate
    if not p then
        p = CreateFrame("Frame", nil, cabinet)
        p.box = ns.Box(p, { 0.17, 0.10, 0.065 }, { 0.09, 0.05, 0.03 }, C.woodLight)
        p.head = ns.Text(p, 14, C.gold)
        p.head:SetPoint("TOPLEFT", U(12), -U(9))
        p.rows = {}
        for i = 1, 3 do p.rows[i] = { ns.Text(p, 13), ns.Bar(p), ns.Text(p, 12, C.soft) } end
        cabinet.plate = p
        Paint()
    end
    local room = W.under or 0
    p:SetShown(room >= U(100) and not ns.guest)
    if not p:IsShown() then return end
    p:ClearAllPoints(); p:SetPoint("BOTTOMLEFT", U(10), U(12)); p:SetSize(cabinet:GetWidth() - U(20), U(98))
    p.head:SetText(L("Dagens opgaver", "Daily jobs"))
    local w = cabinet:GetWidth() - U(20)
    for i = 1, 3 do
        local job, r = ns.Jobs()[i], p.rows[i]
        local text, n, goal = ns.JobText(job)
        local y = U(12 + i * 21)
        r[1]:ClearAllPoints(); r[1]:SetPoint("TOPLEFT", U(12), -y); r[1]:SetText(text)
        r[1]:SetTextColor(unpack(job.done and C.good or C.text))
        r[2].Set(n / goal, U(110), U(9), job.done and C.good or C.water)
        r[2]:ClearAllPoints(); r[2]:SetPoint("TOPLEFT", w - U(190), -(y + U(3)))
        r[3]:ClearAllPoints(); r[3]:SetPoint("TOPLEFT", w - U(70), -y); r[3]:SetText(job.done and L("Klaret", "Done") or n .. "/" .. goal)
    end
end

local function FishingTarget()
    local id = ns.db.fishingTarget
    return not W.photo and not ns.guest and W.mode == "small" and id and ns.species[id] and id or nil
end

local function RouteStop()
    return W.mode == "small" and not W.photo and not ns.guest and ns.extras and ns.extras.RouteNext()
end

local function PinnedZone()
    return W.mode == "small" and not W.photo and not ns.guest and ns.extras and (RouteStop() or ns.extras.Pinned())
end

local function DrawFishingTarget()
    local id, pinned = FishingTarget(), PinnedZone()
    if not id and not pinned then if targetText then targetText:Hide() end; return end
    if not targetText then
        targetText = ns.Text(cabinet, 12, C.text)
        targetText:SetSpacing(2)
    end
    targetText:ClearAllPoints()
    targetText:SetPoint("TOPLEFT", cabinet, "TOPLEFT", U(10), -(U(10) + (W.toolHigh or 0)))
    targetText:SetWidth(max(1, cabinet:GetWidth() - U(20)))
    local header = pinned and (RouteStop() and L("Næste rutestop: %s", "Next route stop: %s")
        or L("Fastgjort farvand: %s", "Pinned waters: %s")):format(pinned)
    if not id then
        targetText:SetText(header)
        targetText:Show()
        return
    end
    local stamp, zone
    if ns.albumPlus then stamp, zone = ns.albumPlus.LastCatch(id) end
    if not stamp and not zone then
        for _, row in ipairs(ns.db.recent) do
            if row.id == id then zone = row.z; break end
        end
    end
    local last = stamp and ns.albumPlus.FormatDay(stamp) or nil
    if zone and zone ~= "?" then last = last and (zone .. " · " .. last) or zone end
    local nextGoal = ns.Goals(id)[ns.LookRank(id) + 1]
    local progress = nextGoal and L("%s/%s point til næste udseende", "%s/%s points to next look"):format(ns.Num(ns.Points(id)), ns.Num(nextGoal))
        or L("Alle udseender låst op", "All looks unlocked")
    local places = {}
    local fish = { id = id }
    for _, t in ipairs({ "F", "S" }) do
        if ns.Fits(fish, t) then
            places[#places + 1] = L("%s: %d ledige", "%s: %d free"):format(t == "F" and L("Fersk", "Fresh") or L("Salt", "Salt"), max(0, ns.Room(t)))
        end
    end
    targetText:SetText((header and (header .. "\n") or "") .. L("Målfisk: %s", "Target: %s"):format(ns.species[id].name) .. "\n"
        .. L("Senest: %s", "Latest: %s"):format(last or L("ingen nylig registrering", "no recent record")) .. "\n"
        .. progress .. " · " .. table.concat(places, " · "))
    targetText:Show()
end

local function DrawTools()
    local db, small, list = ns.db, W.mode == "small", {}
    local side
    local function Add(key, text, click, o)
        local b = TOOLS[key]
        if not b then b = ns.Button(tools); TOOLS[key] = b end
        b.want = b.Set(text, click, o)
        b:Show()
        list[#list + 1] = b
    end
    for _, b in pairs(TOOLS) do b:Hide() end
    if ns.guest then
        Add("feed", L("Giv en godbid", "Give a treat"), ns.visit.Treat, { tip = ns.guest.both and L("Din ven får besked, én gang om dagen.", "Your friend is told, once a day.") or nil })
        local old = not ns.guest.hearts and L("Din ven har en ældre version af GillMates.", "Your friend has an older version of GillMates.") or nil
        Add("heart", ns.guest.marks.liked and L("Hjerte sendt", "Heart sent") or L("Send et hjerte", "Send a heart"), ns.visit.Heart, { off = old ~= nil or ns.guest.marks.liked == true, tip = old })
        Add("book", L("Skriv en hilsen", "Write a greeting"), ns.visit.Write, { off = old ~= nil, tip = old or L("Den kommer i din vens gæstebog.", "It goes in your friend's guest book.") })
        if ns.guest.both then
            for _, t in ipairs({ "F", "S" }) do Add(t, ns.WaterName(t), function() ns.visit.Look(t) end, { lit = ns.guest.water == t }) end
        end
        Add("home", L("Gå hjem", "Go home"), function() ns.guest = nil; ns.Fire("size") end, { kind = "main" })
    elseif S.edit then
        local d = S.chosen and ns.Tank().decor[S.chosen]
        Add("done", L("Færdig", "Done"), function() S.edit, S.chosen = false, nil; DrawTools() end, { kind = "main" })
        if ns.sand.Steps() > 0 then Add("undo", L("Fortryd", "Undo"), function() ns.sand.Undo(); DrawTools() end, { tip = L("Ét skridt tilbage: pynt, sand og lager", "One step back: decorations, sand and storage") }) end
        if d then
            Add("flip", L("Vend", "Flip"), function() ns.sand.Remember(); d.f = not d.f or nil; local c = S.chosen; ns.Fire("decor"); S.chosen = c; DrawTools() end)
            Add("store", L("Læg på lager", "Put in storage"), function() ns.sand.Remember(); ns.StoreDecor(db.view, S.chosen); S.chosen = nil; DrawTools() end)
            if not ns.decorBy[d.k].plant then
                Add("stand", L("Nu: %s", "Now: %s"):format(ns.sand.StandName(d)), function() ns.sand.Remember(); ns.sand.SetStand(d); DrawTools() end, { tip = L("Skift, om pynten kan vælte, rejser sig igen eller står fast", "Choose whether it can tip over, rises again or stands firm") })
            end
        elseif ns.sand.Shaped() then
            Add("smooth", L("Glat sandet ud", "Smooth the sand"), function() ns.sand.Remember(); ns.sand.Smooth(); DrawTools() end, { tip = L("Sandet får sin første form igen", "The sand gets its first shape back") })
        end
    else
        local none = #db.fish == 0 -- before the first fish most buttons have nothing to do
        if not none then Add("feed", L("Fodr", "Feed"), function() S.Feed() end, { icon = not small and "fodr" or nil, tip = L("Eller klik i vandet", "Or click the water") }) end
        local n = #ns.Tank().pearls
        local full = n >= ns.MAX_SAND
        local function Pearls() Add("pearls", n == 1 and L("Saml 1 perle", "Gather 1 pearl") or full and L("Saml %d perler (fuldt)", "Gather %d pearls (full)"):format(n) or n > 0 and L("Saml %d perler", "Gather %d pearls"):format(n) or L("Ingen perler", "No pearls"), S.Gather,
            { off = n == 0, tip = full and L("Der kan højst ligge %d perler på sandet. Saml dem, så der kan komme flere.", "The sand holds at most %d pearls. Gather them so more can come."):format(ns.MAX_SAND) or L("Eller før musen hen over dem", "Or move the mouse over them") }) end
        local dig = false -- a job to dig needs the button, also before the first fish
        for i = 1, 3 do local job = ns.Jobs()[i]; if job.k == "dig" and not job.done then dig = true end end
        local arrange = not small and (not none or db.casts > 0 or dig)
        if arrange then Add("edit", L("Flyt pynt", "Arrange"), function() S.edit = true; S.Select(nil); ns.Say(L("Træk pynten på plads, eller træk i sandet for at forme det. Klik på et stykke pynt for at vende det eller lægge det væk.", "Drag decorations into place, or drag in the sand to shape it. Click a decoration to flip it or put it away.")); DrawTools() end, { icon = "flyt" }) end
        if small and (not none or n > 0) then Pearls() end
        for _, t in ipairs({ "F", "S" }) do
            Add(t, ("%s %d/%d"):format(small and (t == "F" and L("Fersk", "Fresh") or L("Salt", "Salt")) or ns.WaterName(t), ns.CountIn(t), ns.Size(t).fish), function() db.view = t; S.Select(nil); ns.Fire("size") end, { lit = db.view == t })
        end
        local pondTip = L("Et lille vindue, hvor dagens fangster samler sig, mens du fisker", "A small window that fills with the catches of this trip while you fish")
        if small then
            Add("pond", "Live Pond", ns.pond.Toggle, { tip = pondTip })
            Add("target", L("Målfisk", "Target"), function() W.OpenTab("album") end, { lit = FishingTarget() ~= nil })
            local nextPlace = RouteStop()
            if nextPlace then Add("routeDone", L("Stop besøgt", "Stop visited"), function() ns.extras.MarkStop(nextPlace) end) end
        else
            Add("show", L("Vis som", "View as"), function(b)
                local views = {}
                if not none then
                    views[1] = { L("Foto", "Photo"), function() W.Photo() end, { tip = L("Tag et billede uden knapper", "Take a picture without buttons") } }
                    views[2] = { L("Fordybelse", "Immersive"), function() W.Immerse(true) end, { tip = L("Kun akvariet. Klik på en fisk for at hilse, eller i vandet for at fodre. Luk med Escape.", "Just the aquarium. Click a fish to greet it or the water to feed. Exit with Escape.") } }
                    views[3] = { L("Megaakvarium", "Megaquarium"), function() ns.mega.Show() end }
                end
                views[#views + 1] = { "Live Pond", ns.pond.Toggle, { tip = pondTip } }
                if not none then views[#views + 1] = { L("Pausefisk", "Screensaver"), function() W.Rest(true) end, { tip = L("Fisk over hele skærmen med verden bagved. Musen går lige igennem. Luk med Escape.", "Fish across the whole screen with the world behind them. The mouse goes straight through. Close with Escape.") } } end
                ns.Menu(b, views, true)
            end, { icon = "vis", more = "op" })
            if n > 0 then Pearls() end -- last, so nothing moves when pearls come and go
            Add("panel", db.opts.panel and L("Skjul panel", "Hide panel") or L("Vis panel", "Show panel"), function() db.opts.panel = not db.opts.panel; W.Layout() end)
            side = table.remove(list)
        end
    end
    W.Keys()
    -- One row, with the button for the panel at the far right. Long words may need a second row.
    local room, high = W.toolWide or 500, U(small and 22 or 26)
    W.toolHigh = ns.Flow(list, tools, 0, 0, room - (side and side.want + U(5) or 0), high, U(5))
    if side then side:ClearAllPoints(); side:SetSize(side.want, high); side:SetPoint("TOPRIGHT", tools, "TOPLEFT", room, 0) end
    if S.edit ~= W.arranging then W.arranging = S.edit; W.Strip() end
    return W.toolHigh
end

-- Messages lie on the water for a while: across the top of the small window, in the lower left corner of the large one.
-- While you arrange, they leave the water: onto the wood under the buttons, or outside the window when there is no room.
local strip
local function Strip()
    local small = W.mode == "small"
    local on = win and message and message ~= "" and not W.photo and not W.resting and not W.immersive
        and (not small or GetTime() - messageAt < 7 and message ~= W.hello)
    if not on then if strip then strip:Hide() end return end
    if not strip then
        strip = CreateFrame("Frame", nil, win) -- not on the water itself, which cuts off what lies outside it
        strip:SetFrameLevel(water:GetFrameLevel() + 88)
        strip.box = ns.Box(strip, C.deep, C.woodLight, C.woodDark)
        strip.text = ns.Text(strip, 13)
        strip.text:SetSpacing(2)
        strip.text:SetPoint("TOPLEFT", U(8), -U(6))
    end
    local wide = ns.Size(ns.View()).w * S.k
    ns.SetFont(strip.text, small and 12 or 13)
    strip.text:SetWidth(0); strip.text:SetText(message)
    local want = small and wide - U(28) or min(ceil(strip.text:GetStringWidth()) + 2, floor(wide * 0.62))
    strip.text:SetWidth(want)
    strip:ClearAllPoints()
    local high = ceil(strip.text:GetStringHeight()) + U(12)
    strip:SetSize(want + U(16), high)
    if small then strip:SetPoint("TOP", water, "TOP", 0, -U(6))
    elseif not S.edit then strip:SetPoint("BOTTOMLEFT", water, "BOTTOMLEFT", U(8), U(8))
    else
        local wood = (W.under or 0) - (cabinet.plate and cabinet.plate:IsShown() and U(102) or 0)
        if wood >= high + U(4) then strip:SetPoint("TOPLEFT", tools, "TOPLEFT", 0, -((W.toolHigh or 0) + U(8)))
        elseif (win:GetBottom() or 0) > high + U(6) then strip:SetPoint("TOPLEFT", win, "BOTTOMLEFT", U(8), -U(4))
        else strip:SetPoint("BOTTOMLEFT", win, "TOPLEFT", U(8), U(4)) end
    end
    strip:Show()
end
W.Strip = Strip
-- While the window is closed the last few wait, and are shown one after another the next time it opens.
-- A message worth reading (a finished job, a prize, a new look) is not talked over: what comes meanwhile waits its turn.
local unseen, kept = {}, {}
local held, later -- the shown message is one to keep; the latest ordinary line waiting behind it
local HOLD = 5
local function Queue(text)
    for i = #unseen, 1, -1 do if unseen[i] == text then table.remove(unseen, i) end end
    unseen[#unseen + 1] = text
    if #unseen > 4 then
        local drop = 1
        for i = #unseen - 1, 1, -1 do if not kept[unseen[i]] then drop = i end end
        table.remove(unseen, drop)
    end
end
local function Say(text, keep)
    if keep then kept[text] = true end
    if not (win and win:IsShown()) then Queue(text) return end
    if held and message and GetTime() - messageAt < HOLD then
        if keep then Queue(text) else later = text end
        return
    end
    message, messageAt, held = text, GetTime(), keep
    Strip()
end
local function Due() return message and GetTime() - messageAt > ((unseen[1] or later) and (held and HOLD or 6) or 14) end
local function Following()
    message, held = nil, nil
    local text = table.remove(unseen, 1)
    if text then Say(text, kept[text]) return end
    text, later = later, nil
    if text then Say(text) else Strip() end
end
ns.On("say", Say)

---------------------------------------------------------------- one step back
-- Escape first leaves what was opened inside the window: arranging, a fish card, a species, a visit. Then it closes the window.
local function Step()
    if ns.MenuShown() then return ns.CloseMenu end
    if not W.IsShown() or W.photo or W.resting then return end
    if S.edit and S.chosen then return function() S.chosen = nil; DrawTools() end end
    if S.edit then return function() S.edit, S.chosen = false, nil; W.Layout() end end
    if W.mode == "big" and ns.db.opts.panel then
        if W.card then return function() S.Select(nil) end end
        if not ns.guest then
            if ns.extras.CanGoBack() then return ns.extras.Back end
            if W.tab == "album" and (ns.albumPlus.selected or ns.albumPlus.suggest) then return ns.albumPlus.Close end
        end
    end
    if ns.guest then return function() ns.guest = nil; ns.Fire("size") end end
end
function W.Keys()
    if not win or W.immersive then W.catching = nil return end -- the immersive view looks after Escape itself
    local on = not InCombatLockdown() and Step() ~= nil
    if on == (W.catching == true) then return end
    W.catching = on
    ns.CatchEscape(win, on and function()
        local back = Step()
        if back then back() end
        W.Keys()
    end)
end
-- In a fight an addon may not decide which keys go on to the game, so it lets go of them all before it begins.
function W.DropKeys() if win and W.catching then W.catching = nil; ns.CatchEscape(win) end end

---------------------------------------------------------------- panel
local function DrawPage(keep)
    if not panel or not panel:IsShown() then return end
    local wide, now = 0, ns.TabOf(W.tab)
    for _, t in ipairs(ns.TABS) do
        local b = panel.tabs[t[1]]
        b:SetShown(not ns.guest)
        local new = t[1] == "besoeg" and ns.visit.Unseen() or 0
        b.want = b.Set(L(t[2], t[3]) .. (new > 0 and " (" .. new .. ")" or ""), function() S.Select(nil); W.tab = t[1]; ns.Fire("tab", t[1]); DrawPage() end,
            { lit = now == t[1] and not W.card, icon = t[4], stack = true })
        wide = wide + b.want
        if t[1] == "besoeg" then W.newGuests = new end
    end
    local inner = panel:GetWidth() - U(20)
    local gap, x = U(3), U(10)
    local extra = (inner - wide - gap * (#ns.TABS - 1)) / #ns.TABS
    for i, t in ipairs(ns.TABS) do
        local b = panel.tabs[t[1]]
        local w = i == #ns.TABS and U(10) + inner - x or floor(b.want + extra)
        b:ClearAllPoints(); b:SetSize(w, U(44)); b:SetPoint("TOPLEFT", x, -U(10))
        x = x + w + gap
    end
    local f = W.card and ns.FishBy(W.card)
    if not f then W.card = nil end
    local key = W.card and "card" .. W.card or ns.guest and "visit" or W.tab
    local rows
    if ns.guest and ns.visit.Rows then
        rows = W.card and ns.visit.Card(f) or ns.visit.Rows()
    else
        rows = W.card and not ns.guest and ns.Card(f) or ns.pages[W.tab]()
    end
    list.Set(rows, keep and W.shownPage == key)
    if head.help.click then head.help.Set("?", head.help.click, { tip = head.help.tip, lit = W.tab == "guide" and not W.card and not ns.guest }) end
    W.shownPage = key
    W.Keys()
end

function W.OpenTab(key)
    if ns.guest or W.photo or W.immersive or not ns.pages[key] then return false end
    S.Select(nil)
    W.tab, W.card = key, nil
    ns.Fire("tab", key)
    ns.db.opts.panel = true
    W.Show("big")
    DrawPage()
    return true
end

ns.On("page", function() DrawPage(true) end)
ns.On("fishingTarget", function()
    if win and W.mode == "small" and not W.photo then W.Layout() end
    DrawPage(true)
end)
local dirty = true
local dirtyPage = false -- the numbers on top change all the time, the long lists only when fish or decorations do
for _, e in ipairs({ "stats", "jobs", "pearl", "feeder", "crab" }) do ns.On(e, function() dirty = true end) end
for _, e in ipairs({ "fish", "decor", "gear", "catch", "grown" }) do ns.On(e, function() dirty, dirtyPage = true, true end) end
ns.On("select", function(f, time)
    if time or W.immersive then return end
    W.card = f and f.u or nil
    if f and win and W.mode == "big" and not ns.db.opts.panel then ns.db.opts.panel = true; W.Layout() else DrawPage() end
end)
ns.On("chosen", function() DrawTools() end)
ns.On("size", function() if win then W.Layout() end end)

---------------------------------------------------------------- layout
function W.Layout()
    if not win then return end
    local small, db = W.mode == "small" and not W.immersive, ns.db
    local bare = W.photo or W.immersive
    ns.CheckFont()
    Paint()
    S.glass = W.resting and db.opts.glass / 100 or 1
    local z = W.resting and ns.SIZES[5] or W.photoView or ns.Size(ns.View())
    S.k = W.resting and ceil(max(physW / z.w, physH / z.h))
        or W.immersive and max(1, min(floor(physW / z.w), floor(physH / z.h)))
        or W.photo and max(1, min(floor(physW / z.w), floor((physH - U(138)) / z.h)))
        or small and db.opts.small or BigZoom()
    S.small = small
    local k = S.k
    local ww, wh = z.w * k, z.h * k
    local edge = small and max(3, k * 2) or k * 3
    local show = not small and not bare and db.opts.panel
    local left = max(ww + edge * 2, small and 0 or U(520))
    if small then left = max(left, U(330)) end
    W.toolWide = left - U(16)
    head:SetShown(not bare); tools:SetShown(not bare); panel:SetShown(show); cabinet:SetShown(not bare)
    local th = DrawTools()
    local hh = U(small and 26 or 36)
    cabinet.care:SetShown(small and Care() ~= nil)
    Strip()
    local under = th + U(small and (Care() and 28 or 12) or 22) + (FishingTarget() and U(66) or 0) + (PinnedZone() and U(22) or 0)
    local height = hh + wh + edge * 2 + under
    if show then height = max(height, U(560)) end
    if bare then height, left, hh, edge = wh, ww, 0, 0 end
    under = height - hh - wh - edge * 2
    W.headWide = left
    win:SetSize(left + (show and U(PANEL) or 0), height)
    if not bare and show ~= W.sided then W.sided = show; Inside() end

    head:ClearAllPoints(); head:SetPoint("TOPLEFT"); head:SetSize(left, max(1, hh))
    head.title:SetShown(not small)
    head.title:SetText(ns.guest and L("På besøg hos %s", "Visiting %s"):format(ns.guest.name) or "GillMates")
    head.level:ClearAllPoints()
    head.level:SetPoint("LEFT", head, "LEFT", small and U(10) or max(U(120), ceil(head.title:GetStringWidth()) + U(28)), 0)
    head.bar:SetShown(not small)
    head.pearlIcon:ClearAllPoints()
    head.pearlIcon:SetPoint("LEFT", small and head.level or head.bar, "RIGHT", U(14), 0)
    head.grow.want = head.grow.Set(small and "+" or "–", function() W.auto = nil; W.SetMode(small and "big" or "small") end, { tip = small and L("Stort vindue", "Large window") or L("Lille vindue", "Small window") })
    head.shut.Set("×", function() W.auto = nil; W.Hide() end, { tip = L("Luk", "Close") })
    local bs = max(1, hh - U(10))
    head.shut:SetSize(bs, bs); head.shut:ClearAllPoints(); head.shut:SetPoint("RIGHT", -U(6), 0)
    head.grow:SetSize(bs, bs); head.grow:ClearAllPoints(); head.grow:SetPoint("RIGHT", head.shut, "LEFT", -U(4), 0)
    head.help:SetShown(not small and not ns.guest)
    head.help.Set("?", function() if W.tab == "guide" and db.opts.panel and not W.card then W.OpenTab("fisk") else W.OpenTab("guide") end end, { tip = L("Guide", "Guide"), lit = show and W.tab == "guide" and not W.card })
    head.help:SetSize(bs, bs); head.help:ClearAllPoints(); head.help:SetPoint("RIGHT", head.grow, "LEFT", -U(4), 0)

    rim:ClearAllPoints(); rim:SetSize(ww + edge * 2, wh + edge * 2)
    rim:SetPoint("TOPLEFT", floor((left - ww - edge * 2) / 2), -hh)
    rim.Draw(k, edge, small)
    water:ClearAllPoints(); water:SetPoint("TOPLEFT", rim, "TOPLEFT", edge, -edge)
    win.wall:ClearAllPoints(); win.wall:SetPoint("TOPLEFT", 0, -hh); win.wall:SetSize(left, wh + edge * 2)
    win.wall:SetShown(not bare)
    if not bare then
        cabinet:ClearAllPoints(); cabinet:SetPoint("TOPLEFT", 0, -(hh + wh + edge * 2)); cabinet:SetSize(left, under)
        DrawCabinet(left, under, max(2, floor(k * 0.7)))
        tools:ClearAllPoints(); tools:SetPoint("TOPLEFT", cabinet, "TOPLEFT", U(8), -U(small and 7 or 11)); tools:SetSize(W.toolWide, th)
    end
    if small then cabinet.care:ClearAllPoints(); cabinet.care:SetPoint("TOPLEFT", cabinet, "TOPLEFT", U(10), -(U(9) + th)) end
    if show then
        panel:ClearAllPoints(); panel:SetPoint("TOPLEFT", left, 0); panel:SetSize(U(PANEL), height)
        local top = U(ns.guest and 10 or 62)
        list:ClearAllPoints(); list:SetPoint("TOPLEFT", U(10), -top); list.Resize(U(PANEL) - U(20), height - top - U(10))
    end
    if W.resting then
        win:ClearAllPoints()
        win:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", floor((physW - left) / 2), 0)
    elseif W.immersive then
        win:ClearAllPoints()
        win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", round((physW - left) / 2), round((physH + height) / 2))
    end
    S.label.high = U(18)
    W.under = not small and not bare and under - th - U(16) or 0
    Plate()
    if S.edit then Strip() end
    DrawFishingTarget()
    S.Draw()
    if ns.Intro then ns.Intro.Draw() end
    Stats()
    DrawPage(true)
end

-- The mouse wheel over the water
function W.Zoom(d)
    if not win or W.photo or W.photoOptions or W.immersive or W.resting then return end
    local o = ns.db.opts
    if W.mode == "small" then
        local to = ns.Clamp(o.small + d, 1, 4)
        if to == o.small then return end
        o.small = to
    else
        local now = BigZoom()
        local to = ns.Clamp(now + d, 2, ns.MaxZoom())
        if to == now then return end
        o.zoom = to
    end
    W.Layout()
    PlaceSaved()
end

function W.SetMode(mode)
    if W.photoOptions or W.immersive then return end
    if not win or W.resting then W.mode = mode return end
    S.edit, S.chosen = false, nil
    W.mode = mode
    W.Layout()
    PlaceSaved()
end

---------------------------------------------------------------- photo
local function EndPhoto(restore)
    if not W.photoOptions then return end
    W.photo, W.photoOptions, W.photoView = nil, nil, nil
    if photoTools then photoTools:Hide() end
    if photoMatte then photoMatte:Hide() end
    if photoText then photoText:Hide() end
    if ns.extras then ns.extras.HideEditor() end
    win:SetFrameStrata("MEDIUM")
    water:EnableMouse(true)
    if restore and win:IsShown() then W.Layout(); PlaceSaved() end
end

local function PhotoFish(options, advance)
    local fish = ns.InTank(ns.View())
    if #fish == 0 then return end
    for i, f in ipairs(fish) do
        if f.u == options.fish then return fish[advance and i % #fish + 1 or i] end
    end
    return fish[1]
end

local function PhotoView(options)
    local tank = ns.Size(ns.View())
    local width, height, x, y = tank.w, tank.h, tank.x, tank.y
    if options.mode == "square" then
        width = min(width, height)
        x = x + floor((tank.w - width) / 2)
    elseif options.mode == "fish" then
        local f = PhotoFish(options)
        if f then
            options.fish = f.u
            local q = S.kit.Body(f)
            local m = ns.Shape(ns.FormOf(f), ns.Stage(f))
            width, height = min(width, max(84, 2 * m.half + 22)), min(height, max(62, m.up + m.down + 25))
            x = ns.Clamp(round(q.x - width / 2), tank.x, tank.x + tank.w - width)
            y = ns.Clamp(round(q.y - height / 2), tank.y, tank.y + tank.h - height)
        end
    end
    return { x = x, y = y, r = x + width, w = width, h = height }
end

-- A line of the player's own at the bottom of the picture
local function DrawPhotoText()
    local options = W.photoOptions
    if not options or not options.text then if photoText then photoText:Hide() end return end
    if not photoText then
        photoText = CreateFrame("Frame", nil, water)
        photoText:SetFrameLevel(water:GetFrameLevel() + 95)
        photoText.back = photoText:CreateTexture(nil, "BACKGROUND")
        photoText.back:SetAllPoints()
        photoText.back:SetColorTexture(0.02, 0.09, 0.11, 0.72)
        photoText.text = ns.Text(photoText, 20, C.gold)
        photoText.text:SetPoint("CENTER")
    end
    local width = W.photoView.w * S.k
    photoText.text:SetWidth(width - U(24)); photoText.text:SetText(options.text)
    photoText:ClearAllPoints(); photoText:SetPoint("BOTTOM", water, "BOTTOM", 0, U(10))
    photoText:SetSize(min(width - U(8), ceil(photoText.text:GetStringWidth()) + U(24)), ceil(photoText.text:GetStringHeight()) + U(12))
    photoText:Show()
end
function W.PhotoText()
    local options = W.photoOptions
    if not options or options.taking then return end
    local f = options.mode == "fish" and PhotoFish(options)
    local value = options.text or f and ns.FishName(f) .. (f.w and " · " .. ns.Weight(f.w) or "") or ""
    ns.extras.EditText(L("Tekst på billedet", "Caption on the picture"), value, 60, function(text)
        if W.photoOptions ~= options then return end
        options.text = text
        DrawPhotoText()
    end, "TOOLTIP")
end

local function DrawPhotoTools()
    local options = W.photoOptions
    if not options or options.taking then photoTools:Hide(); return end
    local buttons = {}
    local function Add(key, text, click, state)
        local button = photoButtons[key]
        if not button then button = ns.Button(photoTools, 12); photoButtons[key] = button end
        button.want = button.Set(text, click, state)
        button:Show()
        buttons[#buttons + 1] = button
    end
    local function Mode(mode)
        options.mode = mode
        W.PhotoReframe()
    end
    local function Toggle(key)
        options[key] = not options[key]
        if S.RefreshPhoto then S.RefreshPhoto() end
        DrawPhotoTools()
    end
    for _, button in pairs(photoButtons) do button:Hide() end
    Add("full", L("Hele akvariet", "Full tank"), function() Mode("full") end, { lit = options.mode == "full" })
    Add("square", L("Kvadrat", "Square"), function() Mode("square") end, { lit = options.mode == "square" })
    local fish = PhotoFish(options)
    local title = options.mode == "fish" and fish and ns.FishName(fish) or L("Fotokomposition", "Photo composition")
    if options.saved then title = title .. " · " .. L("Gemt i Screenshots", "Saved to Screenshots") end
    photoTools.status:SetText(title)
    Add("fish", L("Nærbillede", "Close-up"), function() Mode("fish") end, { lit = options.mode == "fish", off = not fish })
    if options.mode == "fish" and fish then
        Add("next", L("Næste fisk", "Next fish"), function()
            options.fish = PhotoFish(options, true).u
            W.PhotoReframe()
        end, { tip = ns.FishName(fish) })
        Add("center", L("Centrér igen", "Recenter"), W.PhotoReframe)
    end
    Add("freeze", L("Frys", "Freeze"), function() Toggle("freeze") end, { lit = options.freeze })
    Add("bubbles", L("Bobler", "Bubbles"), function() Toggle("bubbles") end, { lit = options.bubbles })
    Add("particles", L("Effekter", "Effects"), function() Toggle("particles") end, { lit = options.particles })
    Add("weather", L("Vejr", "Weather"), function() Toggle("weather") end, { lit = options.weather })
    Add("text", L("Tekst", "Caption"), W.PhotoText, { lit = options.text ~= nil })
    Add("capture", L("Tag foto", "Take photo"), W.TakePhoto, { kind = "main" })
    Add("close", L("Luk", "Close"), function() EndPhoto(true) end)
    local width = min(physW - U(24), U(560))
    photoTools.status:SetWidth(width - U(16))
    local h = ns.Flow(buttons, photoTools, U(8), U(25), width - U(16), U(24), U(5))
    photoTools:SetSize(width, h + U(32))
    photoTools:Show()
end

function W.PhotoReframe()
    if not W.photoOptions or W.photoOptions.taking then return end
    W.photoView = PhotoView(W.photoOptions)
    W.Layout()
    local w, h = win:GetSize()
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", round((physW - w) / 2), round((physH + h) / 2 + U(27)))
    if S.RefreshPhoto then S.RefreshPhoto() end
    DrawPhotoText()
    DrawPhotoTools()
end

function W.TakePhoto()
    local options = W.photoOptions
    if not options or options.taking then return end
    if not Screenshot then ns.Say(L("WoW kan ikke tage et skærmbillede her.", "WoW cannot take a screenshot here.")); return end
    options.taking = true
    ns.extras.HideEditor()
    photoTools:Hide()
    ns.Tip()
    C_Timer.After(0.25, function()
        if W.photoOptions ~= options or not win:IsShown() then return end
        Screenshot()
        C_Timer.After(0.6, function()
            if W.photoOptions ~= options then return end
            options.taking, options.saved = nil, true
            DrawPhotoTools()
            ns.Say(L("Billedet ligger i mappen Screenshots.", "The picture is in the Screenshots folder."))
        end)
    end)
end

function W.Photo()
    if W.photo or W.immersive or not win or not win:IsShown() then return end
    local selected = W.card
    S.Select(nil)
    S.edit, S.chosen = false, nil
    W.photo, W.photoOptions = true, { mode = "full", fish = selected, freeze = true, bubbles = true, particles = true, weather = true }
    if not photoTools then
        photoMatte = CreateFrame("Frame", nil, UIParent)
        photoMatte:SetAllPoints(UIParent)
        photoMatte:SetFrameStrata("FULLSCREEN")
        local background = ns.Fill(photoMatte, C.ink, "BACKGROUND")
        background:SetAllPoints()
        photoTools = CreateFrame("Frame", nil, win)
        photoTools:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, U(12))
        photoTools:SetFrameLevel(win:GetFrameLevel() + 100)
        photoTools.box = ns.Box(photoTools, C.deep, C.woodLight, C.woodDark)
        photoTools.status = ns.Text(photoTools, 12, C.gold)
        photoTools.status:SetPoint("TOPLEFT", U(8), -U(5))
        photoTools.status:SetWordWrap(false)
        photoButtons = {}
    end
    win:SetFrameStrata("FULLSCREEN_DIALOG")
    photoMatte:Show()
    water:EnableMouse(false)
    W.PhotoReframe()
end

---------------------------------------------------------------- pause fish: the whole screen is an aquarium with the world behind it
-- The mouse goes straight through, so you can ride on. Ends with Escape, the little cross, a fight or the same command again.
local out
local function Rested() -- everything as it was
    W.resting, W.photo = nil, nil
    win:SetFrameStrata("MEDIUM")
    S.water:EnableMouse(true)
    out:Hide()
end
function W.Rest(on, why)
    if on == nil then on = not W.resting end
    if on == (W.resting ~= nil) then return end
    if on then
        if W.photo or W.immersive or InCombatLockdown() then return end
        local before = W.IsShown() and W.mode or false
        W.auto = nil
        W.Show("big")
        S.Select(nil)
        W.resting, W.photo = { before = before, why = why }, true
        if not out then
            out = CreateFrame("Frame", nil, win)
            out:SetFrameStrata("HIGH")
            out:SetSize(U(28), U(28)); out:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -U(6), -U(6))
            out.shut = ns.Button(out, 14)
            out.shut:SetSize(U(28), U(28)); out.shut:SetPoint("CENTER")
        end
        out.shut.Set("×", function() W.Rest(false) end, { tip = L("Luk pausefisk", "Close the screensaver") })
        out:Show()
        win:SetFrameStrata("BACKGROUND")
        S.water:EnableMouse(false)
        W.Layout()
    else
        local before = W.resting.before
        Rested()
        if before then W.mode = before; W.Layout(); PlaceSaved() else W.Hide() end
    end
end

---------------------------------------------------------------- immersive aquarium
local function EndImmersive(restore)
    local previous = W.immersive
    if not previous then return end
    W.immersive = nil
    immersiveMatte:Hide()
    ns.CatchEscape(win)
    win:SetFrameStrata("MEDIUM")
    W.mode = previous.mode
    if restore and previous.shown then
        S.Select(nil)
        W.card = previous.card
        W.Layout()
        PlaceSaved()
    elseif restore then
        W.Hide()
    end
end

function W.Immerse(on)
    if on == nil then on = not W.immersive end
    if not on then EndImmersive(true); return end
    if W.immersive or W.photo or InCombatLockdown() then return end
    local previous = { shown = W.IsShown(), mode = W.mode, card = W.card }
    if not previous.shown then W.Show("big") end
    W.auto = nil
    S.edit, S.chosen = false, nil
    S.Select(nil)
    W.immersive = previous
    if not immersiveMatte then
        immersiveMatte = CreateFrame("Frame", nil, UIParent)
        immersiveMatte:SetAllPoints(UIParent)
        immersiveMatte:SetFrameStrata("FULLSCREEN")
        immersiveMatte:EnableMouse(true)
        local backdrop = ns.Fill(immersiveMatte, { 0.008, 0.015, 0.019 }, "BACKGROUND")
        backdrop:SetAllPoints()
    end
    if toast then toast:Hide() end
    ns.Tip()
    immersiveMatte:Show()
    win:SetFrameStrata("FULLSCREEN_DIALOG")
    ns.CatchEscape(win, function() W.Immerse(false) end)
    W.Layout()
end

---------------------------------------------------------------- giving a name
local function Ask(question, value, letters, done, word)
    if not naming then
        naming = CreateFrame("Frame", nil, panel)
        naming:SetFrameLevel(panel:GetFrameLevel() + 40)
        naming:EnableMouse(true)
        naming.box = ns.Box(naming, C.deep, C.gold, C.woodDark)
        naming.text = ns.Text(naming, 13)
        naming.text:SetPoint("TOPLEFT", U(12), -U(10))
        naming.edit = CreateFrame("EditBox", nil, naming)
        naming.edit:SetAutoFocus(false)
        naming.edit:SetMaxLetters(24)
        ns.SetFont(naming.edit, 15)
        naming.edit:SetTextColor(1, 1, 1)
        naming.edit:SetPoint("TOPLEFT", U(12), -U(32))
        local under = ns.Fill(naming.edit, C.ink, "BACKGROUND", 3)
        under:SetAllPoints()
        naming.ok, naming.no = ns.Button(naming), ns.Button(naming)
        naming.edit:SetScript("OnEscapePressed", function() naming:Hide() end)
        naming.edit:SetScript("OnEnterPressed", function() naming.ok.click() end)
    end
    naming:ClearAllPoints(); naming:SetPoint("TOPLEFT", panel, "TOPLEFT", U(10), -U(90)); naming:SetSize(U(PANEL - 20), U(100))
    naming.edit:SetSize(U(PANEL - 44), U(24))
    naming.text:SetText(question)
    naming.edit:SetMaxLetters(letters)
    naming.edit:SetText(value)
    local function Done()
        local name = naming.edit:GetText():gsub("[|\n]", ""):match("^%s*(.-)%s*$")
        naming:Hide()
        done(name)
    end
    local a = naming.ok.Set(word or L("Gem", "Save"), Done, { kind = "main" })
    local b = naming.no.Set(L("Fortryd", "Cancel"), function() naming:Hide() end)
    naming.ok:ClearAllPoints(); naming.ok:SetSize(a, U(24)); naming.ok:SetPoint("TOPLEFT", U(12), -U(64))
    naming.no:ClearAllPoints(); naming.no:SetSize(b, U(24)); naming.no:SetPoint("LEFT", naming.ok, "RIGHT", U(6), 0)
    naming:Show()
    naming.edit:SetFocus()
end
W.Ask = Ask
ns.On("select", function(_, time) if naming and not time then naming:Hide() end end) -- the box belongs to the fish it was opened for
ns.On("rename", function(f)
    Ask(L("Hvad skal fisken hedde?", "What is this fish called?"), f.name or "", 24, function(name)
        f.name = name ~= "" and name ~= ns.species[f.id].name and name or nil
        S.label.u = nil
        ns.Fire("fish")
        ns.Eggs.Named(f)
    end)
end)
ns.On("askvisit", function()
    Ask(L("Hvem vil du besøge?", "Who do you want to visit?"), "", 60, function(name) if name ~= "" then ns.visit.Ask(name) end end)
    naming.ok.want = naming.ok.Set(L("Besøg", "Visit"), naming.ok.click, { kind = "main" })
    naming.ok:SetWidth(naming.ok.want)
end)

---------------------------------------------------------------- the card for a new living fish
-- Straight to one fish, wherever it lives
function W.OpenFish(f)
    if W.photo or W.immersive or not ns.FishBy(f.u) then return end
    if W.resting then W.Rest(false) end
    W.auto, ns.guest = nil, nil
    if f.tank then ns.db.view = f.tank end
    ns.db.opts.panel = true
    W.Show("big")
    ns.Fire("size")
    S.Select(f.u)
end

local queue = {}
local fighting -- "Hide in combat" is on and there is a fight: the cards wait
local function NextToast()
    if fighting then return end
    local e = table.remove(queue, 1)
    if not e then return end
    if not toast then
        toast = CreateFrame("Button", nil, UIParent)
        toast:SetIgnoreParentScale(true)
        toast:SetScale(768 / physH)
        toast:SetFrameStrata("HIGH")
        toast:SetPoint("TOP", UIParent, "TOP", 0, -U(120))
        toast.box = ns.Box(toast, C.deep, C.woodLight, C.woodDark, 3)
        toast.pic = CreateFrame("Frame", nil, toast)
        toast.pic:SetPoint("LEFT", U(10), 0)
        toast.pic:SetClipsChildren(true)
        local b = ns.Fill(toast.pic, { 0.055, 0.21, 0.26 }, "BACKGROUND", 3)
        b:SetAllPoints()
        toast.fish = ns.NewFish(toast.pic)
        toast.top, toast.name, toast.sub = ns.Text(toast, 12, C.soft), ns.Text(toast, 15), ns.Text(toast, 12, C.soft)
        toast.name:SetWordWrap(false); toast.name:SetWidth(U(200))
        toast.hint = ns.Text(toast, 12, C.gold)
        toast:SetScript("OnClick", function()
            local f = toast.about
            toast.left = 0
            if toast.action then toast.action() return end
            if f.u then W.OpenFish(f) elseif ns.albumPlus and not W.photo and not W.immersive then ns.guest = nil; ns.albumPlus.Open(f.id, f.look) else W.Show() end
        end)
        toast:SetScript("OnUpdate", function(_, dt)
            toast.left = toast.left - dt
            toast:SetAlpha(ns.Clamp(min(toast.left, toast.life - toast.left) * 3, 0, 1))
            if toast.left <= 0 then toast:Hide(); NextToast() end
        end)
    end
    local f, r = e.f, ns.FishRank(e.f)
    local c = ns.RANKS[r]
    local style = ns.FishStyle(f)
    local minW, minH = ns.PortraitMinimum(f.id, style)
    local picW, picH = max(U(92), minW), max(U(54), minH)
    local hint = e.hint or f.u and #ns.db.fish <= 3 -- until the first few have shown that the card can be clicked
    toast.about, toast.action, toast.entry = f, e.click, e
    local h, textX = max(U(hint and 92 or 74), picH + U(20)), picW + U(20)
    toast:SetSize(textX + U(208), h)
    toast.pic:SetSize(picW, picH)
    for i, text in ipairs({ toast.top, toast.name, toast.sub, toast.hint }) do
        text:ClearAllPoints()
        text:SetPoint("TOPLEFT", textX, -floor((h - U(hint and 92 or 74)) / 2) - U(({ 11, 27, 47, 66 })[i]))
    end
    toast.hint:SetText(e.hint or hint and L("Klik for at se fisken", "Click to see the fish") or "")
    ns.Portrait(toast.fish, f.id, style, toast.pic, nil, nil, nil, nil, f.u and ns.Growing(f) or nil)
    toast.top:SetText(e.top or f.newSpecies and ns.species[f.id].mystery and L("Mystisk fisk", "Mystery fish") or f.newSpecies and L("En helt ny art!", "A brand new species!") or r > 3 and L("Hold da op!", "Wow!") or L("Den er levende!", "It's alive!"))
    if f.newSpecies then toast.top:SetTextColor(unpack(C.gold)) else toast.top:SetTextColor(unpack(C.soft)) end
    toast.name:SetText(e.name or ns.FishName(f)); toast.name:SetTextColor(c[2], c[3], c[4])
    toast.sub:SetText(e.sub or ns.SkinName(ns.Worn(f)) .. (r > 1 and " · " .. ns.RarityName(r) or "") .. (f.w and " · " .. ns.Weight(f.w) or "") .. (f.tank and "" or L(" · fuldt, i reserven", " · full, in the reserve")))
    local wide = U(200)
    for _, text in ipairs({ toast.top, toast.sub, toast.hint }) do wide = max(wide, ceil(text:GetStringWidth())) end
    toast:SetSize(textX + wide + U(8), h)
    toast.life = e.life or r > 3 and 8 or 5
    toast.left = toast.life
    toast:Show()
end
-- Cards by importance: 0 a tip, 1 ordinary, 2 trophy, new species, target or reward, 3 the very first fish.
-- When the queue is full, an important card takes the place of a lesser one and is never the one dropped.
ns.Toast = function(e)
    if W.immersive or not ns.db.opts.toast then return end
    if ns.db.opts.calm and not e.top and not e.f.newSpecies and ns.FishRank(e.f) < 3 then return end
    e.prio = e.prio or 1
    if #queue > 3 then
        local low
        for i = #queue, 1, -1 do
            if queue[i].prio < 2 and (queue[i].prio < e.prio or e.prio >= 2) and (not low or queue[i].prio < queue[low].prio) then low = i end
        end
        if low then table.remove(queue, low) elseif e.prio < 2 then return end
    end
    local at = #queue + 1
    while at > 1 and queue[at - 1].prio < e.prio do at = at - 1 end
    table.insert(queue, at, e)
    if toast and toast:IsShown() and toast.entry.prio == 0 and e.prio > 0 then -- a catch comes before a tip
        toast:Hide()
        queue[#queue + 1] = toast.entry
    end
    if not toast or not toast:IsShown() then NextToast() end
end

-- Most catches do not stay. They still count, and a small line says for what.
local ticker
function W.Fight(on)
    fighting = on or nil
    if not on then if not toast or not toast:IsShown() then NextToast() end return end
    if ticker then ticker:Hide() end
    if toast and toast:IsShown() then
        toast:Hide()
        if toast.left > 1 then table.insert(queue, 1, toast.entry) end -- it was not read yet, so it comes back
    end
end
local function CatchText(id, n)
    local goal, name = ns.Goals(id)[ns.LookRank(id) + 1], ns.species[id].name
    if not goal then return L("%s +%d · alle udseender er dine", "%s +%d · all looks are yours"):format(name, n) end
    local l = ns.LOOKS[ns.LookRank(id) + 1]
    return L("%s +%d · %s af %s point til %s", "%s +%d · %s of %s points to %s"):format(name, n, ns.Num(ns.Points(id)), ns.Num(goal), L(l[1], l[2]))
end
-- The Megaquarium and the immersive view cover the cards, so a catch is told there with the small line on top
local function Full() return W.immersive ~= nil or GillMatesMegaAquarium and GillMatesMegaAquarium:IsShown() end
local function Line(text)
    if not ticker then
        ticker = CreateFrame("Frame", nil, UIParent)
        ticker:SetIgnoreParentScale(true)
        ticker:SetScale(768 / physH)
        ticker:SetPoint("TOP", UIParent, "TOP", 0, -U(120))
        ticker.box = ns.Box(ticker, C.deep, C.woodLight, C.woodDark, 3)
        ticker.text = ns.Text(ticker, 13)
        ticker.text:SetPoint("CENTER")
        ticker:SetScript("OnUpdate", function(_, dt)
            ticker.left = ticker.left - dt
            ticker:SetAlpha(ns.Clamp(min(ticker.left, ticker.life - ticker.left) * 4, 0, 1))
            if ticker.left <= 0 or not Full() and toast and toast:IsShown() then ticker:Hide() end
        end)
    end
    ticker:SetFrameStrata(Full() and "TOOLTIP" or "HIGH")
    ticker.text:SetText(text)
    ticker:SetSize(ceil(ticker.text:GetStringWidth()) + U(28), U(30))
    ticker.life = Full() and 5 or 3
    ticker.left = ticker.life
    ticker:Show()
end
local function Answer(id, n, pearls, food, where)
    local o = ns.db.opts
    if not o.ticker then return end
    local text = CatchText(id, n)
    if pearls and pearls > 0 then text = text .. (pearls == 1 and L(" · +1 perle", " · +1 pearl") or L(" · +%d perler", " · +%d pearls"):format(pearls)) end
    text = text .. (where or "")
    local full = Full()
    if not full and W.IsShown() then
        if not ns.guest and not W.photo and not W.resting then
            S.Splash()
            Say((food or n) > 0 and text .. L(" · +%d foder", " · +%d food"):format(food or n) or text)
        end
        return
    end
    -- Live Pond already shows every catch
    if o.calm or fighting or not full and (toast and toast:IsShown() or GillMatesLivePond and GillMatesLivePond:IsShown()) then return end
    Line(text)
end

-- Something on the hook that was not a fish. big: worth reading, and worth a sound
ns.On("hook", function(text, big)
    local o, full = ns.db.opts, Full()
    if not full and W.IsShown() then
        if ns.guest or W.photo or W.resting then return end
        ns.Say(text, big)
    elseif o.ticker and not o.calm and not fighting and not (not full and (toast and toast:IsShown() or GillMatesLivePond and GillMatesLivePond:IsShown())) then Line(text)
    else return end
    if big then ns.Fire("sound", "goal") end
end)

-- The most special thing about a catch gives the card its heading and the sound
local function Special(news)
    if news.target then return L("Målfisk fanget!", "Target fish caught!"), "trophy"
    elseif news.trophy then return L("Et trofæ!", "A trophy!"), "trophy"
    elseif news.species then return nil, "level"
    elseif news.skin then return L("Nyt skin fundet!", "New skin found!"), "skin"
    elseif news.record then return L("Ny rekord!", "New record!"), "record" end
end

-- What to do when the new fish had to wait in the reserve
local function NextStep(f)
    local t = ns.Fits(f, ns.db.view) and ns.db.view or ns.db.view == "F" and "S" or "F"
    local q = ns.SIZES[ns.Tank(t).size + 1]
    local swap = ns.SwapFor(t) and L("Tryk Byt ind på fiskens kort.", "Press Swap in on the fish card.")
        or L("Flyt en fisk til reserven for at få plads.", "Move a fish to the reserve to make room.")
    if not q then return swap end
    return swap .. " " .. (ns.db.level < q.level and L("Et større akvarie kan købes fra niveau %d.", "A larger aquarium can be bought from level %d."):format(q.level)
        or L("Eller udvid akvariet i butikken.", "Or expand the aquarium in the shop."))
end

local toldFull -- the full aquarium is explained once a session; after that ordinary fish for the reserve pass quietly
ns.On("catch", function(id, n, zone, w, f, _, news)
    news = news or {}
    local top, sound = Special(news)
    local full = Full()
    if not f then
        Answer(id, n, news.pearls, news.food)
        if news.target then
            if not full then ns.Toast({ f = { id = id, sk = "nat" }, top = top, prio = 2, sub = L("Vælg den næste i albummet.", "Choose the next one in the album.") })
            elseif ns.db.opts.ticker then Line(top .. " " .. ns.species[id].name) end
            ns.Fire("sound", sound)
        end
        return
    end
    if f.tank == ns.db.view and not ns.guest then S.Arrive(f) end
    local plain = not top and not f.newSpecies and ns.FishRank(f) < 3
    if not f.tank and plain and toldFull then Answer(id, n, news.pearls, news.food, L(" · fuldt, i reserven", " · full, in the reserve")) return end
    local first = ns.db.casts == n -- the very first fish of this collection
    local prio = first and 3 or (news.target or news.trophy or f.newSpecies) and 2 or 1
    local moved = (f.tank and L("%s er flyttet ind: %s.", "%s moved in: %s.") or L("Akvariet er fuldt. %s venter i reserven: %s.", "The aquarium is full. %s is waiting in the reserve: %s.")):format(ns.species[id].name, ns.SkinName(f.sk))
    if first then print("|cff5cbfe0GillMates|r: " .. moved) end
    if full then
        local reason = top or f.newSpecies and L("En helt ny art!", "A brand new species!")
        if ns.db.opts.ticker and (reason or not ns.db.opts.calm) then
            Line((reason and reason .. " " or "") .. ns.FishName(f) .. " · " .. ns.SkinName(f.sk))
        end
    else
        local hint
        if not f.tank then
            toldFull = true
            moved = moved .. " " .. NextStep(f)
            if ns.SwapFor(ns.Fits(f, ns.db.view) and ns.db.view or ns.db.view == "F" and "S" or "F") then hint = L("Klik for at bytte den ind", "Click to swap it in") end
        end
        local read -- a new species has a page: the card leads there, once the first few have shown that it leads to the fish
        if not hint and f.newSpecies and #ns.db.fish > 3 and ns.book.PageOf(id) then
            hint, read = L("Klik for at læse dens side i bogen", "Click to read its page in the book"), function() ns.book.Open(id) end
        end
        ns.Toast({ f = f, top = top, prio = prio, hint = hint, click = read, life = first and 15 or nil })
        if W.IsShown() or not ns.db.opts.toast then ns.Say(moved) end
    end
    ns.Fire("sound", sound or ns.FishRank(f) > 3 and "level" or "goal")
end)
ns.On("look", function(id, rank)
    local l = ns.LOOKS[rank]
    local text = L("Nyt udseende låst op", "New look unlocked")
    ns.Say(("%s: %s, %s."):format(text, ns.species[id].name, L(l[1], l[2])), true)
    ns.Toast({ f = { id = id, sk = "nat", look = rank }, top = text, sub = L(l[1], l[2]) })
end)

-- A reward that can be used straight from its card. Cards wait out a fight when "Hide in combat" is on.
ns.On("reward", function(kind, key, t, id)
    local th = kind == "theme" and ns.themeBy[key]
    if th and not id then for _, f in ipairs(ns.InTank(t)) do if ns.Zone(f.z) == th.zone then id = f.id end end end
    ns.Toast({ f = { id = id or 6303, sk = "nat" }, prio = 2, life = 12, top = L("En ny belønning!", "A new reward!"), name = ns.Named(th or ns.decorBy[key]),
        sub = th and L("Ny baggrund · %s", "New background · %s"):format(ns.WaterName(t)) or L("Ny pynt på lageret", "New decoration in storage"),
        hint = th and L("Klik for at bruge den", "Click to use it") or L("Klik for at sætte den ind", "Click to place it"),
        click = function()
            if not th and (ns.db.store[key] or 0) < 1 then return end -- already placed: never buy another one
            ns.guest = nil
            if th then ns.UseTheme(key, t) else ns.PlaceDecor(key, ns.db.view) end
            if not W.photo and not W.immersive and not InCombatLockdown() then W.Show("big"); ns.Fire("size") end
        end })
end)

---------------------------------------------------------------- building
local function Drag(f)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() if not W.photo then win:StartMoving() end end)
    f:SetScript("OnDragStop", function() win:StopMovingOrSizing(); Snap() end)
end

local function Build()
    win = CreateFrame("Frame", "GillMatesWindow", UIParent)
    W.frame = win
    win:SetIgnoreParentScale(true)
    win:SetScale(768 / physH) -- one unit is one pixel on the screen
    win:SetFrameStrata("MEDIUM")
    win:SetToplevel(true)
    win:SetMovable(true)
    win:SetSize(600, 500)
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 900) -- a place to measure from until the saved one is set
    win:Hide()
    win.wall = ns.Fill(win, { 0.10, 0.075, 0.065 }, "BACKGROUND", 0)

    head = CreateFrame("Frame", nil, win)
    Drag(head)
    head.back = ns.Fill(head, C.woodDark); head.back:SetAllPoints()
    head.top = ns.Fill(head, C.woodLight, "BACKGROUND", 1); head.top:SetPoint("TOPLEFT"); head.top:SetPoint("BOTTOMRIGHT", head, "TOPRIGHT", 0, -2)
    head.low = ns.Fill(head, { 0.12, 0.07, 0.045 }, "BACKGROUND", 1); head.low:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 2); head.low:SetPoint("BOTTOMRIGHT")
    head.title = ns.Text(head, 17, C.gold); head.title:SetPoint("LEFT", U(12), 0)
    head.level = ns.Text(head, 13)
    head.bar = ns.Bar(head, C.gold); head.bar:SetPoint("LEFT", head.level, "RIGHT", U(8), 0)
    head.pearlIcon, head.foodIcon = ns.Art(head, "perleStor", "ARTWORK"), ns.Art(head, "foderStor", "ARTWORK")
    for _, i in ipairs({ head.pearlIcon, head.foodIcon }) do local k = max(1, floor(U(16) / i.h)); i:SetSize(i.w * k, i.h * k) end
    head.pearls, head.food, head.clean = ns.Text(head, 13), ns.Text(head, 13), ns.Text(head, 13)
    head.pearls:SetPoint("LEFT", head.pearlIcon, "RIGHT", U(5), 0)
    head.foodIcon:SetPoint("LEFT", head.pearls, "RIGHT", U(14), 0)
    head.food:SetPoint("LEFT", head.foodIcon, "RIGHT", U(5), 0)
    head.clean:SetPoint("LEFT", head.food, "RIGHT", U(14), 0)
    head.grow, head.shut, head.help = ns.Button(head, 14), ns.Button(head, 14), ns.Button(head, 14)
    local function Explain(from, to, title, text)
        local spot = CreateFrame("Frame", nil, head)
        Drag(spot)
        spot:SetPoint("LEFT", from, "LEFT", 0, 0)
        spot:SetPoint("RIGHT", to, "RIGHT", 0, 0)
        spot:SetHeight(U(20))
        spot:SetScript("OnEnter", function() ns.Tip(spot, title(), text()) end)
        spot:SetScript("OnLeave", function() ns.Tip() end)
    end
    Explain(head.level, head.level, function() return L("Niveau %d", "Level %d"):format(ns.db.level) end, function()
        return L("%d af %d erfaring til næste niveau.\nDu får erfaring, når du fodrer, skrubber, klarer dagens opgaver og finder nye arter og skins. Niveauer åbner større akvarier og flere baggrunde.",
            "%d of %d experience to the next level.\nYou gain experience by feeding, scrubbing, finishing daily jobs and finding new species and skins. Levels open larger aquariums and more backgrounds."):format(ns.db.xp, ns.NeedXP(ns.db.level))
    end)
    Explain(head.pearlIcon, head.pearls, function() return L("Perler", "Pearls") end, function()
        return L("Glade fisk laver perler. Hver femte fangst, dagens opgaver, din samling og fisk, du sætter fri, giver også perler. Brug dem i butikken.",
            "Happy fish make pearls. Every fifth catch, daily jobs, your collection and fish you set free give pearls too. Spend them in the shop.")
            .. "\n" .. L("Der kan højst ligge %d perler på sandet i hvert akvarium.", "The sand in each aquarium holds at most %d pearls."):format(ns.MAX_SAND)
    end)
    Explain(head.foodIcon, head.food, function() return L("Foder", "Food") end, function()
        return L("Hver fangst giver 1 foder, og du kan have %d. Mætte fisk koster ikke foder.", "Every catch gives 1 food, and you can hold %d. Full fish cost no food."):format(ns.MAX_FOOD)
    end)
    Explain(head.clean, head.clean, function() return L("Vand %d %%", "Water %d%%"):format(ns.WaterClean(ns.View())) end, function()
        return L("Alger gør vandet grønt og fiskene mindre glade. Hold musen nede og træk for at skrubbe.", "Algae turn the water green and the fish less happy. Hold the mouse button and drag to scrub.")
    end)

    cabinet = CreateFrame("Frame", nil, win)
    Drag(cabinet)
    cabinet.care = ns.Text(cabinet, 12)
    tools = CreateFrame("Frame", nil, win)
    tools:SetFrameLevel(cabinet:GetFrameLevel() + 2)

    -- the metal edge of the tank
    rim = CreateFrame("Frame", nil, win)
    local Piece, Done
    function rim.Draw(k, e, small)
        Piece, Done = Boards(rim)
        local w, h = rim:GetSize()
        if e > 0 then
            Piece({ 0.05, 0.07, 0.08 }, 0, 0, w, h)
            Piece({ 0.20, 0.25, 0.27 }, 0, 0, w, e - k, 0.999)
            Piece({ 0.46, 0.54, 0.56 }, 0, 0, w, max(1, floor(k / 2)), 0.999)
            Piece({ 0.20, 0.25, 0.27 }, 0, h - e + k, w, e - k, 0.999)
            Piece({ 0.46, 0.54, 0.56 }, 0, h - e + k, w, max(1, floor(k / 2)), 0.999)
            Piece({ 0.13, 0.17, 0.19 }, 0, e - k, max(1, floor(e / 2)), h - e * 2 + k * 2, 0.999)
            Piece({ 0.13, 0.17, 0.19 }, w - max(1, floor(e / 2)), e - k, max(1, floor(e / 2)), h - e * 2 + k * 2, 0.999)
        end
        Done()
    end
    S.Create(rim, function(f) return ns.Text(f, 12) end)
    water = S.water

    panel = CreateFrame("Frame", nil, win)
    panel:EnableMouse(true)
    panel.box = ns.Box(panel, C.ink, C.woodLight, C.woodDark, 4)
    panel.tabs = {}
    for _, t in ipairs(ns.TABS) do panel.tabs[t[1]] = ns.Button(panel, 11) end
    list = ns.List(panel)
    W.list = list

    local wait, slow = 0, 0
    win:SetScript("OnUpdate", function(_, dt)
        wait, slow = wait + dt, slow + dt
        if wait < 0.3 or not dirty and slow < 5 and not Due() then return end
        local pressed = IsMouseButtonDown and IsMouseButtonDown("LeftButton")
        if pressed then return end -- never swap a button under the finger
        if slow >= 5 or dirty then slow = 0 end
        wait, dirty = 0, false
        Stats()
        Strip()
        if W.toolWide and not W.photo and not W.immersive then DrawTools(); Plate(); DrawFishingTarget() end
        if dirtyPage or W.card or not ns.guest and W.newGuests ~= ns.visit.Unseen() or W.tab == "log" or W.tab == "butik" then dirtyPage = false; DrawPage(true) end
        if Due() then Following() end
    end)
    win:SetScript("OnHide", function()
        if ns.extras then ns.extras.HideEditor(); ns.extras.CloseComparison() end
        S.edit = false
        if W.resting then Rested() elseif W.photoOptions then EndPhoto(false) elseif W.immersive then EndImmersive(false) end
        if naming then naming:Hide() end
        W.DropKeys()
        if ns.guest and not win:IsShown() and not fighting then ns.guest, W.card = nil, nil; S.Select(nil); ns.Fire("size") end
    end)
    tinsert(UISpecialFrames, "GillMatesWindow")
end

-- Larger text makes everything around it larger too, as long as the window still has room on the screen
local TEXT = { 1, 1.18, 1.38 }
-- The most the screen has room for: the large window is about 560 units high and 920 wide
local function Room(w, h)
    local tight = min(h / 640, w / (520 + PANEL)) -- only worth it if "Large" then gets its full size
    return max(h / 760, tight >= TEXT[2] and tight or 0)
end
local function Unit(w, h)
    local plain = max(1, h / 1080)
    return max(plain, min(plain * (TEXT[ns.textNow] or 1), Room(w, h)))
end
function W.TextRoom() return max(1, physH / 1080) * TEXT[2] <= Room(physW, physH) end -- a very small screen has no room for larger text
function W.Scale() return 768 / physH end -- for boxes of their own: one unit is one pixel, like the window
function W.Start()
    physW, physH = GetPhysicalScreenSize()
    ns.textNow = ns.db.opts.text or 1
    ns.unit = Unit(physW, physH)
    W.screen = physW .. "x" .. physH
end

-- A new resolution while playing: everything that is built keeps its measures, and the scale fits them to the new screen.
function W.NewScreen()
    if not W.screen then return end
    local w, h = GetPhysicalScreenSize()
    if W.screen == w .. "x" .. h or w < 1 or h < 1 then return end
    W.screen = w .. "x" .. h
    local fit = ns.unit / Unit(w, h)
    physW, physH = w * fit, h * fit
    for _, f in pairs({ win or false, toast or false, ticker or false }) do if f then f:SetScale(768 / physH) end end
    if not win or not win:IsShown() then return end
    if W.resting then W.Rest(false) end
    if W.photoOptions then EndPhoto(true) end
    if W.immersive then W.Immerse(false) end
    W.Layout()
    PlaceSaved()
end

-- Someone is reading: the field guide and the other pages for the trip, the album, the guide or a fish card
local READ = { felt = true, tur = true, kalender = true, noter = true, rute = true, album = true, guide = true }
function W.Reading() return W.mode == "big" and ns.db.opts.panel and (W.card ~= nil or READ[W.tab] == true) end

function W.IsShown() return win and win:IsShown() end
function W.Show(mode)
    if W.immersive then return end
    if ns.mega then ns.mega.Close(false) end
    if not win then Build() end
    if mode then W.mode = mode end
    if not win:IsShown() then
        if W.mode == "big" and ns.Intro then ns.Intro.Prepare() end
        win:Show()
        W.Layout()
        PlaceSaved()
        message, held, later, W.hello = nil, nil, nil, ns.Greeting()
        local first = #ns.db.fish > 0 and table.remove(unseen, 1)
        Say(first or W.hello, first and kept[first])
    elseif mode then W.SetMode(mode) end
end
function W.Hide() if win then win:Hide() end end
function W.Toggle() W.auto = nil; if W.IsShown() then W.Hide() else W.Show() end end

function ns.Greeting()
    local db = ns.db
    if #db.fish == 0 then return L("Velkommen! Tag stangen frem, så flytter din første fisk ind.", "Welcome! Get your rod out and your first fish moves in.") end
    if ns.WaterClean() < 60 then return L("Ruden er grøn. Hold musen nede og skrub.", "The glass is green. Hold the mouse button and scrub.") end
    local hungry = 0
    for _, f in ipairs(ns.InTank(db.view)) do if f.fd < 45 then hungry = hungry + 1 end end
    if hungry > 0 then return hungry == 1 and L("En fisk er sulten. Klik i vandet for at fodre.", "One fish is hungry. Click the water to feed it.") or L("%d fisk er sultne. Klik i vandet for at fodre.", "%d fish are hungry. Click the water to feed them."):format(hungry) end
    if #ns.Tank().pearls > 0 then return L("Der ligger perler på bunden. Før musen hen over dem.", "There are pearls on the sand. Move the mouse over them.") end
    return L("Alt er godt. Klik på en fisk for at lære den at kende.", "All is well. Click a fish to get to know it.")
end
