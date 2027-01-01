-- What each page shows. Every page returns a list of items for ns.List.
local _, ns = ...
local L, A = ns.L, ns.albumPlus
local floor, max, min = math.floor, math.max, math.min
local C = ns.COLOR
local P = {}
ns.pages = P

ns.TABS = {
    { "fisk", "Fisk", "Fish", "fisk" }, { "tema", "Tema", "Themes", "tema" }, { "butik", "Butik", "Shop", "butik" }, { "album", "Samling", "Collection", "samling" },
    { "log", "Log", "Log", "log" }, { "besoeg", "Besøg", "Visit", "besoeg" }, { "valg", "Valg", "Options", "valg" },
}
L("Samling", "Collection")
-- The tab a page belongs to: the pages of the field guide lie under the collection, and the guide has a button of its own
function ns.TabOf(page)
    for _, t in ipairs(ns.TABS) do if t[1] == page then return page end end
    return page ~= "guide" and "album" or nil
end

local function Rank(r) local c = ns.RANKS[r]; return { c[2], c[3], c[4] } end
local function Again() ns.Fire("page") end

-- "Common 55%, Uncommon 28% ..." straight from the odds the dice use
function ns.OddsText()
    local out, da = {}, ns.Lang() == "da"
    for i, w in ipairs(ns.ODDS) do out[i] = ns.RarityName(i) .. " " .. (da and tostring(w):gsub("%.", ",") .. "%" or w .. "%") end
    return table.concat(out, ", ")
end

