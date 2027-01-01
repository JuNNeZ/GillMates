-- Album details, catch provenance and the collecting journal.
local _, ns = ...
local L = ns.L
local floor, max, min = math.floor, math.max, math.min
local A = {}
ns.albumPlus = A

local function Data()
    local db = ns.db
    if not db.albumPlus then db.albumPlus = { catches = {}, milestones = {} } end
    return db.albumPlus
end

local function Today()
    local d = ns.Today()
    return d.year * 10000 + d.month * 100 + d.day
end

function A.FormatDay(day)
    if type(day) ~= "number" then return L("Dato ikke gemt", "Date not recorded") end
    return ("%02d.%02d.%04d"):format(day % 100, floor(day / 100) % 100, floor(day / 10000))
end

function A.LastCatch(id)
    local e = ns.db.albumPlus and ns.db.albumPlus.catches[id]
    return e and e.day, e and e.zone
end

ns.On("catch", function(id, _, zone)
    local db = Data()
    local e = db.catches[id] or { zones = {} }
    local day = Today()
    e.day, e.zone = day, zone
    if zone then e.zones[zone] = day end
    db.catches[id] = e
end)

function A.CaughtFish(f)
    f.caughtDay = Today()
end

local function Track(f, event, details)
    if not f or f.u < 1 then return end
    local h = f.journal or {}
    h[#h + 1] = { day = Today(), event = event, details = details }
    if #h > 12 then table.remove(h, 1) end
    f.journal = h
end

ns.On("grown", function(f) Track(f, "grown", ns.Stage(f)) end)
ns.On("friends", function(f, pal)
    Track(f, "friend", pal.id)
    Track(pal, "friend", f.id)
end)
function A.ChangedLook(f) Track(f, "look", f.look or 0) end

local STAGES = { { "Unge", "Young" }, { "Halvvoksen", "Half grown" }, { "Voksen", "Adult" }, { "Stor", "Large" } }
function A.StageName(stage) return L(unpack(STAGES[stage] or STAGES[3])) end
local function SpeciesName(id)
    return ns.species[id] and ns.species[id].name or L("Ukendt art", "Unknown species")
end

function A.FishJournal(f)
    local rows = { { head = L("Fiskens historie", "Fish history") } }
    local place = f.z and f.z ~= "?" and f.z or L("Fangststed ikke gemt", "Catch location not recorded")
    rows[#rows + 1] = { title = L("Fangst", "Catch"), sub = place .. " · " .. A.FormatDay(f.caughtDay) }
    local pal = ns.Pal(f)
    local facts = { L("Vækst: %s", "Growth: %s"):format(A.StageName(ns.Stage(f))),
        L("Oprindeligt skin: %s", "Original skin: %s"):format(ns.SkinName(f.sk)),
        L("Optjente artsudseender: %d/3", "Unlocked species looks: %d/3"):format(ns.LookRank(f.id)) }
    if pal then facts[#facts + 1] = L("Bedste ven: %s", "Best friend: %s"):format(ns.FishName(pal)) end
    rows[#rows + 1] = { text = table.concat(facts, "\n") }
    for i = #(f.journal or {}), 1, -1 do
        local e = f.journal[i]
        local sub
        if e.event == "grown" then sub = L("Voksede til %s", "Grew to %s"):format(A.StageName(e.details))
        elseif e.event == "friend" then sub = L("Blev ven med en %s", "Became friends with a %s"):format(SpeciesName(e.details))
        elseif e.event == "look" then
            local look = ns.LOOKS[e.details]
            sub = L("Skiftede til %s", "Changed to %s"):format(look and L(look[1], look[2]) or ns.SkinName(ns.Worn(f)))
        end
        if sub then rows[#rows + 1] = { title = A.FormatDay(e.day), sub = sub } end
    end
    return rows
end

-- Example waters from the prototype's Classic reference and in-game fishing quests.
-- Selling Fish (127) identifies Lake Everstill in Redridge for Spotted Sunfish.
-- These are leads, not a second source of player catches. See the label on each entry.
local FISH_WATERS = {
    [1467] = "r", [6289] = "cbd", [6291] = "aci", [6299] = "tu", [6303] = "bi",
    [6308] = "rd", [6317] = "c", [6358] = "bdi", [6359] = "def", [6360] = "dm", [6361] = "bdi", [6362] = "ef",
    [6458] = "sb", [6522] = "b", [8365] = "efgj", [12238] = "i",
    [13422] = "fg", [13754] = "fg", [13755] = "fg", [13756] = "fg", [13757] = "gh", [13758] = "gh",
    [13759] = "gph", [13760] = "gh", [13888] = "z", [13889] = "h", [13890] = "h", [13893] = "z",
    [16967] = "g", [16968] = "e", [16969] = "f", [16970] = "j", [19803] = "f", [19805] = "f",
    [19806] = "f", [19807] = "f", [19808] = "f", [19975] = "q", [21071] = "mcs", [21153] = "vf", [4603] = "fg",
    [251524] = "r",
}
local WATERS = { a = "Elwynn Forest", b = "The Barrens", c = "Loch Modan", d = "Wetlands", e = "Desolace",
    f = "Stranglethorn Vale", g = "Feralas", h = "Winterspring", i = "Darkshore", j = "Swamp of Sorrows", p = "Western Plaguelands", r = "Redridge Mountains",
    m = "Hillsbrad Foothills", q = "Zul'Gurub", s = "Stonetalon Mountains", t = "Tirisfal Glades", u = "Undercity", v = "Alterac Mountains", z = "Azshara" }

function A.ZoneHints(zone)
    local result = {}
    for id, hints in pairs(FISH_WATERS) do
        for c in hints:gmatch(".") do
            if WATERS[c] == zone then
                local sp = ns.species[id]
                if sp then result[sp.kin or id] = true end
            end
        end
    end
    return result
end

-- Up to three waters where a species is known to live: the leads above first, then the field guide
function A.Where(id)
    local out, had = {}, {}
    local function Add(zone) if #out < 3 and zone and not had[zone] then had[zone] = true; out[#out + 1] = zone end end
    local sp = ns.species[id]
    local hints = FISH_WATERS[id] or sp and FISH_WATERS[sp.kin]
    for c in (hints or ""):gmatch(".") do Add(WATERS[c]) end
    local places = {}
    for place, sites in pairs(ns.fishingWaters or {}) do if type(sites) == "table" then places[#places + 1] = place end end
    table.sort(places)
    for _, place in ipairs(places) do
        for _, site in ipairs(ns.fishingWaters[place]) do
            for _, fish in ipairs(site.fish or {}) do if fish == id or sp and fish == sp.kin then Add(place) end end
        end
    end
    return out
end
-- Does the species live in a water whose name passes the test? All of them, not only the three that are shown.
function A.LivesIn(id, test)
    local sp = ns.species[id]
    for c in (FISH_WATERS[id] or sp and FISH_WATERS[sp.kin] or ""):gmatch(".") do if WATERS[c] and test(WATERS[c]) then return true end end
    for place, sites in pairs(ns.fishingWaters or {}) do
        if type(sites) == "table" and test(place) then
            for _, site in ipairs(sites) do
                for _, fish in ipairs(site.fish or {}) do if fish == id or sp and fish == sp.kin then return true end end
            end
        end
    end
    return false
end
function A.WhereHint(id)
    local places = A.Where(id)
    return #places > 0 and L("Prøv: %s", "Try: %s"):format(table.concat(places, ", ")) or nil
end
function A.WhereText(id)
    local hint = A.WhereHint(id)
    return L("Ikke fanget endnu", "Not caught yet") .. (hint and "\n" .. hint or "")
end

local function MapButton(zone)
    local _, id = ns.Zone(zone)
    local open = OpenWorldMap or C_Map and C_Map.OpenWorldMap
    if not id or not open then return end
    return { L("Vis kort", "Show map"), function()
        if not InCombatLockdown() then open(id) end
    end, { off = InCombatLockdown() } }
end

function A.CatchRows(id)
    local e = ns.db.albumPlus and ns.db.albumPlus.catches[id]
    local out, seen, zones = {}, ns.db.seen[id] or {}, {}
    for z, catch in pairs(seen) do zones[#zones + 1] = { z, catch } end
    table.sort(zones, function(a, b)
        if a[2][1] ~= b[2][1] then return a[2][1] > b[2][1] end
        return a[1] < b[1]
    end)
    out[1] = { head = L("Dine fangststeder", "Your catch locations") }
    if #zones == 0 then out[#out + 1] = { text = L("Din log har ingen fangster af denne art endnu.", "Your log has no catches of this species yet.") } end
    for _, row in ipairs(zones) do
        local z, catch = row[1], row[2]
        local sub = L("%s fangster · din log", "%s catches · your log"):format(ns.Num(catch[1]))
        if catch[2] > 0 then sub = sub .. L("\nStørste registrerede fisk: %s", "\nLargest recorded fish: %s"):format(ns.Weight(catch[2])) end
        local day = e and e.zones[z]
        if day then sub = sub .. L("\nSeneste daterede fangst: %s", "\nLatest dated catch: %s"):format(A.FormatDay(day)) end
        local map = z ~= "?" and MapButton(z)
        out[#out + 1] = { title = z == "?" and L("Ukendt zone", "Unknown zone") or z, sub = sub, buttons = map and { map } or nil }
    end
    local sp = ns.species[id]
    local hints = (id >= 13876 and id <= 13880) and FISH_WATERS[4603] or FISH_WATERS[id] or FISH_WATERS[sp.kin]
    if hints then
        out[#out + 1] = { head = L("Steder at prøve", "Places to try") }
        out[#out + 1] = { text = id > 200000 and L("Ny i WoW Forever. Stedet kommer fra spilleres fangster.", "New in WoW Forever. The location comes from players' catches.") or L("Classic-reference. Fangststeder og krav kan afvige i WoW Forever. Dine egne logdata står ovenfor.",
            "Classic reference. Catch locations and requirements may differ in WoW Forever. Your own log is shown above.") }
        local quest = id >= 16967 and id <= 16970
        local event = id >= 19803 and id <= 19808
        for c in hints:gmatch(".") do
            local zone = WATERS[c]
            local map = MapButton(zone)
            out[#out + 1] = { title = zone, sub = quest and L("Nat Pagles fiskeopgave", "Nat Pagle’s fishing quest")
                or event and L("Stranglethorn-fiskekonkurrencen", "Stranglethorn fishing event") or (sp.trophy or sp.bloated) and
                L("Søg i samme farvand som grundarten.", "Try the same waters as the base fish.") or nil, buttons = map and { map } or nil }
        end
    end
    return out
end

local function OpenTab(tab)
    ns.window.OpenTab(tab)
end

function A.Open(id, look) -- look: one just unlocked, chosen in the preview
    if not ns.species[id] then return end
    if A.selected ~= id then A.preview = { stage = 3, skin = "nat" } end
    if look then A.preview.look = look end
    A.selected, A.suggest = id, nil
    OpenTab("album")
end

function A.Close()
    A.selected, A.suggest = nil, nil
    ns.Fire("page")
end

local function GoalKey(g) return g.kind .. ":" .. g.id .. ":" .. (g.step or 1) end

local function GoalDetails(g)
    if g.kind == "theme" then
        local th = ns.themeBy[g.id]
        if not th or not th.zone then return end
        local fish = ns.ThemeFish(th, g.tank)
        local decor, placed = ns.ThemeDecor(th, g.tank)
        local title = g.step == 2 and L("Få sneglen i %s", "Welcome the snail in %s"):format(ns.Named(th)) or L("Lås %s op", "Unlock %s"):format(ns.Named(th))
        local progress = ns.db.themeGoals[th.key] or 0
        local status = L("%s · %s\nFisk i dette akvarium: %d/%d", "%s · %s\nFish in this aquarium: %d/%d"):format(ns.Places(th.zone), ns.WaterName(g.tank), min(fish, ns.THEME_FISH), ns.THEME_FISH)
        if g.step == 2 then
            status = status .. L("\nPassende pynt: %d/%d", "\nMatching decorations: %d/%d"):format(min(decor, ns.THEME_DECOR), ns.THEME_DECOR)
            local needed = {}
            for _, key in ipairs(th.decor) do
                local d = ns.decorBy[key]
                if not placed[key] and d then
                    needed[#needed + 1] = ns.Named(d) .. (d.souvenir and not ns.db.souvenirs[key] and " (" .. ns.Places(d.souvenir, true) .. ")" or "")
                end
            end
            if decor < ns.THEME_DECOR and #needed > 0 then status = status .. "\n" .. table.concat(needed, ", ") end
        end
        return title, status, progress >= g.step or g.step == 1 and ns.db.ownThemes[th.key]
    elseif g.kind == "look" then
        local look, need = ns.LOOKS[g.step], ns.species[g.id] and ns.Goals(g.id)[g.step]
        if not look or not need then return end
        local have = ns.Points(g.id)
        return SpeciesName(g.id) .. " · " .. L(look[1], look[2]), L("%s/%s artspoint · %s mangler", "%s/%s species points · %s to go"):format(ns.Num(have), ns.Num(need), ns.Num(max(0, need - have))), have >= need
    end
end

function A.CheckGoal()
    local db = ns.db and ns.db.albumPlus
    if not db or not db.goal then return end
    local goal = db.goal
    local title, _, done = GoalDetails(goal)
    if title and done then
        local key = GoalKey(goal)
        if not db.milestones[key] then
            db.milestones[key] = { day = Today(), goal = goal }
        end
        db.goal = nil
        return true
    elseif not title then db.goal = nil end
end

function A.IsPinned(kind, id, step)
    local g = ns.db.albumPlus and ns.db.albumPlus.goal
    return g and g.kind == kind and g.id == id and g.step == step
end

function A.Pin(kind, id, step, tank)
    local db = Data()
    A.CheckGoal()
    local goal = { kind = kind, id = id, step = step, tank = tank }
    local title, _, done = GoalDetails(goal)
    if A.IsPinned(kind, id, step) then db.goal = nil
    elseif title and not done then db.goal = goal end
    ns.Fire("page")
end

function A.PinButton(kind, id, step, tank)
    local on = A.IsPinned(kind, id, step)
    return { on and L("Fjern mål", "Unpin goal") or L("Fastgør mål", "Pin goal"), function() A.Pin(kind, id, step, tank) end, { lit = on } }
end

for _, event in ipairs({ "fish", "decor", "look", "stats" }) do ns.On(event, A.CheckGoal) end
ns.On("sound", function(name) if name == "goal" then A.CheckGoal() end end)

function A.SuggestedRows()
    local goal = A.suggest
    local th = goal and ns.themeBy[goal.id]
    if not th then return end
    local rows = {
        { text = "", buttons = { { L("Tilbage til album", "Back to album"), A.Close } } },
        { head = ns.Named(th) .. " · " .. ns.WaterName(goal.tank) },
    }
    local matches = {}
    local function Match(zone) return ns.Zone(zone) == th.zone end
    for id, species in pairs(ns.species) do
        if ns.Fits({ id = id }, goal.tank) then
            local known = false
            for zone in pairs(ns.db.seen[id] or {}) do if Match(zone) then known = true; break end end
            local hints = FISH_WATERS[id] or FISH_WATERS[species.kin] or ""
            local lead = false
            for key in hints:gmatch(".") do if Match(WATERS[key]) then lead = true; break end end
            if known or lead then matches[#matches + 1] = { id = id, known = known } end
        end
    end
    table.sort(matches, function(a, b)
        if a.known ~= b.known then return a.known end
        local x, y = SpeciesName(a.id), SpeciesName(b.id)
        return x == y and a.id < b.id or x < y
    end)
    rows[#rows + 1] = { text = #matches == 0 and L("Ingen arter i din log eller Classic-referencen matcher endnu.", "No species in your log or the Classic reference match yet.")
        or L("Fangster i din log står først. Classic-forslag kan afvige i WoW Forever.", "Your logged catches come first. Classic leads may differ in WoW Forever.") }
    for _, match in ipairs(matches) do
        local id = match.id
        rows[#rows + 1] = { fish = { id, ns.Style(id, "nat") }, title = SpeciesName(id),
            sub = match.known and L("Din log", "Your log") or L("Classic-forslag", "Classic lead"),
            click = function() A.Open(id) end }
    end
    return rows
end

function A.GoalRows()
    A.CheckGoal()
    local db = ns.db.albumPlus
    local rows = {}
    if not db then return rows end
    if db.goal then
        local goal = db.goal
        local title, sub = GoalDetails(goal)
        local buttons = { A.PinButton(goal.kind, goal.id, goal.step, goal.tank) }
        if goal.kind == "theme" then
            buttons[#buttons + 1] = { L("Se tema", "View theme"), function()
                A.theme = goal.id; ns.db.view = goal.tank; ns.Fire("size"); OpenTab("tema")
            end }
            buttons[#buttons + 1] = { L("Relevante arter", "Matching species"), function()
                A.selected, A.suggest = nil, goal; OpenTab("album"); ns.Fire("page")
            end }
            if goal.step == 2 then buttons[#buttons + 1] = { L("Pynt og souvenirs", "Decorations and souvenirs"), function() OpenTab("butik") end } end
        else buttons[#buttons + 1] = { L("Se art", "View species"), function() A.Open(goal.id) end } end
        rows[#rows + 1] = { head = L("Fastgjort samlemål", "Pinned collecting goal") }
        rows[#rows + 1] = { title = title, sub = sub }
        rows[#rows + 1] = { text = "", buttons = buttons }
    end
    local seen = {}
    for key, entry in pairs(db.milestones) do
        local title = GoalDetails(entry.goal)
        if title then seen[#seen + 1] = { key = key, title = title, day = entry.day } end
    end
    table.sort(seen, function(a, b) return a.day > b.day or a.day == b.day and a.key < b.key end)
    if #seen > 0 then
        rows[#rows + 1] = { head = L("Milepæle", "Milestones") }
        for _, entry in ipairs(seen) do rows[#rows + 1] = { title = entry.title, sub = A.FormatDay(entry.day) } end
    end
    return rows
end

-- An unlocked look can be put on your own fish straight from the species page
function A.WearRows(id, look)
    local mine, names = {}, {}
    for _, f in ipairs(ns.db.fish) do
        if f.id == id then
            mine[#mine + 1] = f
            names[ns.FishName(f)] = (names[ns.FishName(f)] or 0) + 1
        end
    end
    local name = L(ns.LOOKS[look][1], ns.LOOKS[look][2])
    if #mine == 0 then return { { text = L("Du har ingen levende fisk af arten, der kan få udseendet %s på.", "You have no living fish of this species to wear the look %s."):format(name) } } end
    table.sort(mine, function(a, b) if not a.tank ~= not b.tank then return not b.tank end return a.u < b.u end)
    local buttons = {}
    for i = 1, min(#mine, 8) do
        local f = mine[i]
        local label, on = ns.FishName(f), f.look == look
        if names[label] > 1 then label = label .. " · " .. L("Niveau %d", "Level %d"):format(f.lv) end
        buttons[i] = { label, function()
            f.look = not on and look or nil
            A.ChangedLook(f)
            ns.Fire("fish")
            ns.Fire("page")
        end, { lit = on, tip = on and L("Tryk igen for at tage udseendet af.", "Press again to take the look off.") or nil } }
    end
    local rows = { { text = L("Giv en af dine fisk udseendet %s:", "Give one of your fish the look %s:"):format(name), color = ns.COLOR.text, buttons = buttons } }
    if ns.db.opts.naturals then
        rows[2] = { text = L("Kun naturfarver er slået til, så akvariet viser ikke skins og udseender.", "Natural colours only is on, so the aquarium does not show skins and looks."),
            buttons = { { L("Vis skins", "Show skins"), function() ns.db.opts.naturals = nil; ns.Fire("fish"); ns.Fire("page") end } } }
    end
    return rows
end

function A.SpeciesRows(id)
    local db, preview = ns.db, A.preview
    local look = preview.look and ns.LookRank(id) >= preview.look and preview.look or nil
    local skin = db.skins[preview.skin] and preview.skin or "nat"
    local title = SpeciesName(id)
    local style = ns.Style(id, skin, look)
    local sp = ns.species[id]
    local way = ns.WAYS[sp.way]
    local info = ns.WaterName(sp.water) .. (way and "\n" .. L(way[1], way[2]) or "")
    local latest, zone = A.LastCatch(id)
    local best = ns.Best(id)
    local overview = L("%s fangster i din log", "%s catches in your log"):format(ns.Num(ns.Caught(id)))
    if best > 0 then overview = overview .. L(" · rekord %s", " · record %s"):format(ns.Weight(best)) end
    if latest then overview = overview .. L("\nSeneste fangst: %s", "\nLatest catch: %s"):format(A.FormatDay(latest)) ..
        (zone and zone ~= "?" and " · " .. zone or "") end
    local actions = { { L("Tilbage til album", "Back to album"), A.Close } }
    if ns.book.PageOf(id) then actions[2] = { L("Fiskenes bog", "The Book of Fishes"), function() ns.book.Open(id) end, { icon = "samling" } } end
    if ns.SetFishingTarget then
        actions[#actions + 1] = { ns.db.fishingTarget == id and L("Fjern målfisk", "Clear target fish") or L("Gør til målfisk", "Set as target fish"),
            function()
                if ns.db.fishingTarget == id then ns.SetFishingTarget(nil) else ns.SetFishingTarget(id) end
            end }
    end
    local rank = ns.LookRank(id)
    if rank < 3 then actions[#actions + 1] = A.PinButton("look", id, rank + 1) end
    local rows = {
        { text = "", buttons = actions },
        { hero = true, livePreview = { stage = preview.stage }, fish = { id, style }, title = title, sub = info },
        { text = overview },
    }
    if sp.mystery then
        rows[#rows + 1] = { text = L("Fisken er nyere end denne version af GillMates og svømmer i stjernefarver, til den får sin egen tegning. Dine fangster bliver gemt.",
            "This fish is newer than this version of GillMates and swims in starry colours until it gets a drawing of its own. Your catches are kept.") }
    end
    local stageButtons, skinButtons = {}, {}
    for i = 1, 4 do
        local st = i
        stageButtons[#stageButtons + 1] = { A.StageName(st), function() preview.stage = st; ns.Fire("page") end, { lit = preview.stage == st } }
    end
    rows[#rows + 1] = { text = L("Væksttrin", "Growth stage"), buttons = stageButtons }
    for _, s in ipairs(ns.skins) do
        local key = s.key
        if key == "nat" or db.skins[key] then
            skinButtons[#skinButtons + 1] = { ns.SkinName(key), function() preview.skin, preview.look = key, nil; ns.Fire("page") end, { lit = not look and skin == key } }
        end
    end
    for i = 1, rank do
        local modifier, name = i, ns.LOOKS[i]
        skinButtons[#skinButtons + 1] = { L(name[1], name[2]), function() preview.look = modifier; ns.Fire("page") end, { lit = look == modifier } }
    end
    rows[#rows + 1] = { text = L("Prøv dine skins og udseender her. Det ændrer ikke fiskene i akvariet.", "Try your skins and looks here. It does not change the fish in the aquarium."), buttons = skinButtons }
    for _, row in ipairs(A.CatchRows(id)) do rows[#rows + 1] = row end
    for i, row in ipairs(rank > 0 and A.WearRows(id, look or rank) or {}) do table.insert(rows, 2 + i, row) end
    return rows
end

---------------------------------------------------------------- behaviour
-- What you have seen in your own aquariums. A list to look for, with a hint for what is still missing. It gives nothing but the pleasure.
-- key, name, how to see it
local SIGHTS = {
    { "beg", title = { "Tigger mad", "Begging for food" }, label = { "Grådige fisk ved overfladen, når de er sultne", "Greedy fish at the surface when they are hungry" } },
    { "play", title = { "Slår et loop", "Looping" }, label = { "Legesyge fisk", "Playful fish" } },
    { "tease", title = { "Driller en anden", "Teasing another fish" }, label = { "Drillesyge fisk", "Teasing fish" } },
    { "brave", title = { "Stiller sig op foran en større fisk", "Facing a larger fish" }, label = { "Modige fisk", "Brave fish" } },
    { "curious", title = { "Undersøger noget", "Looking into something" }, label = { "Nysgerrige fisk, snegle og perler", "Curious fish, snails and pearls" } },
    { "hide", title = { "Gemmer sig", "Hiding" }, label = { "Sky fisk og et sted at gemme sig", "Shy fish and somewhere to hide" } },
    { "rest", title = { "Hviler på bunden", "Resting on the sand" }, label = { "Dovne fisk", "Lazy fish" } },
    { "friends", title = { "To venner mødes", "Two friends meeting" }, label = { "Fisk, der har boet længe sammen", "Fish that have lived together for a while" } },
    { "school", title = { "Svømmer i stime", "Swimming in a school" }, label = { "Tre stimefisk i samme akvarie", "Three schooling fish in one aquarium" } },
    { "cave", title = { "Ligger i sin hule", "Lying in its cave" }, label = { "Ål og et sted med huller", "Eels and something with holes" } },
    { "dig", title = { "Roder i sandet", "Digging in the sand" }, label = { "Maller og andre bundfisk", "Catfish and others that live on the bottom" } },
    { "gulp", title = { "Snapper luft", "Gulping at the surface" }, label = { "Fisk, der lever øverst", "Fish that live near the surface" } },
    { "jet", title = { "Skyder frem som en raket", "Jetting forward" }, label = { "Blæksprutter", "Squid" } },
    { "sail", title = { "Folder sit sejl", "Folding its sail" }, label = { "Sejlfisk i fart", "Sailfin at speed" } },
    { "sleep", title = { "Sover", "Sleeping" }, label = { "Natfisk om dagen og dagfisk om natten", "Night fish by day and day fish by night" } },
    { "yawn", title = { "Gaber", "Yawning" }, label = { "Alle fisk, en gang imellem", "Any fish, now and then" } },
    { "rod", title = { "Kigger efter krogen", "Watching for the hook" }, label = { "Hav akvariet åbent, mens du fisker", "Keep the aquarium open while you fish" } },
    { "rain", title = { "Kigger op i regnen", "Looking up at the rain" }, label = { "Regn eller sne, hvor du er", "Rain or snow where you are" } },
    { "thunder", title = { "Farer sammen, når det lyner", "Startled by lightning" }, label = { "Kraftigt regnvejr", "Heavy rain" } },
    { "giant", title = { "En kæmpe i det fjerne", "A giant in the distance" }, label = { "Hold øje med mørket bagest", "Keep an eye on the dark at the back" } },
    { "nest", title = { "Bygger rede i sandet", "Building a nest in the sand" }, label = { "Bundfisk og et åbent stykke sand", "Fish on the bottom and an open patch of sand" } },
    { "chest", title = { "Skattekisten åbner", "The treasure chest opens" }, label = { "En skattekiste, der står op", "A treasure chest that stands upright" } },
    { "find", title = { "Noget skjult i sandet", "Something hidden in the sand" }, label = { "Grav i sandet, når du flytter pynt", "Dig in the sand while you arrange" } },
    { "current", title = { "Strømmen vender", "The current turns" }, label = { "Klik på filteret", "Click the filter" } },
    { "rise", title = { "Pynt rejser sig igen", "A decoration rises again" }, label = { "Vælt en lygte, og vent lidt", "Tip over a lantern and wait a little" } },
    { "bottle", title = { "Flasken lukker luft ud", "The bottle lets its air out" }, label = { "Et flaskeskib i vandet", "A ship in a bottle in the water" } },
}
ns.SIGHTS = SIGHTS
local by = {}
for _, s in ipairs(SIGHTS) do by[s[1]] = s end

function ns.Saw(key)
    local db = ns.db
    local seen = db.sights
    if seen and seen[key] or ns.guest or not by[key] or ns.window.photo or (db.intro or 1) ~= 0 then return end
    if not seen then seen = {}; db.sights = seen end
    seen[key] = GetServerTime()
    ns.Say(L("Ny adfærd set: %s. %d af %d står i guiden.", "New behaviour seen: %s. %d of %d are in the guide."):format(L(unpack(by[key].title)), ns.SightCount(), #SIGHTS))
    ns.Fire("page")
end
function ns.SightCount()
    local n = 0
    for key in pairs(ns.db.sights or {}) do if by[key] then n = n + 1 end end
    return n
end
-- Who can do it: a personality or a way of swimming
local WHO = {
    beg = { trait = "graadig" }, play = { trait = "legesyg" }, tease = { trait = "drillesyg" }, brave = { trait = "modig" },
    curious = { trait = "nysgerrig" }, hide = { trait = "sky" }, rest = { trait = "doven" },
    school = { way = "stime" }, cave = { way = "hule" }, dig = { way = "bund" }, nest = { way = "bund" }, gulp = { way = "top" }, jet = { way = "puls" },
}
-- Your own fish that can, or else which fish to catch
local function Who(key)
    local w, names = WHO[key], {}
    if not w then return "" end
    for _, f in ipairs(ns.db.fish) do
        if #names < 3 and f.tank and ns.species[f.id] and (w.trait and ns.Trait(f) == w.trait or w.way and ns.Way(f) == w.way) then
            names[#names + 1] = ns.FishName(f)
        end
    end
    if #names > 0 then return "\n   " .. L("Dine: %s", "Yours: %s"):format(table.concat(names, ", ")) end
    if not w.way then return "" end -- any fish can turn out that way
    local ids = {}
    for id, s in pairs(ns.species) do if s.way == w.way and not s.trophy and not s.mystery then ids[#ids + 1] = id end end
    table.sort(ids)
    for i = 1, math.min(3, #ids) do
        local s = ns.species[ids[i]]
        names[i] = s.water == "B" and s.name or ("%s (%s)"):format(s.name, ns.WaterName(s.water))
    end
    return #names > 0 and "\n   " .. L("Fang: %s", "Catch: %s"):format(table.concat(names, ", ")) or ""
end
function ns.SightRows()
    local seen, had, missing = ns.db.sights or {}, {}, {}
    for _, s in ipairs(SIGHTS) do
        if seen[s[1]] then had[#had + 1] = L(unpack(s.title)) else missing[#missing + 1] = L(unpack(s.label)) .. Who(s[1]) end
    end
    local rows = { { head = L("Adfærd, du har set: %d af %d", "Behaviour you have seen: %d of %d"):format(#had, #SIGHTS) } }
    if #had > 0 then rows[#rows + 1] = { text = table.concat(had, "\n"), color = ns.COLOR.text } end
    if #missing > 0 then rows[#rows + 1] = { text = L("Hold også øje med:", "Also look out for:") .. "\n" .. table.concat(missing, "\n") } end
    return rows
end
