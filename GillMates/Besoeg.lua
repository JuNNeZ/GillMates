-- Visits: ask a friend for a look at their aquarium. Sent as short addon messages, shown as a guest that is never saved.
local _, ns = ...
local L = ns.L
local floor = math.floor
local PREFIX, VERSION = "GillMates", "1"
local V = {}
ns.visit = V
local asked, incoming, answered = nil, nil, {}

local function Send(text, to)
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then C_ChatInfo.SendAddonMessage(PREFIX, text, "WHISPER", to) end
end

---------------------------------------------------------------- packing: known keys and bounded escaped labels
local MAX_CHUNK, MAX_CHUNKS = 230, 20
local MAX_LABEL_BYTES = 48

local function Encode(label)
    if type(label) ~= "string" then return "~" end
    label = label:gsub("[%c|]", ""):match("^%s*(.-)%s*$")
    if #label > MAX_LABEL_BYTES then
        local cut = MAX_LABEL_BYTES + 1
        while cut > 1 and label:byte(cut) >= 128 and label:byte(cut) < 192 do cut = cut - 1 end
        label = label:sub(1, cut - 1)
    end
    if label == "" then return "~" end
    return (label:gsub("[^A-Za-z0-9._ %-]", function(c) return ("%%%02X"):format(c:byte()) end))
end

local function Decode(label)
    if not label or label == "~" or #label > 3 * MAX_LABEL_BYTES then return end
    if label:gsub("%%[%x][%x]", ""):find("[^A-Za-z0-9._ %-]") then return end
    label = label:gsub("%%([%x][%x])", function(h) return string.char(tonumber(h, 16)) end)
    if #label == 0 or #label > MAX_LABEL_BYTES or label:find("[%c|]") then return end
    return label