-- Said where the rarities are explained
local function RarePearls()
    return " " .. L("Sjældnere skins giver flere perler, op til %d gange så mange.", "Rarer skins make more pearls, up to %d times as many."):format(ns.PEARL_RATE[#ns.PEARL_RATE])
end

local function Skin(f)
    if f.look then local l = ns.LOOKS[f.look]; return L(l[1], l[2]) end
    return ns.SkinName(ns.Worn(f))
end

local function MoveButtons(f)
    local out = {}
    for _, t in ipairs({ "F", "S" }) do
        if f.tank ~= t and ns.Fits(f, t) then
            local full = ns.Room(t) < 1
            local other = full and ns.SwapFor(t)
            if other then
                out[#out + 1] = { ns.species[f.id].water ~= "B" and L("Byt ind", "Swap in") or t == "F" and L("Byt ind i fersk", "Swap into fresh") or L("Byt ind i salt", "Swap into salt"),
                    function() ns.Swap(f, t) end, { tip = L("Akvariet er fuldt. Bytter plads med %s.", "The aquarium is full. Trades places with %s."):format(ns.FishName(other)) } }
            else out[#out + 1] = { ns.species[f.id].water ~= "B" and L("Til akvariet", "To aquarium") or t == "F" and L("Til fersk", "To fresh") or L("Til salt", "To salt"),
                function() ns.Move(f, t) end, { off = full, tip = full and L("Akvariet er fuldt.", "The aquarium is full.") } }
            end
        end
    end
    if f.tank then out[#out + 1] = { L("Til reserven", "To the reserve"), function() ns.Move(f, nil) end } end
    return out
end

---------------------------------------------------------------- one fish
-- A line about a fish, put in the chat box for the player to send
function ns.ChatText(f)
    local s, r = ns.species[f.id], ns.FishRank(f)
    local facts = { f.name and s.name, Skin(f) .. (r > 1 and " (" .. ns.RarityName(r) .. ")" or ""), L("niveau %d", "level %d"):format(f.lv), f.w and ns.Weight(f.w), f.z and f.z ~= "?" and L("fanget i %s", "caught in %s"):format(f.z) }
    local text = {}
    for i = 1, 5 do if facts[i] then text[#text + 1] = facts[i] end end
    local line = ("GillMates: %s · %s"):format(ns.FishName(f), table.concat(text, " · ")):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|%c]", "")
    return line
end
function ns.ShowInChat(f)
    local open = ChatFrameUtil and ChatFrameUtil.OpenChat or ChatFrame_OpenChat
    if not open then return false end
    local text = ns.ChatText(f)
    open(text)
    return true
end
-- What the mood is made of, and the one thing that would help the most
local function MoodText(f)
    if not f.tank then return L("I reserven hviler fisken. Den vokser og laver perler, når den bor i et akvarie.", "In the reserve the fish rests. It grows and makes pearls when it lives in an aquarium.") end
    local have, most = ns.MoodParts(f)
    local text = L("Mad %d/50 · vand %d/30 · pynt %d/20", "Food %d/50 · water %d/30 · decorations %d/20"):format(have[1], have[2], have[3])
    if have[4] > 0 then text = text .. L(" · ven og tid på dagen +%d", " · friend and time of day +%d"):format(have[4]) end
    local worst, gap = nil, 6
    for i = 1, 3 do if most[i] - have[i] > gap then worst, gap = i, most[i] - have[i] end end
    local help = ({ L("Fodr den, så stiger humøret mest.", "Feeding it helps the most."), L("Skrub ruden, så stiger humøret mest.", "Scrubbing the glass helps the most."),
        L("Mere pynt hjælper mest.", "More decorations help the most.") })[worst]
    if worst == 3 and ns.WishMet(f) == false then help = L("At opfylde ønsket hjælper mest.", "Granting its wish helps the most.") end
    return text .. "\n" .. (help or L("Glade fisk vokser hurtigere og laver flere perler.", "Happy fish grow faster and make more pearls."))
end
local function GrowText(f)
    local h = ns.HoursToLevel(f)
    if not h then return "" end
    if h < 1 then return "\n" .. L("Næste niveau om under en time.", "Next level in less than an hour.") end
    return "\n" .. L("Næste niveau om cirka %d timer med det humør, den har nu.", "Next level in about %d hours in its present mood."):format(math.floor(h + 0.5))
end
local sure, dressing, trying -- dressing: the skins are on show for this fish, trying: one of them
local reveal -- the picker was just asked for, so the list shows it
-- The others that live in the same place, to step through without going back to the list
local function Neighbours(f)
    local all = f.tank and ns.InTank(f.tank) or {}
    if not f.tank then for _, o in ipairs(ns.db.fish) do if not o.tank then all[#all + 1] = o end end end
    for i, o in ipairs(all) do
        if o.u == f.u and #all > 1 then return all[(i - 2) % #all + 1], all[i % #all + 1] end
    end
end
function ns.Card(f)
    local s, r = ns.species[f.id], ns.FishRank(f)
    local clean = f.tank and ns.WaterClean(f.tank)
    local mood, way = ns.Mood(f, clean), ns.WAYS[ns.Way(f)]
    local items = {
        { text = "", buttons = { { L("Tilbage", "Back"), function() ns.scene.Select(nil) end } } },
        { hero = true, fish = { f.id, trying and dressing == f.u and ns.Style(f.id, trying) or ns.FishStyle(f, true) }, stage = ns.Growing(f), title = ns.FishName(f), color = Rank(r),
            sub = ("%s · %s%s"):format(Skin(f), ns.RarityName(r), f.name and " · " .. s.name or "") },
        { title = L("Niveau %d af 10", "Level %d of 10"):format(f.lv), sub = (f.sp and L("Specimen, fuldt udvokset", "Specimen, fully grown") or ({ L("Unge. Bliver halvvoksen på niveau 3.", "Young. Half grown at level 3."), L("Halvvoksen. Bliver voksen på niveau 6.", "Half grown. Adult at level 6."), L("Voksen", "Adult") })[f.lv < 3 and 1 or f.lv < 6 and 2 or 3]) .. GrowText(f), bar = { f.lv > 9 and 1 or f.xp / (10 * f.lv), C.gold } },
        { title = L("Mæthed %d %%", "Fullness %d%%"):format(f.fd), bar = { f.fd / 100, f.fd < 38 and C.bad or C.good } },
        { title = L("Humør %d %%", "Mood %d%%"):format(mood), sub = MoodText(f), bar = { mood / 100, { 0.95, 0.55, 0.65 } } },
    }
    local facts = {}
    if f.w then facts[#facts + 1] = L("Vægt: %s", "Weight: %s"):format(ns.Weight(f.w)) end
    if f.z and f.z ~= "?" then facts[#facts + 1] = L("Fanget i %s", "Caught in %s"):format(f.z) end
    facts[#facts + 1] = L("Lever i %s", "Lives in %s"):format(s.water == "F" and L("ferskvand", "fresh water") or s.water == "S" and L("saltvand", "salt water") or L("fersk- og saltvand", "fresh and salt water"))
    facts[#facts + 1] = L(way[1], way[2])
    local _, trait = ns.Trait(f)
    facts[#facts + 1] = "|cffffd86b" .. L(trait[2], trait[3]) .. "|r: " .. L(trait[4], trait[5])
    local pal = ns.Pal(f)
    if pal then facts[#facts + 1] = pal.tank == f.tank and L("Bedste ven: %s.", "Best friend: %s."):format(ns.FishName(pal)) or L("Savner %s, som bor et andet sted.", "Misses %s, who lives elsewhere."):format(ns.FishName(pal)) end
    if way[3] then
        local met = ns.WishMet(f)
        facts[#facts + 1] = met and L("Ønsket er opfyldt: %s.", "Wish granted: %s."):format(L(way[3], way[4])) or L("Ønsker sig %s.", "Wishes for %s."):format(L(way[3], way[4]))
    end
    local before, after = Neighbours(f)
    if before then
        local back = items[1].buttons
        back[2] = { L("Forrige", "Previous"), function() ns.scene.Select(before.u) end }
        back[3] = { L("Næste", "Next"), function() ns.scene.Select(after.u) end }
    end
    -- What one most often wants to do with a fish, right under its portrait
    local main = { { L("Giv navn", "Name it"), function() ns.Fire("rename", f) end } }
    main[#main + 1] = { f.favorite and L("Fjern favorit", "Remove favourite") or L("Favorit", "Favourite"), function()
        f.favorite = not f.favorite or nil
        ns.Fire("fish")
        Again()
    end, { lit = f.favorite } }
    local rank = ns.LookRank(f.id)
    if rank > 0 then
        main[#main + 1] = { L("Skift udseende", "Change look"), function()
            f.look = (f.look or 0) + 1
            if f.look > rank then f.look = nil end
            if A then A.ChangedLook(f) end
            ns.Fire("fish")
        end }
    end
    if ns.CanDress(f) then main[#main + 1] = { L("Skins", "Skins"), function() dressing, trying = dressing ~= f.u and f.u or nil, nil; reveal = dressing ~= nil; Again() end, { lit = dressing == f.u } } end
    for _, b in ipairs(MoveButtons(f)) do main[#main + 1] = b end
    table.insert(items, 3, { text = "", buttons = main })
    if ns.db.opts.naturals and (f.look or ns.Worn(f) ~= "nat") then
        table.insert(items, 4, { text = L("Kun naturfarver er slået til, så akvariet viser ikke skins og udseender.", "Natural colours only is on, so the aquarium does not show skins and looks."),
            buttons = { { L("Vis skins", "Show skins"), function() ns.db.opts.naturals = nil; ns.Fire("fish"); Again() end } } })
    end
    if dressing == f.u then
        local db, skins = ns.db, {}
        for _, k in ipairs(ns.skins) do
            if (db.skins[k.key] or k.key == f.sk) and not k.secret then
                local on, price = not f.look and ns.Worn(f) == k.key, ns.SkinPrice(f, k.key)
                skins[#skins + 1] = { ns.SkinName(k.key) .. (on and "" or " · " .. price), function() trying = k.key; Again() end, { lit = trying == k.key or on and not trying, tip = ns.RarityName(k.rank) } }
            end
        end
        local row = { text = L("Giv fisken et skin, du har fundet. Tallet er prisen i perler. Dens eget skin er altid gratis.", "Give the fish a skin you have found. The number is the price in pearls. Its own skin is always free."), color = C.text, buttons = skins }
        row.reveal, reveal = reveal, nil
        table.insert(items, 4, row)
        if trying and (trying ~= ns.Worn(f) or f.look) then
            local price = trying == ns.Worn(f) and 0 or ns.SkinPrice(f, trying)
            table.insert(items, 5, { text = "", buttons = { { L("Tag %s på for %d perler", "Wear %s for %d pearls"):format(ns.SkinName(trying), price),
                function() local key = trying; trying, dressing = nil, nil; ns.Dress(f, key); Again() end, { kind = "main", off = db.pearls < price } },
                { L("Fortryd", "Cancel"), function() trying, dressing = nil, nil; Again() end } } })
        end
    end
    items[#items + 1] = { text = table.concat(facts, "\n"), color = C.text }
    local wish = f.tank and ns.WishMet(f) == false and ns.WishDecor(f)
    if wish and #wish > 0 then
        local cells, db = {}, ns.db
        for _, d in ipairs(wish) do
            local n = db.store[d.key] or 0
            cells[#cells + 1] = { art = d.plant and "p_" .. d.key .. "Lav" or "d_" .. d.key, tip = ns.Named(d),
                tip2 = n > 0 and L("%d på lager", "%d in storage"):format(n) .. ". " .. L("Klik for at stille den op.", "Click to place it.")
                    or db.level < d.level and L("Kræver niveau %d", "Needs level %d"):format(d.level) or L("%s perler", "%s pearls"):format(ns.Num(d.price)),
                click = function() if (db.store[d.key] or 0) > 0 then ns.PlaceDecor(d.key, f.tank); Again() else ns.window.OpenTab("butik") end end }
        end
        items[#items + 1] = { text = L("En af disse opfylder ønsket. Klik for at gå til butikken.", "Any of these grants the wish. Click to go to the shop."), color = C.gold }
        items[#items + 1] = { cells = cells }
    end
    if A then for _, row in ipairs(A.FishJournal(f)) do items[#items + 1] = row end end
    if ns.extras then items[#items + 1] = ns.extras.FishRow(f) end
    local act = {}
    if ns.extras then act[#act + 1] = ns.extras.CompareButton(f) end
    if A then act[#act + 1] = { L("Se art i album", "View species in album"), function() A.Open(f.id) end } end
    if ns.book.PageOf(f.id) then act[#act + 1] = { L("Fiskenes bog", "The Book of Fishes"), function() ns.book.Open(f.id) end, { icon = "samling" } } end
    act[#act + 1] = { L("Vis i chat", "Show in chat"), function() ns.ShowInChat(f) end, { tip = L("Skriver om fisken i chatten. Du sender selv med Enter.", "Writes about the fish in chat. You send it yourself with Enter.") } }
    act[#act + 1] = f.favorite and { L("Sæt fri", "Set free"), function() end, { off = true, tip = L("Favoritter kan ikke sættes fri. Fjern favorit først.", "Favourites cannot be set free. Remove favourite first.") } }
        or sure == f.u and { L("Sikker? Sæt fri", "Sure? Set free"), function()
        sure = nil
        ns.scene.Select(nil)
        ns.SetFree({ f })
    end, { kind = "danger" } } or { L("Sæt fri", "Set free"), function() sure = f.u; Again() end }
    if r > 1 then
        local times = tostring(ns.PEARL_RATE[r])
        if ns.Num(1000):sub(2, 2) ~= "," then times = times:gsub("%.", ",") end
        items[#items + 1] = { text = L("Den laver %s gange så mange perler som en almindelig fisk.", "It makes %s times as many pearls as a common fish."):format(times) }
    end
    items[#items + 1] = { text = (ns.FREE_PEARLS[r] == 1 and L("Sættes den fri, giver den %d artspoint og 1 perle.", "Set free, it gives %d species points and 1 pearl.")
        or L("Sættes den fri, giver den %d artspoint og %d perler.", "Set free, it gives %d species points and %d pearls.")):format(ns.FREE_POINTS[r], ns.FREE_PEARLS[r]), buttons = act }
    return items
end
ns.On("select", function() sure, dressing, trying = nil, nil, nil end)

---------------------------------------------------------------- fish
local kind, sureAll = "all", false
local sorting, wanted, needle = "rank", nil, nil -- the display text and its folded comparison form
local SORTS = {
    { "rank", "Sjældenhed", "Rarity" }, { "name", "Navn", "Name" }, { "new", "Nyeste", "Newest" }, { "level", "Niveau", "Level" }, { "mood", "Humør", "Mood" },
}
L("Sjældenhed", "Rarity"); L("Nyeste", "Newest"); L("Niveau", "Level"); L("Humør", "Mood")
local function Matches(f)
    if not needle then return true end
    return f.name and ns.FoldName(f.name):find(needle, 1, true)
        or ns.FoldName(ns.species[f.id].name):find(needle, 1, true)
        or ns.FoldName(Skin(f)):find(needle, 1, true)
        or ns.FoldName(ns.RarityName(ns.FishRank(f))):find(needle, 1, true)
end
local function LearnToFish()
    return L("Ny med fiskestang? Lær fiskeri hos en fiskelærer, og køb en stang hos en forhandler af fiskegrej. Vagterne i de store byer viser vej.",
        "New to fishing? Learn it from a fishing trainer and buy a pole from a fishing supplier. The guards in the large cities show the way.")
end
function P.fisk()
    local db, items = ns.db, {}
    local dup = ns.Duplicates()
    local undo, cost = ns.Freed()
    undo = undo > 0 and { text = undo == 1 and L("1 fisk er sat fri.", "1 fish was set free.") or L("%d fisk er sat fri.", "%d fish were set free."):format(undo), color = C.text,
        buttons = { { L("Fortryd", "Undo"), function() ns.UndoFree(); Again() end, { kind = "main", tip = L("Du kan fortryde i fem minutter. Det koster de %d perler, du fik.", "You can undo for five minutes. It costs the %d pearls you got."):format(cost) } } } } or nil
    if #db.fish == 0 then
        wanted, needle = nil, nil
        items[1] = { text = L("Her er tomt endnu. Fang en fisk i spillet, så flytter den ind. Den første af hver art lever altid.",
            "Nothing here yet. Catch a fish in the game and it moves in. The first of every species always lives."), color = C.text }
        items[2] = { text = LearnToFish() }
        if ns.extras then
            for _, row in ipairs(ns.extras.HereRows()) do items[#items + 1] = row end
            items[#items + 1] = { text = "", buttons = { { L("Feltguide", "Field guide"), function() ns.window.OpenTab("felt") end } } }
        end
        if undo then table.insert(items, 1, undo) end
        return items
    end
    local buttons = {}
    for _, k in ipairs({ { "all", L("Alle", "All") }, { "F", L("Fersk", "Fresh") }, { "S", L("Salt", "Salt") } }) do
        buttons[#buttons + 1] = { k[2], function() kind = k[1]; Again() end, { lit = kind == k[1] } }
    end
    if #db.fish > 8 or wanted then
        local now
        for _, o in ipairs(SORTS) do if o[1] == sorting then now = L(o[2], o[3]) end end
        items[1] = { search = { L("Søg efter en fisk", "Find a fish"), wanted, function(text)
            wanted = text ~= "" and text or nil
            needle = wanted and ns.FoldName(wanted:match("^%s*(.-)%s*$"))
            Again()
        end }, buttons = { ns.MenuButton(now, function()
            local rows = {}
            for i, o in ipairs(SORTS) do rows[i] = { L(o[2], o[3]), function() sorting = o[1]; Again() end, { lit = sorting == o[1] } } end
            return rows
        end, { tip = L("Vælg rækkefølgen", "Choose the order") }) } }
    end
    -- Setting many free is a thing of its own: a quiet word at the edge, then what it means, and only then the button
    if #dup == 0 then sureAll = false end
    if #dup > 0 and not sureAll then
        buttons[#buttons + 1] = { #dup == 1 and L("1 dublet …", "1 duplicate …") or L("%d dubletter …", "%d duplicates …"):format(#dup), function() sureAll = true; Again() end, { quiet = true } }
    end
    items[#items + 1] = { text = "", buttons = buttons }
    if sureAll then
        items[#items + 1] = { text = L("Favoritter, navngivne, rekorder, sjældne og fisk i akvarierne bliver.", "Favourites, named fish, records, rare ones and those in the aquariums stay."), color = C.text, buttons = {
            { #dup == 1 and L("Sæt 1 dublet fri", "Set 1 duplicate free") or L("Sæt %d dubletter fri", "Set %d duplicates free"):format(#dup), function()
                sureAll = false
                local current = ns.Duplicates()
                if #current > 0 then ns.SetFree(current) else Again() end
            end, { kind = "danger" } },
            { L("Fortryd", "Cancel"), function() sureAll = false; Again() end } } }
    end
    if undo then table.insert(items, 1, undo) end
    local clean = { F = ns.WaterClean("F"), S = ns.WaterClean("S") }
    local groups = { F = {}, S = {}, pond = {} }
    local same = {}
    for _, f in ipairs(db.fish) do
        if (kind == "all" or ns.Fits(f, kind)) and Matches(f) then
            local key = not f.favorite and not f.tank and not f.name and not f.w and not f.sp and not f.look and not f.wear and f.id .. f.sk
            if key and same[key] then same[key].n = same[key].n + 1; if f.lv > same[key].f.lv then same[key].f = f end
            else
                local e = { f = f, n = 1 }
                if key then same[key] = e end
                table.insert(groups[f.tank or "pond"], e)
            end
        end
    end
    local mood = {}
    if sorting == "mood" then for _, f in ipairs(db.fish) do if f.tank then mood[f.u] = ns.Mood(f, clean[f.tank]) end end end
    local function Before(a, b) -- nil: the usual order decides
        local x, y
        if sorting == "name" then x, y = ns.FishName(b), ns.FishName(a)
        elseif sorting == "new" then x, y = a.u, b.u
        elseif sorting == "level" then x, y = a.lv, b.lv
        elseif sorting == "mood" then x, y = mood[b.u] or 999, mood[a.u] or 999 end -- the ones that need something first
        if x ~= y then return x > y end
    end
    -- The fish that live here come first, then the goals, and the reserve last because it can be long
    local function Goals()
        if A then for _, row in ipairs(A.GoalRows()) do items[#items + 1] = row end end
        local goal, look = ns.NextGoals()
        if goal or look then items[#items + 1] = { head = L("Næste mål", "Next goals") } end
        if goal then
            local th, count = goal.theme, nil
            if goal.step == "decor" then
                count = L("Passende pynt: %d af %d. Så flytter en snegl ind.", "Matching decorations: %d of %d. Then a snail moves in."):format(goal.have, goal.need)
            elseif goal.step == "gather" then count = L("Du har fiskene. Tryk på Saml fiskene under Temaer.", "You have the fish. Press Gather fish under Themes.")
            else count = L("Fisk fra %s: %d af %d. Så er baggrunden din.", "Fish from %s: %d of %d. Then the background is yours."):format(ns.Places(th.zone), goal.have, goal.need) end
            items[#items + 1] = { bag = th.key, title = ns.Named(th), sub = count, bar = { min(1, goal.have / goal.need), C.gold }, click = function() ns.scene.Select(nil); db.view = goal.tank; ns.window.tab = "tema"; ns.Fire("size") end }
        end
        if look then
            local l = ns.LOOKS[look.look]
            items[#items + 1] = { fish = { look.id, ns.Style(look.id, "nat", look.look) }, title = ns.species[look.id].name,
                sub = L("Artspoint: %d af %d. Så får du udseendet %s.", "Species points: %d of %d. Then you get the look %s."):format(look.have, look.need, L(l[1], l[2])), bar = { look.have / look.need, C.gold } }
        end
    end
    local shown = 0
    for _, g in ipairs({ "F", "S", "pond" }) do
        local list = groups[g]
        if g == "pond" and not wanted then Goals() end
        shown = shown + #list
        if #list > 0 then
            table.sort(list, function(a, b)
                local first = Before(a.f, b.f)
                if first ~= nil then return first end
                if g == "pond" and a.f.favorite ~= b.f.favorite then return a.f.favorite and true or false end
                local x, y = ns.FishRank(a.f), ns.FishRank(b.f)
                if x ~= y then return x > y end
                if a.f.id ~= b.f.id then return ns.species[a.f.id].name < ns.species[b.f.id].name end
                return a.f.u < b.f.u
            end)
            items[#items + 1] = { head = g == "pond" and L("I reserven", "In the reserve") or ns.WaterName(g),
                right = g ~= "pond" and L("%d af %d", "%d of %d"):format(ns.CountIn(g), ns.Size(g).fish) or nil }
            for _, e in ipairs(list) do
                local f = e.f
                local sub = { L("Niveau %d", "Level %d"):format(f.lv) }
                local feel = f.tank and ns.Mood(f, clean[f.tank])
                if f.tank and ns.WishMet(f) == false then sub[#sub + 1] = "|cfffad475" .. L("har et ønske", "has a wish") .. "|r" end
                local first = { ns.Species(f), Skin(f) }
                if not first[1] then first = { Skin(f) } end
                if ns.FishRank(f) > 1 then first[#first + 1] = ns.RarityName(ns.FishRank(f)) end
                if f.w then first[#first + 1] = ns.Weight(f.w) end
                if f.sp then first[#first + 1] = "specimen" end
                local function Choices()
                    local go = MoveButtons(f)
                    go[#go + 1] = { L("Giv navn", "Name it"), function() ns.Fire("rename", f) end }
                    go[#go + 1] = { f.favorite and L("Fjern favorit", "Remove favourite") or L("Favorit", "Favourite"), function() f.favorite = not f.favorite or nil; ns.Fire("fish"); Again() end }
                    if ns.book.PageOf(f.id) then go[#go + 1] = { L("Slå op i Fiskenes bog", "Look up in The Book of Fishes"), function() ns.book.Open(f.id) end } end
                    return go
                end
                items[#items + 1] = { fish = { f.id, ns.FishStyle(f) }, stage = ns.Growing(f), title = ns.FishName(f) .. (e.n > 1 and (" ×%d"):format(e.n) or ""), color = Rank(ns.FishRank(f)),
                    sub = table.concat(first, " · ") .. "\n" .. table.concat(sub, " · "), buttons = { { "···", function(b) ns.Menu(b, Choices()) end } },
                    bar = feel and { feel / 100, feel < 38 and C.bad or feel < 60 and C.gold or C.good } or nil, thin = true, tip = feel and L("Humør %d %%", "Mood %d%%"):format(feel) or nil, click = function() ns.scene.Select(f.u) end }
            end
        end
    end
    if shown == 0 then items[#items + 1] = { text = L("Ingen fisk passer.", "No fish match.") } end
    return items
end

---------------------------------------------------------------- themes
function P.tema()
    local db, t = ns.db, ns.db.view
    local on, tank = ns.ActiveTheme(t), ns.Tank(t)
    local items = { { text = on and L("%s er fuldendt. Fiskene her laver 25 %% flere perler.", "%s is complete. The fish here make 25%% more pearls."):format(ns.Named(on))
        or L("Saml tre fisk fra samme farvand, så er baggrunden din. Stil to stykker passende pynt til, så flytter en snegl ind og holder ruden ren.",
            "Gather three fish from the same water and the background is yours. Add two matching decorations and a snail moves in to keep the glass clean."), color = C.text } }
    local function Add(th)
        local own, title = db.ownThemes[th.key], ns.Named(th)
        local buttons, sub = {}, nil
        if th.zone then
            local n, d, has = ns.ThemeFish(th, t), ns.ThemeDecor(th, t)
            local names, caught = {}, 0
            for _, k in ipairs(th.decor) do names[#names + 1] = (has[k] and "|cff85db8c" or "|cffc8d6d6") .. ns.Named(ns.decorBy[k]) .. "|r" end
            for _, f in ipairs(db.fish) do if ns.Zone(f.z) == th.zone and ns.Fits(f, t) then caught = caught + 1 end end
            sub = L("%s\nFisk: %d/%d, du har %d\nPynt: %s%s", "%s\nFish: %d/%d, you have %d\nDecor: %s%s"):format(ns.Places(th.zone), min(n, ns.THEME_FISH), ns.THEME_FISH, caught, table.concat(names, ", "),
                db.themeGoals[th.key] == 2 and L("\nSneglen er flyttet ind", "\nThe snail has moved in") or "")
            local step = (db.themeGoals[th.key] or 0) + 1
            if A and step <= 2 then buttons[#buttons + 1] = A.PinButton("theme", th.key, step, t) end
            if caught > 0 then buttons[#buttons + 1] = { L("Saml fiskene", "Gather fish"), function()
                local c = ns.FillTheme(th, t)
                if db.ownThemes[th.key] then ns.UseTheme(th.key, t) end
                ns.Say(L("%d fisk fra %s er sat i akvariet. Resten er i reserven.", "%d fish from %s are in the aquarium. The rest are in the reserve."):format(c, ns.Places(th.zone)))
            end } end
        else
            sub = own and L("Din baggrund", "Your background") or db.level < th.level and L("Kræver niveau %d", "Needs level %d"):format(th.level) or L("%d perler", "%d pearls"):format(th.price)
        end
        if tank.theme == th.key then table.insert(buttons, 1, { L("I brug", "In use"), function() end, { lit = true } })
        elseif own or not th.zone then
            table.insert(buttons, 1, { own and L("Brug", "Use") or L("Køb", "Buy"), function() ns.UseTheme(th.key, t) end, { off = not own and (db.level < th.level or db.pearls < th.price) } })
        end
        return { bag = th.key, dim = not own, title = title, color = on == th and C.gold or C.text, sub = sub, buttons = buttons, zone = th.zone }
    end
    local waters, plain = {}, {}
    for _, th in ipairs(ns.themes) do table.insert(th.zone and waters or plain, { th, Add(th) }) end
    local function Score(e) return (A and A.theme == e[1].key and 100000 or 0) + (db.themeGoals[e[1].key] or 0) * 1000 + ns.ThemeFish(e[1], t) * 10 + (e[2].buttons[1] and 1 or 0) end
    table.sort(waters, function(a, b) local x, y = Score(a), Score(b); if x ~= y then return x > y end return a[1].key < b[1].key end)
    if ns.layouts then for _, row in ipairs(ns.layouts.Rows(t)) do items[#items + 1] = row end end
    items[#items + 1] = { head = L("Farvande", "Waters") }
    for _, e in ipairs(waters) do items[#items + 1] = e[2] end
    items[#items + 1] = { head = L("Andre baggrunde", "Other backgrounds") }
    for _, e in ipairs(plain) do items[#items + 1] = e[2] end
    return items
end

---------------------------------------------------------------- shop
local GEARART = { filter = "u_filter", magnet = "u_magnet", fod = "u_fod" }
local function GearArt(key)
    if GEARART[key] then return GEARART[key] .. max(1, ns.GearLevel(key)) end
    return key == "krebs" and "u_krebs1" or "u_" .. key
end

-- The price comes right under the name. What is asked for first stands there instead.
local function Cost(need, price)
    if need then return "|cfff28569" .. need .. "|r" end
    return (ns.db.pearls >= price and "|cfffad475" or "|cffb0a080") .. L("%s perler", "%s pearls"):format(ns.Num(price)) .. "|r"
end

function P.butik()
    local db, t, items = ns.db, ns.db.view, {}
    items[1] = { head = L("Akvarier", "Aquariums") }
    for _, w in ipairs({ "F", "S" }) do
        local tank = ns.Tank(w)
        local z, q = ns.Size(w), ns.SIZES[tank.size + 1]
        items[#items + 1] = { bag = tank.theme, title = ("%s, %s"):format(ns.WaterName(w), L(z.da, z.en):lower()),
            sub = q and Cost(db.level < q.level and L("Kræver niveau %d", "Needs level %d"):format(q.level), q.price) .. "\n"
                .. L("Næste: %s, %d fisk og %d pynt.", "Next: %s, %d fish and %d decorations."):format(L(q.da, q.en):lower(), q.fish, q.decor) or L("Største størrelse, 14 fisk og 16 pynt", "Largest size, 14 fish and 16 decorations"),
            buttons = q and { { L("Udvid", "Expand"), function() ns.Expand(w) end, { off = db.level < q.level or db.pearls < q.price } } } }
    end
    items[#items + 1] = { head = L("Udstyr, %d af 30 trin", "Equipment, %d of 30 steps"):format(ns.GearSum()) }
    items[#items + 1] = { text = L("Udstyret passer begge akvarier. Hvert trin gør dem lidt mere selvkørende, og de sidste kræver tusindvis af rigtige fangster.",
        "Equipment serves both aquariums. Each step makes them a little more automatic, and the last ones take thousands of real catches.") }
    for _, g in ipairs(ns.GEAR) do
        local l = ns.GearLevel(g.key)
        local need, price = ns.GEAR_CATCHES[l + 1], g.price[l + 1]
        local sub = (l > 0 or g.key == "ur") and g.text(g.value[l]) or L("Ikke købt endnu", "Not bought yet")
        if g.key == "filter" then sub = sub .. "\n" .. L("Giver en strøm, som du drejer ved at klikke på filteret.", "Makes a current that you turn by clicking the filter.") end
        if price then
            local first = ns.GearIdle(g.key) and L("Kræver en snegl", "Needs a snail") or db.casts < need and L("Kræver %s fangster, du har %s", "Needs %s catches, you have %s"):format(ns.Num(need), ns.Num(db.casts)) or nil
            sub = Cost(first, price) .. "\n" .. sub .. "\n|cffd9e6c8" .. L("Næste: ", "Next: ") .. g.text(g.value[l + 1]) .. "|r"
        end
        items[#items + 1] = { art = GearArt(g.key), title = ("%s %d/5"):format(L(g.da, g.en), l), color = l == 5 and C.gold or nil, sub = sub, bar = { l / 5, C.gold },
            buttons = price and { { l > 0 and L("Opgrader", "Upgrade") or L("Køb", "Buy"), function() ns.BuyGear(g.key) end, { off = ns.GearIdle(g.key) or db.casts < need or db.pearls < price } } } }
    end
    items[#items + 1] = { head = L("Møbler", "Furniture") }
    for _, w in ipairs(ns.WOODS) do
        local own, on = db.woods[w.key], db.wood == w.key
        items[#items + 1] = { wood = w.c, title = L(w.da, w.en), color = on and C.gold or nil, sub = on and L("I brug", "In use") or own and L("Dit møbel", "Yours") or Cost(nil, w.price),
            buttons = not on and { { own and L("Brug", "Use") or L("Køb", "Buy"), function() ns.UseWood(w) end, { off = not own and db.pearls < w.price } } } or nil }
    end
    local z = ns.Size(t)
    items[#items + 1] = { head = L("Pynt, %d af %d i dette akvarie", "Decorations, %d of %d in this aquarium"):format(#ns.Tank(t).decor, z.decor) }
    local list = {}
    for _, d in ipairs(ns.decor) do
        if not d.souvenir or db.souvenirs[d.key] or (db.store[d.key] or 0) > 0 then list[#list + 1] = d end
    end
    table.sort(list, function(a, b)
        local x, y = (db.store[a.key] or 0) > 0, (db.store[b.key] or 0) > 0
        if x ~= y then return x end
        if (a.price or 0) ~= (b.price or 0) then return (a.price or 0) < (b.price or 0) end
        return a.key < b.key
    end)
    for _, d in ipairs(list) do
        local n, full = db.store[d.key] or 0, #ns.Tank(t).decor >= z.decor
        local out = 0
        for _, w in ipairs({ "F", "S" }) do for _, e in ipairs(ns.Tank(w).decor) do if e.k == d.key then out = out + 1 end end end
        local locked = not d.souvenir and db.level < d.level
        local gone = d.souvenir and n == 0
        if not gone then
            items[#items + 1] = { art = d.plant and "p_" .. d.key .. "Lav" or "d_" .. d.key, title = ns.Named(d) .. (out > 0 and L(" (%d stillet op)", " (%d placed)"):format(out) or ""),
                sub = n > 0 and L("%d på lager", "%d in storage"):format(n) or Cost(locked and L("Kræver niveau %d", "Needs level %d"):format(d.level), d.price),
                buttons = { { n > 0 and L("Stil op", "Place") or L("Køb", "Buy"), function() ns.PlaceDecor(d.key, t) end, { off = full or n == 0 and (locked or db.pearls < (d.price or 0)), tip = full and L("Akvariet har ikke plads til mere pynt.", "The aquarium has no room for more decorations.") or nil } } } }
        end
    end
    return items
end

---------------------------------------------------------------- album
local seek, seekFold = nil, nil -- what the album is searched for, and its folded form
-- A species is found by its name, its water, or a place where it was caught or can be caught
local function Sought(id)
    local s = ns.species[id]
    local function Hit(text) return ns.FoldName(text):find(seekFold, 1, true) end
    if Hit(s.name) or Hit(ns.WaterName(s.water)) then return true end
    for zone in pairs(ns.db.seen[id] or {}) do if Hit(zone) then return true end end
    return A ~= nil and A.LivesIn(id, Hit)
end
local function SeekRow()
    return { search = { L("Søg efter en art eller et sted", "Find a species or a place"), seek, function(text)
        seek = text ~= "" and text or nil
        seekFold = seek and ns.FoldName(seek:match("^%s*(.-)%s*$"))
        Again()
    end } }
end
function P.album()
    if A then
        if A.selected then return A.SpeciesRows(A.selected) end
        if A.suggest then return A.SuggestedRows() end
    end
    local db, items = ns.db, {}
    local known, hidden, live = {}, {}, #db.fish
    local big, bigHidden = {}, {}
    for id, s in pairs(ns.species) do
        if not seek or Sought(id) then
            if s.trophy then table.insert(db.album[id] and big or bigHidden, id) else table.insert(db.album[id] and known or hidden, id) end
        end
    end
    local function ByName(a, b) local x, y = ns.species[a].name, ns.species[b].name; if x ~= y then return x < y end return a < b end
    table.sort(known, ByName); table.sort(hidden, ByName)
    local function ByKind(a, b) -- all of one kind together, the lightest first
        local x, y = ns.looks["n" .. a], ns.looks["n" .. b]
        x, y = x and x.kin or "", y and y.kin or ""
        if x ~= y then return x < y end
        return ns.species[a].min < ns.species[b].min
    end
    table.sort(big, ByKind); table.sort(bigHidden, ByKind)
    items[1] = SeekRow()
    if ns.extras then items[2] = ns.extras.Navigation("album") end
    if seek then
        if #known + #hidden + #big + #bigHidden == 0 then items[#items + 1] = { text = L("Ingen arter passer. Prøv en del af navnet eller et sted.", "No species match. Try part of the name or a place.") } end
    else
        local skins, nskin = {}, 0
        local sample = known[1] or big[1] or 6303
        local kinds = 0
        for _, s in ipairs(ns.skins) do if db.skins[s.key] or not s.secret then kinds = kinds + 1
            local has = db.skins[s.key]
            if has then nskin = nskin + 1 end
            skins[#skins + 1] = { fish = { sample, ns.Style(sample, s.key), not has and { 0.02, 0.09, 0.12 } or nil }, tip = has and ns.SkinName(s.key) or L("Ikke fundet endnu", "Not found yet"), tip2 = ns.RarityName(s.rank) }
        end end
        local sou, nsou = {}, 0
        for _, d in ipairs(ns.decor) do
            if d.souvenir and not d.rare then
                local has = db.souvenirs[d.key]
                if has then nsou = nsou + 1 end
                local mine = has or ns.OwnsDecor(d.key) -- from the passport or Live Pond
                sou[#sou + 1] = { art = "d_" .. d.key, dim = not mine, tip = mine and ns.Named(d) or L("Ikke fundet endnu", "Not found yet"), tip2 = L("Land med griffen i %s", "Land on a flight in %s"):format(ns.Places(d.souvenir, true)) }
            end
        end
        items[#items + 1] = { text = L("%d af %d arter, %d af %d skins og %d levende fisk af %s fangster.", "%d of %d species, %d of %d skins and %d living fish from %s catches."):format(#known, #known + #hidden, nskin, kinds, live, ns.Num(db.casts)), color = C.text }
        if A then for _, row in ipairs(A.GoalRows()) do items[#items + 1] = row end end
        for _, kind in ipairs({ "species", "skins", "masters", "animals" }) do
            local prize, n = ns.NextPrize(kind), ns.Collected(kind)
            if prize then
                items[#items + 1] = { title = (kind == "species" and L("Ved %d arter får du %d perler", "%d species give %d pearls")
                    or kind == "masters" and L("Ved %d arter med udseendet Mester får du %d perler", "%d species with the Master look give %d pearls")
                    or kind == "animals" and L("Ved %d dyr på besøg får du %d perler", "%d visiting animals give %d pearls") or L("Ved %d skins får du %d perler", "%d skins give %d pearls")):format(prize[1], prize[2]),
                    sub = n .. "/" .. prize[1], bar = { min(1, n / prize[1]), C.gold } }
            end
        end
        local past = db.casts % ns.CATCH_GOAL
        items[#items + 1] = { title = L("Ved %s fangster får du %d perler", "%s catches give %d pearls"):format(ns.Num(db.casts - past + ns.CATCH_GOAL), ns.CATCH_PRIZE),
            sub = ns.Num(db.casts) .. "/" .. ns.Num(db.casts - past + ns.CATCH_GOAL), bar = { past / ns.CATCH_GOAL, C.gold } }
        items[#items + 1] = { head = L("Skins", "Skins") }
        items[#items + 1] = { text = L("En ny levende fisk får et tilfældigt skin: %s. Et episk eller legendarisk kommer senest om %d levende fisk.",
            "A new living fish gets a random skin: %s. An epic or legendary one comes within %d living fish."):format(ns.OddsText(), ns.SureIn()) .. RarePearls() }
        items[#items + 1] = { cells = skins }
        items[#items + 1] = { head = L("Souvenirs, %d af %d", "Souvenirs, %d of %d"):format(nsou, #sou) }
        items[#items + 1] = { cells = sou }
        for _, row in ipairs(ns.animals.Rows()) do items[#items + 1] = row end
        for _, row in ipairs(ns.hook.Rows()) do items[#items + 1] = row end
        local shells, has = {}, db.shells or {}
        for _, s in ipairs(ns.sand.SHELLS) do
            shells[#shells + 1] = { art = "skal_" .. s[1], dim = not has[s[1]], tip = has[s[1]] and L(s[3], s[4]) or L("Ikke fundet endnu", "Not found yet"),
                tip2 = has[s[1]] and L("Fundet: %d", "Found: %d"):format(has[s[1]]) or nil }
        end
        items[#items + 1] = { head = L("Skaller, %d af %d", "Shells, %d of %d"):format(ns.sand.ShellCount(), #shells) }
        items[#items + 1] = { text = db.shellPrize and L("Samlingen er fuldendt.", "The collection is complete.")
            or L("De ligger i sandet, nye hver dag. Tryk på Flyt pynt, grav dem fri, og klik på dem bagefter. Hele samlingen giver %d perler.", "They lie in the sand, new ones every day. Press Arrange, dig them out and click them afterwards. The whole collection gives %d pearls."):format(ns.sand.SHELL_PEARLS) }
        items[#items + 1] = { cells = shells }
        local secrets, nsec = {}, 0
        for i, s in ipairs(ns.SECRETS) do
            local has = db.eggs.found[i]
            if has then nsec = nsec + 1 end
            local tip = has and L(s[1], s[2]) or L("Ikke fundet endnu", "Not found yet")
            secrets[i] = not has and { art = "udraab", dim = true, tip = tip } or s.art and { art = s.art, tip = tip }
                or { fish = { sample, s.fish == "nemo" and ns.NEMO or ns.Style(sample, s.fish), s.shadow }, tip = tip }
        end
        items[#items + 1] = { head = L("Hemmeligheder, %d af %d", "Secrets, %d of %d"):format(nsec, #secrets) }
        items[#items + 1] = { text = L("Akvariet gemmer på hemmeligheder. Nogle kommer på bestemte dage, andre skal du selv finde.", "The aquarium hides secrets. Some come on certain days, others you must find yourself.") }
        items[#items + 1] = { cells = secrets }
        local letters = ns.Eggs and ns.Eggs.ReadLetters() or {}
        if #letters > 0 then
            items[#items + 1] = { head = L("Breve fra flasker", "Letters from bottles") }
            for _, text in ipairs(letters) do items[#items + 1] = { text = text, color = C.text } end
        end
    end
    local function Row(id)
        local a, r, p, g = db.album[id], ns.LookRank(id), ns.Points(id), ns.Goals(id)
        local best = ns.Best(id)
        local cols = {}
        for i = 1, 5 do
            local c = ns.RANKS[i]
            if a[i] > 0 then cols[#cols + 1] = ("|cff%02x%02x%02x%s %d|r"):format(c[2] * 255, c[3] * 255, c[4] * 255, ns.RarityName(i), a[i]) end
        end
        local goal = g[r + 1]
        items[#items + 1] = { fish = { id, ns.Style(id, "nat") }, title = ns.species[id].name, color = r > 2 and C.gold or nil,
            sub = L("%s fanget%s · levende: %s\n%s", "%s caught%s · living: %s\n%s"):format(ns.Num(ns.Caught(id)), best > 0 and L(", rekord ", ", record ") .. ns.Weight(best) or "", cols[1] and table.concat(cols, ", ") or "0",
                goal and L("%d af %d point til %s", "%d of %d points to %s"):format(p, goal, L(ns.LOOKS[r + 1][1], ns.LOOKS[r + 1][2])) or L("Alle tre udseender er dine", "All three looks are yours")),
            bar = { goal and p / goal or 1, r > 2 and C.gold or C.water }, click = A and function() A.Open(id) end }
    end
    local function Missing(list)
        local cells = {}
        for _, id in ipairs(list) do cells[#cells + 1] = { fish = { id, ns.Style(id, "nat"), { 0.02, 0.09, 0.12 } }, tip = ns.species[id].name,
            tip2 = ns.WaterName(ns.species[id].water) .. "\n" .. (A and A.WhereText(id) or L("Ikke fanget endnu", "Not caught yet")), click = A and function() A.Open(id) end } end
        items[#items + 1] = { cells = cells }
    end
    if #known > 0 then items[#items + 1] = { head = L("Dine arter", "Your species") } end
    for _, id in ipairs(known) do Row(id) end
    if #hidden > 0 then
        items[#items + 1] = { head = L("Mangler, %d arter", "Missing, %d species"):format(#hidden) }
        Missing(hidden)
    end
    if #big + #bigHidden > 0 then
        items[#items + 1] = { head = L("Trofæer, %d af %d", "Trophies, %d of %d"):format(#big, #big + #bigHidden) }
        items[#items + 1] = { text = L("Store fisk med vægten i navnet. De tæller ikke med som arter.", "Large fish with their weight in the name. They do not count as species.") }
    end
    for _, id in ipairs(big) do Row(id) end
    if #bigHidden > 0 then Missing(bigHidden) end
    return items
end

---------------------------------------------------------------- visits
function P.besoeg()
    ns.visit.Refresh()
    local o, items = ns.db.opts, {}
    items[1] = { text = L("Vælg en, der er på, eller skriv et navn. Dem med GillMates står øverst. Resten har det måske ikke, eller de har en ældre udgave.",
        "Pick someone who is online, or type a name. Those with GillMates are at the top. The rest may not have it, or have an older version."), color = C.text,
        buttons = { { L("Skriv et navn", "Type a name"), function() ns.Fire("askvisit") end, { kind = "main" } }, { L("Opdatér", "Refresh"), Again } } }
    items[2] = { title = L("Lad venner besøge dig", "Let friends visit"), sub = L("Gælder venner, også på Battle.net, dit guild og din gruppe.", "Applies to friends, also on Battle.net, your guild and group."),
        buttons = { { o.visits and L("Til", "On") or L("Fra", "Off"), function() o.visits = not o.visits; Again() end, { lit = o.visits } } } }
    items[3] = ns.visit.Sharing()
    local online = ns.visit.Online()
    items[4] = { head = L("På lige nu", "Online now") }
    if #online == 0 then items[5] = { text = L("Ingen fra vennelisten, din gruppe eller dit guild er på.", "Nobody from your friends list, group or guild is online.") } end
    for _, e in ipairs(online) do
        local name, to = e[1], e[3]
        items[#items + 1] = { title = name, color = e[4] and C.good or nil, sub = e[2] .. (e[4] and " · " .. L("har GillMates", "has GillMates") or ""),
            buttons = { { L("Besøg", "Visit"), function() ns.visit.Ask(name, to) end, { lit = e[4] } } } }
    end
    for _, row in ipairs(ns.visit.BookRows()) do items[#items + 1] = row end
    return items
end

---------------------------------------------------------------- log
function P.log()
    local db, items = ns.db, { { head = L("Dagens opgaver", "Daily jobs") } }
    local jobs = ns.Jobs()
    for i = 1, 3 do
        local text, n, goal = ns.JobText(jobs[i])
        items[#items + 1] = { title = text, color = jobs[i].done and C.good or nil, sub = jobs[i].done and L("Klaret", "Done") or L("%d af %d, giver %d perler", "%d of %d, gives %d pearls"):format(n, goal, ns.JOB_PEARLS), bar = { n / goal, jobs[i].done and C.good or C.water } }
    end
    items[#items + 1] = { text = jobs.bonus and L("Alt er klaret i dag. Der er nye opgaver i morgen.", "All done for today. New jobs tomorrow.") or L("Klarer du alle tre, får du %d perler og 20 foder ekstra.", "Finish all three for %d more pearls and 20 food."):format(ns.JOB_BONUS) }
    local month = ns.Month()
    if month then
        local th = ns.themeBy[month.k]
        items[#items + 1] = { head = L("Månedens farvand", "Water of the month") }
        items[#items + 1] = { bag = th.key, title = ns.Named(th), color = month.done and C.good or nil, bar = { month.n / ns.MONTH_CATCH, month.done and C.good or C.water },
            sub = ns.Places(th.zone) .. "\n" .. (month.done and L("Klaret", "Done") or L("%d af %d fisk, giver %d perler", "%d of %d fish, gives %d pearls"):format(month.n, ns.MONTH_CATCH, ns.MONTH_PEARLS)) }
    end
    items[#items + 1] = { head = L("Seneste fangster", "Latest catches") }
    if #db.recent == 0 then items[#items + 1] = { text = L("Ingen nye fangster endnu.", "No new catches yet.") } end
    for _, c in ipairs(db.recent) do
        items[#items + 1] = { fish = { c.id, ns.Style(c.id, c.sk or "nat") }, title = ns.species[c.id].name .. (c.n > 1 and " ×" .. c.n or ""), color = c.sk and Rank(ns.skinBy[c.sk].rank) or nil,
            sub = (c.z ~= "?" and c.z or "") .. (c.w and " · " .. ns.Weight(c.w) or "") .. (c.sp and " · specimen" or "") .. (c.sk and L("\nLevende: ", "\nAlive: ") .. ns.SkinName(c.sk) .. (ns.skinBy[c.sk].rank > 1 and " · " .. ns.RarityName(ns.skinBy[c.sk].rank) or "") or "") }
    end
    items[#items + 1] = { head = L("Fiskeaddons", "Fishing addons") }
    items[#items + 1] = { text = ns.catch.mode == "tfl" and L("The Fishing Log melder dine fangster med deres rigtige vægt.", "The Fishing Log reports your catches with their real weight.")
        or L("Akvariet ser selv dine fangster, også når et andet addon tømmer posen lynhurtigt.", "The aquarium watches your catches itself, even when another addon loots in an instant."), color = C.text,
        buttons = { { L("Hent gamle fangster", "Read old catches"), function() ns.Fire("sync") end } } }
    for _, k in ipairs(ns.catch.KNOWN) do
        local on = ns.catch.Loaded(k[2])
        local got
        for _, r in ipairs(ns.catch.readers) do if r.name == k[1] and (r.total or 0) > 0 then got = r.total end end
        if on or got then
            items[#items + 1] = { title = k[1], color = C.good, sub = L(k[3], k[4]) .. (got and L("\nHusker %s fisk", "\nRemembers %s fish"):format(ns.Num(got)) or "") }
        end
    end
    local rest = {}
    for _, k in ipairs(ns.catch.KNOWN) do if not ns.catch.Loaded(k[2]) then rest[#rest + 1] = k[1] end end
    if #rest > 0 then items[#items + 1] = { text = L("Virker også med %s.", "Also works with %s."):format(table.concat(rest, ", ")) } end
    return items
end

---------------------------------------------------------------- options
function P.valg()
    local o, items = ns.db.opts, {}
    local function Switch(key, title, sub, after)
        items[#items + 1] = { title = title, sub = sub, buttons = { { o[key] and L("Til", "On") or L("Fra", "Off"), function() o[key] = not o[key]; if after then after() end; Again() end, { lit = o[key] } } } }
    end
    local langs, now, client = { { L("Automatisk", "Automatic"), function() o.lang = "auto"; ns.Fire("size") end, { lit = o.lang == "auto" } } }, ns.Lang(), ns.ClientLang()
    local chosen = langs[1][1]
    for _, l in ipairs(ns.LANGS) do -- another alphabet is only written with its own letters when the font has them
        langs[#langs + 1] = { l[4] and l[1] ~= now and l[1] ~= client and l[3] or l[2], function() o.lang = l[1]; ns.Fire("size") end, { lit = o.lang == l[1] } }
        if o.lang == l[1] then chosen = langs[#langs][1] end
    end
    items[1] = { title = L("Sprog", "Language"), buttons = { ns.MenuButton(chosen, function() return langs end) } }
    local zoom, small = {}, {}
    for z = 0, ns.MaxZoom() do if z ~= 1 then zoom[#zoom + 1] = { z == 0 and L("Automatisk", "Automatic") or z .. "×", function() o.zoom = z; ns.Fire("size") end, { lit = o.zoom == z } } end end
    for z = 1, 4 do small[#small + 1] = { z .. "×", function() o.small = z; ns.Fire("size") end, { lit = o.small == z } } end
    items[#items + 1] = { text = L("Størrelse på det store vindue", "Size of the large window"), color = C.text, buttons = zoom }
    items[#items + 1] = { text = L("Størrelse på det lille vindue", "Size of the small window"), color = C.text, buttons = small }
    local sizes, room = {}, ns.window.TextRoom()
    for i, n in ipairs({ L("Normal", "Normal"), L("Stor", "Large"), L("Størst", "Largest") }) do
        sizes[i] = { n, function() o.text = i > 1 and i or nil; Again() end, { lit = (o.text or 1) == i } }
    end
    if (o.text or 1) ~= ns.textNow then sizes[#sizes + 1] = { L("Genindlæs nu", "Reload now"), ReloadUI, { tip = L("Spillet genindlæser sine vinduer. Det tager et øjeblik.", "The game reloads its windows. It takes a moment.") } } end
    if room then items[#items + 1] = { text = L("Tekst og knapper. Ændringen kommer, når spillet genindlæses.", "Text and buttons. The change comes when the game reloads."), color = C.text, buttons = sizes } end
    local goals = {}
    for g = 60, 90, 10 do goals[#goals + 1] = { g .. " %", function() ns.db.goal = g; Again() end, { lit = ns.db.goal == g } } end
    items[#items + 1] = { text = L("Sneglene gør rent, til vandet er så klart:", "Snails clean until the water is this clear:"), color = C.text, buttons = goals }
    Switch("fishing", L("Lille vindue, mens du fisker", "Small window while fishing"), L("Det store kommer tilbage bagefter. Guide, album og fiskekort bliver åbne, mens du læser.", "The large one returns afterwards. Field guide, album and fish cards stay open while you read."))
    Switch("flight", L("Åbn på flyveture", "Open on flights"), L("Lukker igen, når du lander.", "Closes again when you land."))
    Switch("combat", L("Skjul i kamp", "Hide in combat"))
    Switch("afk", L("Pausefisk, når du er AFK", "Screensaver when you are AFK"), L("Fisk over hele skærmen, til du er tilbage.", "Fish across the whole screen until you are back."))
    Switch("weather", L("Vejr i akvariet", "Weather in the aquarium"), L("Følger vejret, hvor du er i spillet.", "Follows the weather where you are in the game."))
    local glass = {}
    for _, g in ipairs({ 15, 25, 40, 60, 80 }) do glass[#glass + 1] = { g .. " %", function() o.glass = g; ns.Fire("size") end, { lit = o.glass == g } } end
    items[#items + 1] = { text = L("Så tydeligt er vandet i pausefisk:", "How solid the water is in the screensaver:"), color = C.text, buttons = glass }
    Switch("toast", L("Vis fangster", "Show catches"), L("Et lille kort, når en levende fisk flytter ind.", "A small card when a living fish moves in."))
    Switch("ticker", L("Svar på hver fangst", "Answer every catch"), L("En kort linje med artspoint, når fisken ikke flytter ind.", "A short line with species points when the fish does not move in."))
    Switch("tooltip", L("Tekst på fisk i posen", "Text on fish in your bags"), L("Viser fangster og artspoint, når du holder musen over en fisk.", "Shows catches and species points when you point at a fish."))
    Switch("daily", L("Daglig linje i chatten", "Daily line in chat"), L("Dagens opgaver og perlerne på bunden, første gang du logger ind.", "The daily jobs and the pearls on the sand, the first time you log in."))
    Switch("wishes", L("Ønskebobler", "Wish bubbles"), L("En fisk viser en gang imellem, hvad den mangler.", "Now and then a fish shows what it is missing."))
    Switch("calm", L("Rolig visning", "Calm viewing"), L("Dæmper lys og lyn og viser færre partikler og almindelige fangstkort.", "Dims light and lightning and shows fewer particles and common catch cards."))
    local loud, fan = {}, {}
    for i, n in ipairs({ L("Fra", "Off"), L("Lav", "Low"), L("Mellem", "Medium"), L("Høj", "High") }) do
        loud[i] = { n, function() o.volume = i - 1; ns.Fire("sound", "goal"); Again() end, { lit = o.volume == i - 1 } }
    end
    for i, n in ipairs({ { "soft", L("Bobler", "Bubbles") }, { "bell", L("Klokker", "Bells") }, { "game", L("Spillets", "The game's") }, { "off", L("Fra", "Off") } }) do
        fan[i] = { n[2], function() o.fanfare = n[1]; ns.Fire("sound", "level"); Again() end, { lit = o.fanfare == n[1] } }
    end
    items[#items + 1] = { text = L("Akvariets lydstyrke", "Aquarium volume"), color = C.text, buttons = loud }
    items[#items + 1] = { text = L("Lyd ved nyt niveau og klarede mål. Spillets egen er kraftig og kan ikke skrues ned her.", "Sound for new levels and goals. The game's own is loud and cannot be turned down here."), color = C.text, buttons = fan }
    Switch("taps", L("Små lyde", "Small sounds"), L("Klik, foder, perler og køb.", "Clicks, food, pearls and purchases."))
    Switch("visits", L("Lad venner besøge dig", "Let friends visit"), L("Gælder venner, også på Battle.net, dit guild og din gruppe.", "Applies to friends, also on Battle.net, your guild and group."))
    Switch("naturals", L("Kun naturfarver", "Natural colours only"),
        L("Skins gemmes stadig, mens akvarierne viser arternes egne farver.", "Skins are kept while the tanks show the species' own colours."),
        function() ns.Fire("fish") end)
    Switch("button", L("Knap ved minikortet", "Minimap button"), nil, function() ns.Fire("minimap") end)
    for _, row in ipairs(ns.copy.Rows()) do items[#items + 1] = row end
    local s = ns.scene
    items[#items + 1] = { text = L("Version %s. Akvariet bruger %.2f ms pr. billede.", "Version %s. The aquarium uses %.2f ms per update."):format(ns.VERSION, s.ticks > 0 and s.cost / s.ticks or 0) }
    return items
end

---------------------------------------------------------------- guide
function P.guide()
    local items = {}
    local function Part(head, text, buttons)
        items[#items + 1] = { head = head }
        items[#items + 1] = { text = text, color = C.text, buttons = buttons }
    end
    items[1] = { head = "GillMates" }
    items[2] = { text = L("Din fangst bliver levende", "Your Catch Comes Alive"), color = C.text }
    Part(L("Sådan gør du", "How to play"), L("Klik i vandet for at fodre. Hold musen nede og træk for at skrubbe ruden. Mad, rent vand og pynt giver glade fisk, og glade fisk laver flere perler.",
        "Click the water to feed. Hold and drag to scrub the glass. Food, clean water and decorations make happy fish, and happy fish make more pearls."),
        { { L("Vis introen igen", "Show the intro again"), function() ns.Intro.Start() end } })
    Part(L("At lære at fiske", "Learning to fish"), LearnToFish())
    Part(L("Nye fisk", "New fish"), L("Hver rigtig fangst kan blive til en levende fisk, og cirka hver ottende gør det. Den første af hver art og dine rekorder lever altid. Er akvariet fuldt, venter fisken i reserven, til du bytter den ind.",
        "Every real catch can become a living fish, and about one in eight does. The first of each species and your records always live. If the aquarium is full, the fish waits in the reserve until you swap it in."))
    Part(L("Skins", "Skins"), L("Hver ny levende fisk får et tilfældigt skin: %s. Efter 40 fisk uden et episk eller legendarisk er det næste mindst episk. Fisken beholder sit skin. Det første af hvert trofæ er altid naturligt.",
        "Every new living fish gets a random skin: %s. After 40 fish without an epic or legendary one, the next is at least epic. A fish keeps its skin. The first of each trophy is always natural."):format(ns.OddsText()) .. RarePearls())
    Part(L("Sådan vokser fisk", "How fish grow"), L("Nye fisk er unger. De bliver halvvoksne på niveau 3 og voksne på niveau 6. Glade fisk vokser hurtigst. Trofæer og fisk, der slår din rekord, er store fra starten.",
        "New fish are young. They are half grown at level 3 and adult at level 6. Happy fish grow fastest. Trophies and fish that beat your record are large from the start."))
    Part(L("Genveje", "Shortcuts"), L("Rul med musehjulet over vandet for at ændre størrelsen. Escape går ét skridt tilbage. Du kan vælge en tast til at åbne akvariet i spillets indstillinger under Taster.",
        "Scroll the mouse wheel over the water to change the size. Escape goes one step back. You can choose a key that opens the aquarium in the game options under Keybindings."))
    Part(L("Tallene øverst", "The numbers on top"), L("Hold musen over niveau, perler, foder eller vand for at se, hvad de gør, og hvordan du får mere.", "Point at the level, pearls, food or water to see what they do and how to get more."))
    Part(L("Personlighed", "Personality"), L("Hver fisk har sit eget træk, som du kan se på måden, den svømmer på. Fisk, der bor sammen, kan blive venner. Venner er gladere og følges ad. Højreklik i vandet for at banke på ruden.",
        "Every fish has a trait of its own that shows in the way it swims. Fish that live together can become friends. Friends are happier and keep each other company. Right-click the water to tap the glass."))
    for _, row in ipairs(ns.SightRows()) do items[#items + 1] = row end
    Part(L("Perler", "Pearls"), L("Før musen hen over perlerne for at samle dem. Hver femte fangst giver også en perle, og det samme gør dagens opgaver og en voksende samling. Brug dem i butikken på pynt, større akvarier og udstyr, der langsomt lærer at passe akvariet for dig.",
        "Move the mouse over pearls to gather them. Every fifth catch brings a pearl too, and so do daily jobs and a growing collection. Spend them in the shop on decorations, larger aquariums and equipment that slowly learns to look after the aquarium for you."))
    Part(L("Sand og pynt", "Sand and decorations"), L("Tryk på Flyt pynt. Træk i sandet for at forme det, og træk pynten på plads. Tungt pynt synker i, og noget kan vælte. Fortryd går ét skridt tilbage. Klik på filteret for at dreje strømmen. Under Tema kan du gemme op til seks indretninger.",
        "Press Arrange. Drag in the sand to shape it, and drag decorations into place. Heavy ones sink in, and some can tip over. Undo goes one step back. Click the filter to turn the current. Under Themes you can save up to six layouts."))
    Part(L("Temaer og snegle", "Themes and snails"), L("Saml tre fisk fra samme farvand, så får du dets baggrund. Stil to stykker passende pynt til, så flytter en snegl ind og gør ruden ren. Alliance og Horde har hver deres vej til alle temaer.",
        "Gather three fish from the same water to get its background. Add two matching decorations and a snail moves in to clean the glass. Alliance and Horde each have their own way to every theme."))
    Part(L("Vejr", "Weather"), L("Regner, sner eller stormer det, hvor du er, kan det også ses i akvariet. Nogle fisk kigger op i regnen, sne gør dem langsommere, og lyn får dem til at fare sammen.",
        "Rain, snow and sandstorms where you are can be seen in the aquarium too. Some fish look up at the rain, snow slows them down, and lightning makes them jump."))
    Part(L("Souvenirs", "Souvenirs"), L("Når du lander efter en flyvetur, kan du finde en souvenir. Albummet viser hvor.", "You may find a souvenir when you land after a flight. The album shows where."))
    Part(L("Udseender", "Looks"), L("Hver fangst giver arten 1 point. Fisk, du sætter fri, giver flere. Pointene låser op for nye udseender.", "Each catch gives the species 1 point. Fish you set free give more. Points unlock new looks."))
    Part(L("Fiskenes bog", "The Book of Fishes"), L("Hver art har en side med et kobberstik, kendetegn, levested og hvad den kan bruges til. Siden åbner med din første fangst og vokser ved 10 og 50. Find bogen under Samling, eller skriv /gillmates bog.",
        "Every species has a page with an engraving, marks to know it by, where it lives and what it is good for. The page opens with your first catch and grows at 10 and 50. Find the book under Collection, or type /gillmates book."),
        { { L("Prøv", "Try it"), function() ns.book.Open() end } })
    Part(L("Mens du spiller", "While you play"), L("Vinduet bliver lille, når du fisker, og skjuler sig i kamp. Højreklik på knappen ved minikortet for det lille vindue.",
        "The window shrinks while you fish and hides in combat. Right-click the minimap button for the small window."))
    Part(L("Pausefisk", "Screensaver"), L("Lange rideture og ventetid: fyld hele skærmen med fisk, og se verden bagved. Brug knappen eller skriv /gillmates pause. Det slutter med Escape eller i kamp.",
        "For long rides and waiting: fill the whole screen with fish and see the world behind them. Use the button or type /gillmates screensaver. It ends with Escape or in combat."),
        { { L("Prøv", "Try it"), function() ns.window.Rest(true) end } })
    Part(L("Gæstebog", "Guest book"), L("Hos en ven kan du sende et hjerte, skrive en hilsen og se, hvilke arter I hver især mangler. Dine egne gæster står under Besøg. Begge skal have version 1.10 eller nyere.",
        "At a friend's you can send a heart, write a greeting and see which species each of you is missing. Your own guests are listed under Visit. You both need version 1.10 or newer."))
    Part(L("Venner", "Friends"), L("Tryk på Besøg for at se en vens akvarie. I skal begge have GillMates. Du kan også skrive /gillmates besøg Navn", "Press Visit to see a friend's aquarium. You both need GillMates. You can also type /gillmates visit Name"),
        { { L("Besøg", "Visit"), function() ns.window.OpenTab("besoeg") end } })
    return items
end