end
-- Which species are in the album, as steps from one number to the next: 6289.2.8.1 ...
function V.PackSpecies()
    local ids, out, last = {}, {}, 0
    for id in pairs(ns.db.album) do local s = ns.species[id]; if s and not s.trophy and not s.mystery then ids[#ids + 1] = id end end
    table.sort(ids)
    for i, id in ipairs(ids) do out[i], last = id - last, id end
    return #out > 0 and table.concat(out, ".") or "0"
end
local function UnpackSpecies(text)
    local out, id, n = {}, 0, 0
    if not text or #text > 700 then return end
    for step in text:gmatch("%d+") do
        id, n = id + tonumber(step), n + 1
        if n > 200 then return end
        local s = ns.species[id]
        if s and not s.trophy then out[id] = true end
    end
    return out
end

-- The sand as 80 letters or digits, and how each decoration leans. Older versions skip both.
local INK = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local function PackSand(bed, decor)
    local out = {}
    if ns.IsBed(bed) then
        for i = 1, 159, 2 do local n = bed:byte(i) - 47; out[#out + 1] = INK:sub(n, n) end
        out = { "W," .. table.concat(out) }
    end
    for i, d in ipairs(decor) do
        local a, up = ns.Tilt(d.a), ns.Lift(d.up)
        if a or up or d.o or d.v then out[#out + 1] = ("A,%d,%d,%d,%s,%d"):format(i, a or 0, up or 0, d.o or "~", d.v and 1 or 0) end
    end
    return #out > 0 and ";" .. table.concat(out, ";") or ""
end
local function UnpackBed(text)
    if not text or #text ~= 80 or text:find("%W") then return end
    local n, out = {}, {}
    for i = 1, 80 do n[i] = INK:find(text:sub(i, i), 1, true) + 47; if n[i] > 108 then return end end
    for i = 1, 80 do out[i] = string.char(n[i], floor((n[i] + (n[i + 1] or n[i])) / 2 + 0.5)) end
    return table.concat(out)
end

function V.Pack(t)
    local tank, out = ns.Tank(t), {}
    ns.sand.Keep()
    local layout, label
    if ns.layouts then layout, label = ns.layouts.ForVisit(t) end
    local display = layout or tank
    out[1] = ("T,%s,%s,%d,%s"):format(VERSION, t, tank.size, display.theme)
    local fish, positions = ns.InTank(t), {}
    for i, f in ipairs(fish) do positions[f.u] = i end
    for _, f in ipairs(fish) do out[#out + 1] = ("F,%d,%s,%d,%d,%d,%d,%d,%d"):format(f.id, ns.Worn(f), f.lv, f.sp and 1 or 0, f.look or 0, (select(3, ns.Trait(f))), ns.Stage(f), ns.FishStyle(f, true) == ns.NEMO and 1 or 0) end
    for _, d in ipairs(display.decor) do out[#out + 1] = ("D,%s,%d,%d,%d"):format(d.k, d.x, d.y, d.f and 1 or 0) end
    for _, s in ipairs(tank.snails) do out[#out + 1] = ("S,%s"):format(s.k) end
    -- Older clients already skip unknown record types after T.
    if label then out[#out + 1] = "L," .. Encode(label) end
    if ns.db.opts.visitNames then
        for i, f in ipairs(fish) do
            local friend = positions[f.pal]
            if friend == i or friend and fish[friend].pal ~= f.u then friend = nil end
            local name = Encode(f.name)
            if name ~= "~" or friend then
                out[#out + 1] = ("N,%d,%s,%d"):format(i, name, friend or 0)
            end
        end
    end
    local pack = table.concat(out, ";")
    -- From 1.10: this aquarium has a guest book, and what has been caught, so two collections can be compared
    local more = (";V,2,%d;C,%d,%s"):format(ns.db.hearts or 0, ns.Collected("skins"), V.PackSpecies())
    if #pack + #more <= MAX_CHUNK * MAX_CHUNKS then pack = pack .. more end
    if ns.extras then
        local exhibit, caption = ns.extras.SharedExhibit()
        if exhibit then
            local extra = { "X," .. Encode(caption) }
            for _, f in ipairs(exhibit) do
                extra[#extra + 1] = ("Y,%d,%s,%d,%d,%s"):format(f.id, ns.Worn(f), f.look or 0, ns.Stage(f),
                    Encode(ns.db.opts.visitNames and f.name or nil))
            end
            local suffix = ";" .. table.concat(extra, ";")
            if #pack + #suffix <= MAX_CHUNK * MAX_CHUNKS then pack = pack .. suffix end
        end
    end
    local sand = PackSand(display.bed or layout and tank.bed, display.decor)
    if #pack + #sand <= MAX_CHUNK * MAX_CHUNKS then pack = pack .. sand end
    return pack
end

-- Everything from outside is checked against what this addon knows. A fish or decoration from a newer version is left out,
-- and anything malformed gives nil.
function V.Unpack(text, name)
    if #text > MAX_CHUNK * MAX_CHUNKS then return end
    local guest = { name = name, fish = {}, tank = { size = 1, theme = "soe", decor = {}, pearls = {}, algae = {}, snails = {}, growth = 0 } }
    for i = 1, ns.COLS * ns.ROWS do guest.tank.algae[i] = 0 end
    local z, extra, slots, seen, stands, placed = nil, {}, {}, 0, {}, 0
    guest.hidden = 0
    for part in text:gmatch("[^;]+") do
        local p = {}
        for v in part:gmatch("[^,]+") do p[#p + 1] = v end
        if p[1] == "T" then
            local size = tonumber(p[4])
            if z or p[2] ~= VERSION or p[3] ~= "F" and p[3] ~= "S" or not ns.SIZES[size] or not p[5] then return end
            guest.water = p[3]
            guest.tank.size, guest.tank.theme, z = size, ns.themeBy[p[5]] and p[5] or p[3] == "S" and "lag" or "soe", ns.SIZES[size]
        elseif not z then return
        elseif p[1] == "F" then
            local id, lv = tonumber(p[2]), tonumber(p[4])
            if not id or not p[3] or not lv or seen >= z.fish then return end
            seen = seen + 1 -- names and friends count every fish, also the ones left out
            if not ns.species[id] then guest.hidden = guest.hidden + 1
            else
            local look, trait, size = tonumber(p[6]), tonumber(p[7]), tonumber(p[8]) -- the size and Nemo came with 0.6.3
            guest.fish[#guest.fish + 1] = { u = -#guest.fish - 1, id = id, sk = ns.skinBy[p[3]] and p[3] or "nat", lv = ns.Clamp(floor(lv), 1, 10), sp = p[5] == "1" or nil, look = look and ns.LOOKS[look] and look or nil, st = size and (size == 1 or size == 2 or size == 3 or size == 4) and size or nil, nemo = p[9] == "1" or nil, xp = 0, fd = 70, pa = 0, tank = "G",
                tr = trait and ns.TRAITS[trait] and trait or #guest.fish % #ns.TRAITS + 1 }
            slots[seen] = guest.fish[#guest.fish]
            end
        elseif p[1] == "D" then
            local x, y = tonumber(p[3]), tonumber(p[4])
            if not p[2] or not x or not y or #guest.tank.decor >= z.decor then return end
            placed = placed + 1
            if ns.decorBy[p[2]] then
                stands[placed] = { k = p[2], x = ns.Clamp(floor(x), 0, 320), y = ns.Clamp(floor(y), 130, 178), f = p[5] == "1" or nil }
                table.insert(guest.tank.decor, stands[placed])
            end
        elseif p[1] == "W" then guest.tank.bed = guest.tank.bed or UnpackBed(p[2])
        elseif p[1] == "A" then
            local d = stands[tonumber(p[2])]
            if d then d.a, d.up, d.o, d.v = ns.Tilt(p[3]), ns.Lift(p[4]), (p[5] == "f" or p[5] == "r" or p[5] == "l") and p[5] or nil, p[6] == "1" and 1 or nil end
        elseif p[1] == "S" then
            if not p[2] or #guest.tank.snails > 12 then return end
            if ns.art["s_" .. p[2] .. "1"] then table.insert(guest.tank.snails, { k = p[2], x = z.x + 20 + #guest.tank.snails * 23 % (z.w - 40), y = 150 - #guest.tank.snails * 9 % 60 }) end
        elseif p[1] == "V" and not guest.hearts then
            guest.hearts = ns.Clamp(floor(tonumber(p[3]) or 0), 0, 99999)
        elseif p[1] == "C" and not guest.album then
            guest.skins, guest.album = ns.Clamp(floor(tonumber(p[2]) or 0), 0, 99), UnpackSpecies(p[3])
        elseif p[1] == "L" and not guest.layout then
            guest.layout = Decode(p[2])
        elseif p[1] == "X" and not guest.exhibit then
            guest.exhibit = { caption = Decode(p[2]), fish = {} }
        elseif p[1] == "Y" and guest.exhibit and #guest.exhibit.fish < 5 then
            local id, look, stage = tonumber(p[2]), tonumber(p[4]), tonumber(p[5])
            if ns.species[id] and ns.skinBy[p[3]] and stage and stage >= 1 and stage <= 4 and stage == floor(stage) then
                local fish = guest.exhibit.fish
                fish[#fish + 1] = { id = id, sk = p[3], look = ns.LOOKS[look] and look or nil, stage = stage, name = Decode(p[6]) }
            end
        elseif p[1] == "N" then
            local index, pal = tonumber(p[2]), tonumber(p[4])
            if index and index == floor(index) and index >= 1 and index <= z.fish and not extra[index] then
                extra[index] = { name = Decode(p[3]), pal = pal }
            end
        end
    end
    for i, f in pairs(slots) do
        local details = extra[i]
        if details then
            f.name = details.name
            local friend = slots[details.pal]
            local other = extra[details.pal]
            if friend and friend ~= f and other and other.pal == i then f.pal = friend.u end
        end
    end
    return z and guest or nil
end

function V.Card(f)
    local guest = ns.guest
    local species = ns.species[f.id]
    local friend = f.pal and ns.FishBy(f.pal)
    local title = ns.FishName(f)
    local facts = {
        L("Niveau %d af 10", "Level %d of 10"):format(f.lv),
        L("Skin: %s", "Skin: %s"):format(ns.SkinName(f.sk)),
    }
    if f.look and ns.LOOKS[f.look] then
        local style = ns.LOOKS[f.look]
        facts[#facts + 1] = L("Udseende: %s", "Look: %s"):format(L(style[1], style[2]))
    end
    if f.name then facts[#facts + 1] = L("Art: %s", "Species: %s"):format(species.name) end
    if friend then facts[#facts + 1] = L("Bedste ven: %s", "Best friend: %s"):format(ns.FishName(friend)) end
    local items = {
        { text = "", buttons = { { L("Tilbage", "Back"), function() ns.scene.Select(nil) end } } },
        { hero = true, fish = { f.id, ns.FishStyle(f) }, title = title, sub = table.concat(facts, "\n") },
    }
    if guest and guest.layout then items[#items + 1] = { text = L("Delt indretning: %s", "Shared layout: %s"):format(guest.layout) } end
    return items
end

-- Two collections side by side: what both have, and what only one of you has
function V.Compare(guest)
    local both, mine, theirs = {}, {}, {}
    for id, s in pairs(ns.species) do
        if not s.trophy and not s.mystery then
            local a, b = ns.db.album[id] ~= nil, guest.album[id] == true
            if a and b then both[#both + 1] = id elseif a then mine[#mine + 1] = id elseif b then theirs[#theirs + 1] = id end
        end
    end
    for _, list in ipairs({ both, mine, theirs }) do table.sort(list, function(a, b) return ns.species[a].name < ns.species[b].name end) end
    return both, mine, theirs
end
function V.CompareRows(guest)
    local both, mine, theirs = V.Compare(guest)
    local rows = { { head = L("Jeres samlinger", "Your collections") },
        { text = L("Du har %d arter og %d skins. %s har %d arter og %d skins. %d arter har I begge.", "You have %d species and %d skins. %s has %d species and %d skins. You both have %d of the species.")
            :format(#both + #mine, ns.Collected("skins"), guest.name, #both + #theirs, guest.skins, #both) } }
    local function Cells(text, list)
        if #list == 0 then return end
        local cells = {}
        for i, id in ipairs(list) do if i <= 24 then cells[i] = { fish = { id, ns.Style(id, "nat") }, tip = ns.species[id].name, tip2 = ns.albumPlus.WhereHint(id) } end end
        rows[#rows + 1] = { text = text:format(#list) }
        rows[#rows + 1] = { cells = cells }
    end
    Cells(L("%d arter, du mangler:", "%d species you are missing:"), theirs)
    Cells(L("%d arter, kun du har:", "%d species only you have:"), mine)
    return rows
end

function V.Rows()
    local guest = ns.guest
    if not guest then return {} end
    local items = {
        { head = L("På besøg hos %s", "Visiting %s"):format(guest.name) },
        { text = guest.layout and L("Delt indretning: %s", "Shared layout: %s"):format(guest.layout)
            or L("Vælg en fisk for at se dens kort.", "Select a fish to see its card.") },
    }
    if guest.layout then
        local layout = { theme = guest.tank.theme, size = guest.tank.size, decor = guest.tank.decor }
        items[#items + 1] = { hero = true, bag = layout.theme, layout = layout, title = guest.layout }
    end
    if guest.exhibit and #guest.exhibit.fish > 0 then
        items[#items + 1] = { head = L("Værtens udstilling", "Host's exhibit") }
        if guest.exhibit.caption then items[#items + 1] = { text = guest.exhibit.caption } end
        for _, fish in ipairs(guest.exhibit.fish) do
            items[#items + 1] = { title = fish.name or ns.species[fish.id].name,
                fish = { fish.id, ns.Style(fish.id, fish.sk, fish.look) }, livePreview = { stage = fish.stage } }
        end
    end
    if guest.hearts and guest.hearts > 0 then
        items[2].text = items[2].text .. "\n" .. (guest.hearts == 1 and L("Akvariet har fået 1 hjerte.", "This aquarium has 1 heart.") or L("Akvariet har fået %d hjerter.", "This aquarium has %d hearts."):format(guest.hearts))
    end
    if guest.album then for _, row in ipairs(V.CompareRows(guest)) do items[#items + 1] = row end end
    items[#items + 1] = { head = L("Fiskene her", "The fish here") }
    for _, fish in ipairs(guest.fish) do
        local f = fish
        local open = function() ns.scene.Select(f.u) end
        items[#items + 1] = { title = ns.FishName(f), fish = { f.id, ns.FishStyle(f) },
            sub = (ns.Species(f) and ns.Species(f) .. " · " or "") .. L("%s · niveau %d", "%s · level %d"):format(ns.SkinName(f.sk), f.lv), click = open,
            buttons = { { L("Se fisk", "View fish"), open } } }
    end
    return items
end

---------------------------------------------------------------- what friends get to see
-- Every sharing choice in one place, on the Visit page
function V.Sharing()
    local o = ns.db.opts
    local layout, label = nil, nil
    if ns.layouts then layout, label = ns.layouts.ForVisit(ns.db.view) end
    local text = L("Det kan venner se", "What friends can see") .. "\n"
        .. L("Det akvarie, du har fremme: fisk, pynt, sand, hjerter og hvilke arter du har fanget. Resten vælger du her.",
            "The aquarium you have open: fish, decorations, sand, hearts and which species you have caught. The rest you choose here.")
    if label then text = text .. "\n" .. L("Delt indretning: %s", "Shared layout: %s"):format(label) end
    local buttons = { { o.visitNames and L("Skjul navne og venner", "Hide names and friends") or L("Del navne og venner", "Share names and friends"),
        function() o.visitNames = not o.visitNames or nil; ns.Fire("page") end, { lit = o.visitNames } } }
    local count, shared = ns.extras.ExhibitShare()
    if count > 0 then
        buttons[#buttons + 1] = { shared and L("Udstillingen deles", "Exhibit is shared") or L("Del udstillingen", "Share the exhibit"),
            function() ns.extras.ExhibitShare(true); ns.Fire("page") end, { lit = shared } }
    else buttons[#buttons + 1] = { L("Udstilling", "Exhibit"), function() ns.window.OpenTab("udstilling") end } end
    buttons[#buttons + 1] = { L("Indretninger", "Layouts"), function() ns.window.OpenTab("tema") end,
        { tip = L("Under Temaer kan du dele en gemt indretning.", "Under Themes you can share a saved layout.") } }
    return { text = text, color = ns.COLOR.text, buttons = buttons }
end

---------------------------------------------------------------- who may look
local function Short(name) return Ambiguate and Ambiguate(name, "none") or name end
local function Known(name)
    local short = Short(name)
    if C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(short) then return true end
    if UnitInParty and UnitInParty(short) or UnitInRaid and UnitInRaid(short) then return true end
    if IsInGuild and IsInGuild() and GetNumGuildMembers then
        for i = 1, GetNumGuildMembers() do
            local n = GetGuildRosterInfo(i)
            if n and Short(n) == short then return true end
        end
    end
    return false
end

---------------------------------------------------------------- the guest book
-- Kept in db.guests, the newest first: { n = name, d = day, h = a heart, t = what was written }
local function Day() local d = ns.Today(); return d.year * 10000 + d.month * 100 + d.day end
local function Entry(name)
    local db, day = ns.db, Day()
    db.guests = db.guests or {}
    for i, e in ipairs(db.guests) do
        if e.n == name and e.d == day then table.insert(db.guests, 1, table.remove(db.guests, i)); return e end
    end
    local e = { n = name, d = day }
    table.insert(db.guests, 1, e)
    while #db.guests > 30 do table.remove(db.guests) end
    return e
end
-- Visits not seen yet are counted on the Visit button until the guest book has been on screen
function V.Unseen()
    local n = 0
    for _, e in ipairs(ns.db.guests or {}) do if e.new then n = n + 1 end end
    return n
end
local sure -- the entry that is about to be deleted
ns.On("tab", function() sure = nil end)
function V.BookRows()
    local db, rows = ns.db, {}
    if V.Unseen() > 0 and ns.window.IsShown() and ns.window.mode == "big" and db.opts.panel then
        for _, e in ipairs(db.guests) do e.new = nil end
        ns.Fire("stats")
    end
    local book = db.guests or {}
    rows[1] = { head = L("Gæstebog", "Guest book") }
    rows[2] = { text = #book == 0 and L("Ingen gæster endnu. Når en ven besøger dig, står det her.", "No guests yet. When a friend visits you, it shows here.")
        or (db.hearts or 0) == 1 and L("Dit akvarie har fået 1 hjerte.", "Your aquarium has 1 heart.") or L("Dit akvarie har fået %d hjerter.", "Your aquarium has %d hearts."):format(db.hearts or 0) }
    for _, entry in ipairs(book) do
        local e = entry
        local sub = ns.albumPlus.FormatDay(e.d) .. (e.h and " · " .. L("gav et hjerte", "gave a heart") or "")
        rows[#rows + 1] = { title = e.n, sub = e.t and sub .. "\n" .. e.t or sub, buttons = { { sure == e and L("Slet nu?", "Delete now?") or L("Slet", "Delete"), function()
            if sure == e then
                sure = nil
                for i, o in ipairs(db.guests) do if o == e then table.remove(db.guests, i) break end end
            else sure = e end
            ns.Fire("page")
        end, { lit = sure == e } } } }
    end
    return rows
end

-- As a guest: a heart, once a visit, and a line in the book
function V.Heart()
    local guest = ns.guest
    if not guest or not guest.hearts or guest.liked then return end
    guest.liked = true
    Send("HEART", guest.from or guest.name)
    ns.scene.Splash()
    ns.Say(L("Du har sendt et hjerte til %s. Det når kun frem, mens I begge er på.", "You sent %s a heart. It only arrives while you are both online."):format(guest.name))
    ns.Fire("chosen")
end
function V.Write()
    local guest = ns.guest
    if not guest or not guest.hearts then return end
    ns.extras.EditText(L("Skriv i gæstebogen", "Write in the guest book"), "", 40, function(text)
        if not text or ns.guest ~= guest then return end
        Send("BOOK," .. Encode(text), guest.from or guest.name)
        ns.Say(L("Du har sendt en hilsen til %s. Den når kun frem, mens I begge er på.", "You sent %s a greeting. It only arrives while you are both online."):format(guest.name))
    end)
end
local wrote = {}
local function FromGuest(text, sender) -- only from someone who may visit and has been here within the hour
    local now = GetTime()
    if not ns.db.opts.visits or not answered[sender] or now - answered[sender] > 3600 or not Known(sender) then return end
    local name = Short(sender)
    if text == "HEART" then
        local e = Entry(name)
        if e.h then return end
        e.h, e.new, ns.db.hearts = 1, true, (ns.db.hearts or 0) + 1
        ns.Say(L("%s gav dit akvarie et hjerte.", "%s gave your aquarium a heart."):format(name))
        ns.Fire("sound", "goal")
    else
        local line = Decode(text:match("^BOOK,(.+)$"))
        if not line or wrote[sender] and now - wrote[sender] < 20 then return end
        wrote[sender] = now
        local e = Entry(name)
        e.t, e.new = line, true
        ns.Say(L("%s har skrevet i din gæstebog.", "%s wrote in your guest book."):format(name))
    end
    ns.Fire("page")
    ns.Fire("stats")
end

local REASON = {
    off = function(name) return L("%s har slået besøg fra.", "%s has turned visits off."):format(name) end,
    known = function(name) return L("%s lukker kun venner, guildet og gruppen ind.", "%s only lets in friends, guild mates and the group."):format(name) end,
    wait = function(name) return L("Du var lige hos %s. Vent et øjeblik, og bank på igen.", "You just visited %s. Wait a moment and knock again."):format(name) end,
}
local refused = {}
local function Refuse(why, sender) -- 1.9 and older do not know the word and simply hear nothing
    local now = GetTime()
    if refused[sender] and now - refused[sender] < 5 then return end
    refused[sender] = now
    Send("NO," .. why, sender)
end

function V.Ask(name)
    name = name and name:match("^%s*(%S+)%s*$")
    if not name then ns.Say(L("Skriv /gillmates besøg og et navn.", "Type /gillmates visit and a name.")); ns.window.Show(); return end
    asked, incoming = { name = name, at = GetTime() }, nil
    Send("ASK", name)
    ns.window.Show()
    ns.Say(L("Banker på hos %s ...", "Knocking on %s's door ..."):format(name))
    local mine = asked
    local got = 0
    local function Wait()
        if asked ~= mine then return end
        if incoming and incoming.got > got then got = incoming.got; C_Timer.After(4, Wait) return end -- a large aquarium is still on its way
        asked = nil
        if incoming then
            incoming = nil
            ns.Say(L("Forbindelsen til %s blev afbrudt. Prøv igen.", "The connection to %s was lost. Try again."):format(name))
        else
            ns.Say(L("%s svarer ikke. I skal begge være på og have GillMates, og I skal være venner, i samme guild eller gruppe.",
                "%s does not answer. You both need to be online with GillMates, and be friends, guild mates or in the same group."):format(name))
        end
    end
    C_Timer.After(8, Wait)
end

function V.OnMessage(prefix, text, _, sender)
    if issecretvalue and issecretvalue(prefix) or prefix ~= PREFIX or issecretvalue and (issecretvalue(text) or issecretvalue(sender)) then return end
    if text == "ASK" then
        local now = GetTime()
        if not ns.db.opts.visits then Refuse("off", sender) return end
        if not Known(sender) then Refuse("known", sender) return end
        if answered[sender] and now - answered[sender] < 15 then Refuse("wait", sender) return end
        answered[sender] = now
        Entry(Short(sender)).new = true
        ns.Fire("stats")
        local pack = V.Pack(ns.db.view)
        local n = math.ceil(#pack / MAX_CHUNK)
        for i = 1, n do
            C_Timer.After((i - 1) * 0.3, function() Send(("%d/%d:%s"):format(i, n, pack:sub((i - 1) * MAX_CHUNK + 1, i * MAX_CHUNK)), sender) end)
        end
        ns.Say(L("%s kigger på dit akvarie.", "%s is looking at your aquarium."):format(Short(sender)))
        return
    end
    if text == "HEART" or text:sub(1, 5) == "BOOK," then FromGuest(text, sender) return end
    if not asked or ns.FoldName(Short(sender)) ~= ns.FoldName(Short(asked.name)) then return end
    local no = REASON[text:match("^NO,(%l+)$") or ""]
    if no then
        local name = asked.name
        asked, incoming = nil, nil
        ns.Say(no(name))
        return
    end
    local i, n, part = text:match("^(%d+)/(%d+):(.*)$")
    i, n = tonumber(i), tonumber(n)
    if not i or n > MAX_CHUNKS or i < 1 or i > n or #part > MAX_CHUNK then return end
    if not incoming then incoming = { n = n, got = 0 } end
    if incoming[i] or n ~= incoming.n then return end
    incoming[i], incoming.got = part, incoming.got + 1
    if incoming.got < n then return end
    local guest = V.Unpack(table.concat(incoming, "", 1, n), Short(sender))
    asked, incoming = nil, nil
    if not guest then ns.Say(L("Akvariet kunne ikke læses. I har måske hver sin version.", "The aquarium could not be read. You may have different versions.")); return end
    guest.from = sender
    ns.guest = guest
    ns.scene.Select(nil)
    ns.scene.edit = false
    ns.Fire("size")
    ns.Say(L("Velkommen hos %s: %d fisk og %d stykker pynt.", "Welcome to %s: %d fish and %d decorations."):format(guest.name, #guest.fish, #guest.tank.decor)
        .. (guest.hidden > 0 and L(" %d fisk er nyere end din version og kan ikke vises.", " %d fish are newer than your version and cannot be shown."):format(guest.hidden) or ""))
end

---------------------------------------------------------------- who is online
local function Safe(name) return type(name) == "string" and not (issecretvalue and issecretvalue(name)) and name ~= "" end
-- Friends, group and guild mates that can be visited: { { name, where } ... }
function V.Online()
    local out, had, me = {}, {}, UnitName("player")
    local function Add(name, where)
        if not Safe(name) or Short(name) == me or had[Short(name)] or #out >= 60 then return end
        had[Short(name)] = true
        out[#out + 1] = { name, where }
    end
    if C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex then
        for i = 1, C_FriendList.GetNumFriends() or 0 do
            local info = C_FriendList.GetFriendInfoByIndex(i)
            if info and info.connected then Add(info.name, L("Ven", "Friend")) end
        end
    end
    if GetNumGroupMembers and GetNumGroupMembers() > 0 then
        local raid = IsInRaid and IsInRaid()
        for i = 1, raid and GetNumGroupMembers() or 4 do
            local unit = (raid and "raid" or "party") .. i
            if UnitExists(unit) and UnitIsPlayer(unit) and UnitIsConnected(unit) then
                local name, realm = UnitName(unit)
                if Safe(name) then Add(Safe(realm) and name .. "-" .. realm or name, L("Gruppe", "Group")) end
            end
        end
    end
    if IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo then
        for i = 1, GetNumGuildMembers() do
            local name, _, _, _, _, _, _, _, online = GetGuildRosterInfo(i)
            if online then Add(name, L("Guild", "Guild")) end
        end
    end
    return out
end
local rosterAt
function V.Refresh() -- the game only has a fresh guild list when somebody asks for it
    if rosterAt and GetTime() - rosterAt < 15 then return end
    rosterAt = GetTime()
    if IsInGuild and IsInGuild() and C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
    C_Timer.After(2, function() if ns.window.IsShown() and ns.window.tab == "besoeg" then ns.Fire("page") end end)
end

function V.Start()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
end
