-- The fishing journal uses the same recorded catches as Album.
local _, ns = ...
local L = ns.L
local J = {}
ns.extras = J

local PASS = 3
local editor, zone, query, selectedWater
local calendarMonth, calendarDay, calendarQuery
local canonical, waters = {}, {}
local catalogue = ns.fishingWaters
for _, p in ipairs(ns.PLACES) do
    canonical[p[1]] = p[2]
    waters[p[2]] = p[3]
end
for _, p in ipairs(ns.NEW_PLACES) do canonical[p[1]] = p[2] end

local function State()
    local db = ns.db
    if not db.fieldBook then db.fieldBook = { passes = {}, fish = {}, places = {}, exhibit = { fish = {} } } end
    return db.fieldBook
end

function J.Zone(name)
    if not name or name == "?" then return end
    local _, id = ns.Zone(name)
    return canonical[id] or name
end

local function FishID(id)
    local spec = ns.species[id]
    return spec and (ns.species[spec.kin] and spec.kin or id)
end

local function ZoneData(place)
    local result = {}
    for id, entries in pairs(ns.db.seen) do
        local base = FishID(id)
        if base then
            for where, data in pairs(entries) do
                local there = J.Zone(where)
                if there and catalogue.Zone(there) == place and data[1] > 0 then
                    local e = result[base] or { n = 0, best = 0 }
                    e.n, e.best = e.n + data[1], math.max(e.best, data[2] or 0)
                    result[base] = e
                end
            end
        end
    end
    return result
end

local function Size(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

local function DateKey(d)
    d = d or ns.Today()
    return d.year * 10000 + d.month * 100 + d.day
end

local function MonthKey(day)
    return math.floor(day / 10000) * 12 + math.floor(day / 100) % 100 - 1
end

local function RecordCalendar(state, id, n, place, weight, date)
    local day = DateKey(date)
    local month = MonthKey(day)
    local calendar = state.calendar or { days = {}, latest = month }
    state.calendar = calendar
    if month > calendar.latest then
        calendar.latest = month
        for key in pairs(calendar.days) do
            if MonthKey(key) < month - 11 then calendar.days[key] = nil end
        end
    end
    if month < calendar.latest - 11 then return end
    local species = FishID(id)
    local when = math.floor((date.hour or 0) / 6) + 1
    local catches = calendar.days[day] or {}
    local locations = catches[species] or {}
    local entry = locations[place] or { n = 0, best = 0, hours = {} }
    entry.n = entry.n + n
    entry.best = math.max(entry.best, weight or 0)
    entry.hours[when] = (entry.hours[when] or 0) + n
    locations[place], catches[species], calendar.days[day] = entry, locations, catches
end

ns.On("catch", function(id, n, where, weight, f, record)
    local d = State()
    local place = J.Zone(where)
    RecordCalendar(d, id, n, place or "?", weight, ns.Today())
    if place then
        local p = d.passes[place] or {}
        p.first = p.first or DateKey()
        if ns.species[id].trophy or f and f.sp then p.special = (p.special or 0) + n end
        d.passes[place] = p
    end
    local now = GetServerTime and GetServerTime() or time()
    local character = ns.catch.CharKey()
    local trip = d.trip
    if not trip or trip.character ~= character or now - trip.last > 900 or now < trip.last then
        d.previousTrip = trip
        trip = { character = character, day = DateKey(), last = now, n = 0, records = 0, catches = {} }
        d.trip = trip
    end
    trip.started = trip.started or now
    trip.last, trip.n, trip.records = now, trip.n + n, trip.records + (record and 1 or 0)
    local key = id .. "@" .. (where or "?")
    local row = trip.catches[key] or { id = id, place = where, n = 0, best = 0 }
    row.n, row.best = row.n + n, math.max(row.best, weight or 0)
    row.order = trip.n
    if f then
        row.uid, trip.latestFish = f.u, f.u
        d.arrival = f.u
    end
    trip.catches[key] = row
end)

function J.TakeArrival()
    local d = State()
    local u = d.arrival
    d.arrival = nil
    return u
end

function J.Pinned() return State().pinned end

local function Again() ns.Fire("page") end

-- Without a place: the list of all of them
local asked
function J.OpenZone(place)
    zone = J.Zone(place)
    if zone then zone = catalogue.Zone(zone) end
    selectedWater = nil
    asked = true
    local ok = ns.window.OpenTab("felt")
    asked = nil
    return ok
end
-- Opened from its tab or button the field guide shows where you stand, if anything is known about the place
ns.On("tab", function(key)
    if key ~= "felt" or asked then return end
    local place = J.Zone(GetRealZoneText())
    place = place and catalogue.Zone(place)
    selectedWater = nil
    zone = place and (waters[place] or type(catalogue[place]) == "table" or State().waterCatches and State().waterCatches[place] or next(ZoneData(place))) and place or nil
end)

local function Add(rows, row) rows[#rows + 1] = row end

local held -- what was being written when a fight began
local function EditText(title, value, limit, save, strata)
    held = nil
    if not editor then
        local p = CreateFrame("Frame", nil, UIParent)
        editor = p
        p:SetIgnoreParentScale(true)
        p:SetFrameStrata("DIALOG")
        p:EnableMouse(true)
        p:SetPoint("CENTER")
        ns.Box(p, ns.COLOR.deep, ns.COLOR.gold, ns.COLOR.woodDark)
        p.label = ns.Text(p, 14)
        p.label:SetPoint("TOPLEFT", ns.U(12), -ns.U(9))
        p.label:SetWidth(ns.U(356))
        p.edit = CreateFrame("EditBox", nil, p)
        ns.SetFont(p.edit, 14)
        p.edit:SetTextColor(1, 1, 1)
        p.edit:SetAutoFocus(false)
        p.edit:SetSize(ns.U(356), ns.U(26))
        ns.Fill(p.edit, ns.COLOR.ink):SetAllPoints()
        p.ok, p.close = ns.Button(p), ns.Button(p)
        p.ok:SetPoint("BOTTOMLEFT", ns.U(12), ns.U(12))
        p.close:SetPoint("LEFT", p.ok, "RIGHT", ns.U(6), 0)
        p.edit:SetScript("OnEscapePressed", function() p:Hide() end)
        p.edit:SetScript("OnEnterPressed", function() p.ok.click() end)
        p:SetScript("OnHide", function() p.edit:ClearFocus() end)
    end
    editor.job = { title, limit, save, strata }
    editor:SetFrameStrata(strata or "DIALOG")
    editor:SetScale(ns.window.Scale())
    editor.label:SetText(title)
    local under = math.ceil(editor.label:GetStringHeight()) -- the field lies under the title, however many lines it takes
    editor:SetSize(ns.U(380), math.max(ns.U(106), under + ns.U(85)))
    editor.edit:ClearAllPoints()
    editor.edit:SetPoint("TOPLEFT", ns.U(12), -(ns.U(15) + under))
    editor.edit:SetMaxLetters(limit)
    editor.edit:SetText(value or "")
    editor.ok.want = editor.ok.Set(L("Gem", "Save"), function()
        local value = editor.edit:GetText():gsub("[%c|]", ""):match("^%s*(.-)%s*$")
        editor:Hide()
        save(value ~= "" and value or nil)
        Again()
    end)
    local shut = editor.close.Set(L("Luk", "Close"), function() editor:Hide() end)
    editor.ok:SetSize(math.max(ns.U(88), editor.ok.want or 0), ns.U(24))
    editor.close:SetSize(math.max(ns.U(88), shut), ns.U(24))
    editor:Show()
    editor.edit:SetFocus()
end
J.EditText = EditText

function J.HideEditor() if editor then editor:Hide() end end
-- A fight shuts the windows. What was being written is put aside and comes back afterwards
function J.PauseEditor()
    if not editor or not editor:IsShown() then return end
    local job, text = editor.job, editor.edit:GetText()
    editor:Hide()
    held = { job[1], text, job[2], job[3], job[4] }
end
function J.ResumeEditor() if held then EditText(unpack(held, 1, 5)) end end

local function CalendarSpecies()
    if not calendarQuery then return end
    local selected, exact = {}, {}
    local query = calendarQuery:lower()
    for id, spec in pairs(ns.species) do
        local name = spec.name:lower()
        if name == query then exact[FishID(id)] = true end
        if name:find(query, 1, true) then selected[FishID(id)] = true end
    end
    return next(exact) and exact or selected
end

local function CalendarZone(place)
    return place == "?" and L("Ukendt sted", "Unknown location") or place
end

local function CalendarHours(slot)
    local start = (slot - 1) * 6
    return ("%02d:00–%02d:59"):format(start, start + 5)
end

local function CalendarRows()
    local today = MonthKey(DateKey())
    local state = State().calendar
    local days = state and state.days or {}
    local newest = state and math.max(today, state.latest) or today
    local oldest = newest
    for day in pairs(days) do oldest = math.min(oldest, MonthKey(day)) end
    local month = ns.Clamp(calendarMonth or newest, oldest, newest)
    local selected = CalendarSpecies()
    local visible, zones, hours = {}, {}, {}
    local amount = 0
    for day, catches in pairs(days) do
        if MonthKey(day) == month then
            local total = 0
            for id, locations in pairs(catches) do
                if not selected or selected[id] then
                    for place, entry in pairs(locations) do
                        zones[place] = (zones[place] or 0) + entry.n
                        for slot, n in pairs(entry.hours) do hours[slot] = (hours[slot] or 0) + n end
                        total = total + entry.n
                    end
                end
            end
            if total > 0 then
                visible[#visible + 1] = { day = day, total = total }
                amount = amount + total
            end
        end
    end
    local function GoTo(target)
        calendarMonth, calendarDay = target, nil
        Again()
    end
    local rows = {
        { head = L("Fangstkalender", "Catch calendar") },
        { text = L("Fangster registreret efter kalenderens tilføjelse. Klokkeslæt er lokale. Tallene viser antal fanget.",
            "Catches observed since the calendar was added. Times are local. Totals count fish caught.") },
        { title = ("%02d.%04d"):format(month % 12 + 1, math.floor(month / 12)),
            sub = L("%s fanget%s", "%s caught%s"):format(ns.Num(amount), calendarQuery and " · " .. calendarQuery or ""),
            buttons = {
                { L("Ældre måned", "Older month"), function() GoTo(month - 1) end, { off = month <= oldest } },
                { L("Nyere måned", "Newer month"), function() GoTo(month + 1) end, { off = month >= newest } },
                { L("Find art", "Find species"), function()
                    EditText(L("Søg efter en art", "Find a species"), calendarQuery, 50, function(value)
                        calendarQuery, calendarDay = value, nil
                    end)
                end },
                { L("Ryd filter", "Clear filter"), function() calendarQuery, calendarDay = nil, nil; Again() end,
                    { off = not calendarQuery } },
            } },
    }
    if amount == 0 then
        Add(rows, { text = L("Ingen registrerede fangster for denne visning.", "No observed catches for this view.") })
        return rows
    end
    local busiest, busiestN
    for place, n in pairs(zones) do
        if place ~= "?" and (not busiestN or n > busiestN or n == busiestN and place < busiest) then
            busiest, busiestN = place, n
        end
    end
    local peak, peakN = 1, hours[1] or 0
    for slot = 2, 4 do
        local n = hours[slot] or 0
        if n > peakN then peak, peakN = slot, n end
    end
    if busiest then Add(rows, { text = L("Flest på et kendt sted: %s (%s)", "Most at a known location: %s (%s)")
        :format(busiest, ns.Num(busiestN)) }) end
    Add(rows, { text = L("Flest i tidsrummet %s (%s)", "Most during %s (%s)"):format(CalendarHours(peak), ns.Num(peakN)) })
    table.sort(visible, function(a, b) return a.day > b.day end)
    for _, entry in ipairs(visible) do
        local day = entry.day
        Add(rows, { title = ns.albumPlus.FormatDay(day), sub = L("%s fanget", "%s caught"):format(ns.Num(entry.total)),
            click = function() calendarDay = calendarDay ~= day and day or nil; Again() end })
        if calendarDay == day then
            local details = {}
            for id, locations in pairs(days[day]) do
                if not selected or selected[id] then
                    for place, data in pairs(locations) do
                        local name = ns.species[id] and ns.species[id].name
                        if name then
                            local title = name .. " · " .. CalendarZone(place)
                            local facts = { L("%s fanget", "%s caught"):format(ns.Num(data.n)) }
                            if data.best > 0 then facts[#facts + 1] = ns.Weight(data.best) end
                            details[#details + 1] = { title = title, sub = table.concat(facts, " · ") }
                        end
                    end
                end
            end
            table.sort(details, function(a, b) return a.title < b.title end)
            for _, row in ipairs(details) do Add(rows, row) end
        end
    end
    return rows
end

local function ViewFish(f)
    if ns.window.OpenTab("fisk") then ns.scene.Select(f.u) end
end

local function ExhibitFishList()
    local e = State().exhibit
    local fish, owned = {}, {}
    for _, f in ipairs(ns.db.fish) do owned[f.u] = f end
    for _, u in ipairs(e.fish) do
        if owned[u] then fish[#fish + 1] = owned[u] end
    end
    return fish, e
end

local function ToggleExhibit(f)
    local fish, e = ExhibitFishList()
    local ids, removed = {}, false
    for _, v in ipairs(fish) do
        if v.u == f.u then removed = true else ids[#ids + 1] = v.u end
    end
    if not removed then
        if #ids >= 5 then return end
        ids[#ids + 1] = f.u
    end
    e.fish = ids
    Again()
end

function J.FishRow(f)
    local s, fish = State(), ExhibitFishList()
    local active
    for _, v in ipairs(fish) do if v.u == f.u then active = true end end
    return { title = L("Personlig note", "Personal note"), sub = s.fish[f.u],
        buttons = {
            { L("Redigér note", "Edit note"), function()
                EditText(L("Note til fisken", "Fish note"), s.fish[f.u], 160, function(v) s.fish[f.u] = v end)
            end },
            { active and L("Fjern fra udstilling", "Remove from exhibit") or L("Til udstilling", "Add to exhibit"),
                function() ToggleExhibit(f) end, { lit = active, off = not active and #fish >= 5 } },
        } }
end

-- For the Visit page: how many fish the exhibit holds, and whether guests see it
function J.ExhibitShare(toggle)
    local fish, e = ExhibitFishList()
    if toggle then e.shared = not e.shared end
    return #fish, e.shared == true
end

function J.SharedExhibit()
    local fish, e = ExhibitFishList()
    if not e.shared or #fish == 0 then return end
    return fish, e.caption
end

local function ExhibitRows()
    local fish, e = ExhibitFishList()
    local rows = { { head = L("Din udstilling", "Your exhibit") },
        { text = e.caption or L("Vælg op til fem fisk fra deres fiskekort.", "Choose up to five fish from their fish cards."),
            buttons = { { L("Redigér tekst", "Edit caption"), function()
                EditText(L("Udstillingens tekst", "Exhibit caption"), e.caption, 90, function(v) e.caption = v end)
            end }, { e.shared and L("Delt med gæster", "Shared with guests") or L("Del med gæster", "Share with guests"), function()
                e.shared = not e.shared
                Again()
            end, { lit = e.shared } } } } }
    for _, f in ipairs(fish) do
        local fish = f
        Add(rows, { fish = { fish.id, ns.FishStyle(fish) }, title = ns.FishName(fish), click = function() ViewFish(fish) end,
            buttons = { { L("Fjern", "Remove"), function() ToggleExhibit(fish) end } } })
    end
    return rows
end

local function NotesRows()
    local s = State()
    local rows = { { head = L("Noter", "Notes") },
        { text = query or "", buttons = { { L("Søg i noter", "Search notes"), function()
            EditText(L("Søg i noter", "Search notes"), query, 50, function(v) query = v end)
        end } } } }
    local function Match(text) return not query or text:lower():find(query:lower(), 1, true) end
    for _, f in ipairs(ns.db.fish) do
        local f = f
        local note = s.fish[f.u]
        if note and Match(ns.FishName(f) .. " " .. note) then
            Add(rows, { title = ns.FishName(f), sub = note, click = function() ViewFish(f) end })
        end
    end
    local places = {}
    for place, note in pairs(s.places) do if Match(place .. " " .. note) then places[#places + 1] = place end end
    table.sort(places)
    for _, place in ipairs(places) do
        local place = place
        Add(rows, { title = place, sub = s.places[place], click = function() J.OpenZone(place) end })
    end
    if #rows == 2 then Add(rows, { text = L("Ingen noter fundet.", "No notes found.") }) end
    return rows
end

local function Prize(place)
    local water = waters[place] or place
    for _, th in ipairs(ns.themes) do
        if th.zone == water then
            for _, key in ipairs(th.decor or {}) do if ns.decorBy[key] then return key end end
        end
    end
    return ns.pond.Reward(place) or "sten" -- places without a theme give what their Live Pond gives
end

function J.Claim(place)
    local s = State()
    local p = s.passes[place] or {}
    if p.claimed or Size(ZoneData(place)) < PASS then return false end
    local key = Prize(place)
    p.claimed = true
    s.passes[place] = p
    ns.GiveDecor(key)
    ns.Say(L("%s ligger på lageret i butikken.", "%s is in storage in the shop."):format(ns.Named(ns.decorBy[key])))
    ns.Fire("decor")
    Again()
    return true
end

local function WaterLabel(name)
    return name ~= "" and name or L("Zoneoversigt", "Zone reference")
end

local function WaterEvidence(site)
    if site.evidence == "observed" then return L("Dokumenterede fangster", "Recorded catches") end
    if site.evidence == "lead" then return L("Afventer bekræftelse", "Awaiting confirmation") end
    return L("Fiskereference", "Fishing reference")
end

local function WaterRows(rows, place, key, player)
    local site = catalogue.Site(place, key)
    local own = player[key]
    local title = WaterLabel(site and site.name or own and own.name or key)
    Add(rows, { title = place .. " · " .. title, sub = site and site.coords, buttons = {
        { L("Fiskesteder", "Fishing waters"), function() J.OpenZone(place) end },
    } })
    local fish, names = {}, {}
    for _, id in ipairs(site and site.fish or {}) do
        fish[id] = true
        names[id] = ns.species[id] and ns.species[id].name or tostring(id)
    end
    for id in pairs(own and own.fish or {}) do
        if ns.species[id] then names[id] = ns.species[id].name end
    end
    local ordered = {}
    for id in pairs(names) do ordered[#ordered + 1] = id end
    table.sort(ordered, function(a, b) return names[a] < names[b] end)
    if #ordered == 0 then
        Add(rows, { text = L("Ingen arter dokumenteret her endnu.", "No species documented here yet.") })
    end
    for _, id in ipairs(ordered) do
        local id = id
        local count = own and own.fish[id]
        local text = fish[id] and WaterEvidence(site) or nil
        if count then
            local label = L("Dine fangster: %s", "Your catches: %s"):format(ns.Num(count))
            text = text and label .. " · " .. text or label
        end
        local row = { title = names[id], sub = text }
        if ns.species[id] then
            row.fish = { id, ns.Style(id, "nat") }
            row.click = function() ns.albumPlus.Open(id) end
        end
        Add(rows, row)
    end
    return rows
end

local function AddWaterList(rows, place, player)
    local sites = catalogue[place]
    if not sites and not next(player) then return end
    Add(rows, { head = L("Fiskesteder", "Fishing waters") })
    local shown = {}
    local function AddSite(key, title, source, coords)
        local entry = player[key]
        local text = entry and L("Dine fangster: %s", "Your catches: %s"):format(ns.Num(entry.total)) or source
        Add(rows, { title = title, sub = coords and (text and text .. " · " or "") .. coords or text, click = function()
            selectedWater, asked = key, true
            local ok = ns.window.OpenTab("felt")
            asked = nil
            return ok
        end })
        shown[key] = true
    end
    local unlisted = {}
    for _, site in ipairs(sites or {}) do
        AddSite(site.name, WaterLabel(site.name), WaterEvidence(site), site.coords)
    end
    for key in pairs(player) do if not shown[key] then unlisted[#unlisted + 1] = key end end
    table.sort(unlisted)
    for _, key in ipairs(unlisted) do AddSite(key, WaterLabel(player[key].name)) end
    if not next(shown) and not (sites and sites.access) then
        Add(rows, { text = L("Ingen fiskesteder dokumenteret endnu.", "No fishing waters documented yet.") })
    end
    if sites and sites.access then
        Add(rows, { head = L("Adgangspunkter", "Access points") })
        for _, point in ipairs(sites.access) do Add(rows, { title = point[1], sub = point[2] }) end
    end
end

-- What can be caught where you stand: the waters of the guide, the classic leads and your own catches. Missing ones first
function J.HereRows()
    local place = J.Zone(GetRealZoneText and GetRealZoneText())
    if not place then return {} end
    place = catalogue.Zone(place)
    local here, ids, caught = {}, {}, 0
    local function Add(id)
        local base = FishID(id)
        local s = base and ns.species[base]
        if s and not s.trophy and not s.mystery and not here[base] then here[base] = true; ids[#ids + 1] = base end
    end
    for _, site in ipairs(type(catalogue[place]) == "table" and catalogue[place] or {}) do
        for _, id in ipairs(site.fish or {}) do Add(id) end
    end
    for id in pairs(ns.albumPlus.ZoneHints(place)) do Add(id) end
    for id in pairs(ZoneData(place)) do Add(id) end
    local name = ns.ZoneLabel(place)
    local rows = { { head = L("Det kan du fange i %s", "What you can catch in %s"):format(name) } }
    if #ids == 0 then
        rows[2] = { text = L("Der vides endnu ikke noget om fiskene i %s.", "Nothing is known yet about the fish in %s."):format(name) }
        return rows, false
    end
    local album = ns.db.album
    table.sort(ids, function(a, b)
        if not album[a] ~= not album[b] then return not album[a] end
        return ns.species[a].name < ns.species[b].name
    end)
    local cells = {}
    for i, id in ipairs(ids) do
        local id, has = id, album[id] ~= nil
        if has then caught = caught + 1 end
        cells[i] = { fish = { id, ns.Style(id, "nat"), not has and { 0.02, 0.09, 0.12 } or nil }, tip = ns.species[id].name,
            tip2 = has and L("Dine fangster: %s", "Your catches: %s"):format(ns.Num(ns.Caught(id))) or L("Ikke fanget endnu", "Not caught yet"),
            click = function() ns.albumPlus.Open(id) end }
    end
    rows[2] = { text = L("Du har fanget %d af %d. De mørke mangler du endnu.", "You have caught %d of %d. The dark ones are still missing."):format(caught, #ids)
        .. "\n" .. L("Fangststed kan afvige i WoW Forever", "Catch location may differ in WoW Forever") }
    rows[3] = { cells = cells }
    return rows, true
end

local function ZoneRows()
    local s = State()
    local rows = { { head = L("Feltguide og fangstpas", "Field guide and fishing passport") } }
    if not zone then
        local names, totals = {}, {}
        for place in pairs(waters) do names[place] = true end
        for place, sites in pairs(catalogue) do
            if type(sites) == "table" then names[place] = true end
        end
        for place in pairs(s.waterCatches or {}) do names[place] = true end
        for _, locations in pairs(ns.db.seen) do
            for z, catch in pairs(locations) do
                local place = J.Zone(z)
                if place then
                    place = catalogue.Zone(place)
                    names[place] = true
                    totals[place] = (totals[place] or 0) + (catch[1] or 0)
                end
            end
        end
        local ordered = {}
        for place in pairs(names) do ordered[#ordered + 1] = place end
        table.sort(ordered)
        local here, known = J.HereRows()
        if known == false then for _, row in ipairs(here) do Add(rows, row) end end
        for _, place in ipairs(ordered) do
            local place = place
            local total = totals[place]
            local sub = total and total > 0 and L("Dine fangster: %s", "Your catches: %s"):format(ns.Num(total)) or nil
            if not sub and s.waterCatches and s.waterCatches[place] then sub = L("Dine fangster her", "Your catches here") end
            Add(rows, { title = place, sub = sub, click = function() J.OpenZone(place) end })
        end
        return rows
    end
    local player = s.waterCatches and s.waterCatches[zone] or {}
    if selectedWater then return WaterRows(rows, zone, selectedWater, player) end
    local data = ZoneData(zone)
    local place = zone
    local p = s.passes[place] or {}
    local known, total, best = Size(data), 0, 0
    for _, e in pairs(data) do total, best = total + e.n, math.max(best, e.best) end
    local ribbon = L("%s fangster · %d/%d arter til passtempel", "%s catches · %d/%d species for a passport stamp")
        :format(ns.Num(total), math.min(PASS, known), PASS)
    Add(rows, { title = zone, sub = ribbon, buttons = {
        { L("Vælg zone", "Choose zone"), function() J.OpenZone() end },
        J.RouteButton(place),
        { s.pinned == zone and L("Frigør zone", "Unpin zone") or L("Fastgør zone", "Pin zone"), function()
            s.pinned = s.pinned ~= place and place or nil
            ns.Fire("fishingTarget")
        end, { lit = s.pinned == zone } },
    } })
    local now = J.Zone(GetRealZoneText and GetRealZoneText())
    if now and catalogue.Zone(now) == zone then for _, row in ipairs((J.HereRows())) do Add(rows, row) end end
    AddWaterList(rows, place, player)
    local prize = Prize(zone)
    local icon = ns.decorBy[prize].plant and "p_" .. prize .. "Lav" or "d_" .. prize
    Add(rows, { art = icon, under = true, title = L("Fangstpas", "Fishing passport"),
        sub = L("Første daterede fangst: %s\nRekord: %s · særlige fangster: %s", "First dated catch: %s\nRecord: %s · special catches: %s")
            :format(ns.albumPlus.FormatDay(p.first), ns.Weight(best) or "—", p.special and ns.Num(p.special) or L("Ingen nye registreret", "None newly recorded")),
        buttons = { { p.claimed and L("Pynt modtaget", "Decoration collected") or L("Hent zonepynt", "Claim zone decoration"),
            function() J.Claim(place) end, { off = p.claimed or known < PASS } } } })
    Add(rows, { title = L("Note om fiskestedet", "Fishing spot note"), sub = s.places[place], buttons = {
        { L("Redigér note", "Edit note"), function()
            EditText(L("Note om zonen", "Zone note"), s.places[place], 160, function(v) s.places[place] = v end)
        end },
    } })
    local function FishRows(ids, missing)
        if #ids == 0 then return end
        table.sort(ids, function(a, b) return ns.species[a].name < ns.species[b].name end)
        Add(rows, { head = missing and L("Ufangede forslag · Classic-reference", "Uncaught leads · Classic reference")
            or L("Dine fangster her", "Your catches here") })
        for _, id in ipairs(ids) do
            local id = id
            local e = data[id]
            Add(rows, { title = ns.species[id].name, fish = { id, ns.Style(id, "nat") },
                sub = e and (ns.Num(e.n) .. (e.best > 0 and " · " .. ns.Weight(e.best) or "")) or
                    L("Fangststed kan afvige i WoW Forever", "Catch location may differ in WoW Forever"),
                click = function() ns.albumPlus.Open(id) end })
        end
    end
    local caught, missing = {}, {}
    for id in pairs(data) do caught[#caught + 1] = id end
    for id in pairs(ns.albumPlus.ZoneHints(zone)) do if not data[id] then missing[#missing + 1] = id end end
    FishRows(caught, false)
    FishRows(missing, true)
    return rows
end

local function TripRows()
    local d = State()
    local rows = {}
    for i, trip in ipairs({ d.trip, d.previousTrip }) do
        Add(rows, { head = i == 1 and L("Seneste fisketur", "Latest fishing trip") or L("Forrige fisketur", "Previous fishing trip") })
        Add(rows, { text = L("%s · %s fangster · %d nye zonerekorder", "%s · %s catches · %d new zone records")
            :format(ns.albumPlus.FormatDay(trip.day), ns.Num(trip.n), trip.records) })
        local catches = {}
        for _, row in pairs(trip.catches) do catches[#catches + 1] = row end
        table.sort(catches, function(a, b) return (a.order or 0) > (b.order or 0) or (a.order or 0) == (b.order or 0) and a.id < b.id end)
        for _, row in ipairs(catches) do
            local row = row
            local buttons = { { L("Se art i album", "View species in album"), function() ns.albumPlus.Open(row.id) end } }
            if row.uid and ns.FishBy(row.uid) then
                buttons[#buttons + 1] = { L("Find i Megaakvariet", "Find in Megaquarium"), function() ns.mega.Find(row.uid) end }
            end
            Add(rows, { title = ns.species[row.id].name, fish = { row.id, ns.Style(row.id, "nat") },
                sub = ns.Num(row.n) .. " · " .. (row.place or "?") .. (row.best > 0 and " · " .. ns.Weight(row.best) or ""), buttons = buttons })
        end
    end
    if #rows == 0 then Add(rows, { text = L("Fang en fisk for at starte din første rapport.", "Catch a fish to start your first report.") }) end
    return rows
end

local function Workshop()
    local s = State()
    if not s.workshop then s.workshop = { route = {}, filters = {}, saved = {}, ledger = {}, comparison = {} } end
    return s.workshop
end

function J.RouteNext()
    for _, stop in ipairs(Workshop().route) do if not stop.done then return stop.place end end
end

function J.MarkStop(place)
    for _, stop in ipairs(Workshop().route) do
        if stop.place == place then stop.done = not stop.done; ns.Fire("fishingTarget"); return end
    end
end

function J.ChangeRoute(place)
    local place = J.Zone(place)
    if not place then return false end
    local route = Workshop().route
    for i, stop in ipairs(route) do
        if stop.place == place then table.remove(route, i); ns.Fire("fishingTarget"); return true end
    end
    if #route >= 3 then return false end
    route[#route + 1] = { place = place }
    ns.Fire("fishingTarget")
    return true
end

function J.RouteButton(place)
    local route = Workshop().route
    local found
    for _, stop in ipairs(route) do if place == stop.place then found = true; break end end
    return { found and L("Fjern fra rute", "Remove from route") or L("Til fiskerute", "Add to route"),
        function() J.ChangeRoute(place) end, { lit = found, off = not found and #route >= 3 } }
end

function J.RouteRows()
    local rows = { { head = L("Fiskerute", "Fishing route") } }
    local route, nextPlace = Workshop().route, J.RouteNext()
    if #route == 0 then Add(rows, { text = L("Tilføj op til tre zoner fra feltguiden.", "Add up to three zones from the field guide.") }) end
    for _, stop in ipairs(route) do
        local place = stop.place
        local caught = ZoneData(place)
        local missing = {}
        for id in pairs(ns.albumPlus.ZoneHints(place)) do
            if not caught[id] then missing[#missing + 1] = ns.species[id].name end
        end
        table.sort(missing)
        local buttons = {
            { L("Feltguide", "Field guide"), function() J.OpenZone(place) end },
            { stop.done and L("Genåbn stop", "Reopen stop") or L("Markér besøgt", "Mark visited"), function() J.MarkStop(place) end, { lit = stop.done } },
            J.RouteButton(place),
        }
        local _, mapID = ns.Zone(place)
        local open = OpenWorldMap or C_Map and C_Map.OpenWorldMap
        if mapID and open then buttons[#buttons + 1] = { L("Vis kort", "Show map"), function()
            if not InCombatLockdown() then open(mapID) end
        end } end
        Add(rows, { title = ns.ZoneLabel(place), color = place == nextPlace and ns.COLOR.gold or nil,
            sub = #missing > 0 and L("Forslag du mangler: %s", "Uncaught leads: %s"):format(table.concat(missing, ", "))
                or L("Ingen yderligere forslag i feltguiden.", "No further leads in the field guide."), buttons = buttons })
    end
    return rows
end

local function SameSpecies(a, b) return FishID(a.id) == FishID(b.id) end

function J.ToggleCompare(f)
    local ids = Workshop().comparison
    if ids[1] == f.u then
        ids[1], ids[2] = ids[2], nil
    elseif ids[2] == f.u then
        ids[2] = nil
    else
        local a = ns.FishBy(ids[1])
        if not a or not SameSpecies(a, f) then ids[1], ids[2] = f.u, nil
        else ids[2] = f.u end
    end
    Again()
end

function J.CompareButton(f)
    local ids = Workshop().comparison
    local active = ids[1] == f.u or ids[2] == f.u
    return { active and L("Fjern fra sammenligning", "Remove from comparison") or L("Sammenlign", "Compare"),
        function() J.ToggleCompare(f) end, { lit = active } }
end

local comparison
local function ShowComparison(a, b)
    if not comparison then
        local p = CreateFrame("Frame", nil, UIParent)
        comparison = p
        p:SetFrameStrata("DIALOG")
        p:EnableMouse(true)
        p:SetPoint("CENTER")
        p:SetSize(524, 326)
        ns.Box(p, ns.COLOR.deep, ns.COLOR.gold, ns.COLOR.woodDark)
        p.columns = {}
        for i = 1, 2 do
            local c = CreateFrame("Frame", nil, p)
            c:SetSize(242, 138)
            c:SetPoint("TOPLEFT", 12 + (i - 1) * 256, -24)
            c.fish = ns.NewFish(c)
            c.facts = ns.Text(p, 14)
            c.facts:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 4, -10)
            c.facts:SetWidth(234)
            c.facts:SetSpacing(4)
            p.columns[i] = c
        end
        local close = ns.Button(p)
        close.Set(L("Luk", "Close"), function() p:Hide() end)
        close:SetSize(84, 24)
        close:SetPoint("BOTTOMRIGHT", -12, 12)
        p:SetScript("OnUpdate", function(self)
            local beat = math.floor(GetTime() * 5) % 4 + 1
            if beat ~= self.beat then
                self.beat = beat
                for _, c in ipairs(self.columns) do c.fish:Animate(beat); c.fish:Face(1, 1, 0, beat) end
            end
        end)
    end
    for i, f in ipairs({ a, b }) do
        local c = comparison.columns[i]
        ns.Portrait(c.fish, f.id, ns.FishStyle(f), c, nil, 4, nil, ns.Stage(f))
        local _, trait = ns.Trait(f)
        c.facts:SetText(table.concat({
            ns.FishName(f), ns.Weight(f.w) or L("Vægt ikke gemt", "Weight not recorded"),
            f.z and f.z ~= "?" and f.z or L("Fangststed ikke gemt", "Catch location not recorded"),
            ns.albumPlus.StageName(ns.Stage(f)) .. " · " .. L(trait[2], trait[3]), ns.SkinName(ns.Worn(f)),
        }, "\n"))
    end
    comparison:Show()
end

function J.CloseComparison() if comparison then comparison:Hide() end end
-- One step back for Escape
function J.CanGoBack() return comparison and comparison:IsShown() or ns.window.tab == "felt" and selectedWater ~= nil end
function J.Back()
    if comparison and comparison:IsShown() then comparison:Hide() else selectedWater = nil; Again() end
end

function J.CompareRows()
    local rows = { { head = L("Sammenlign fisk", "Compare fish") } }
    local ids = Workshop().comparison
    local a, b = ns.FishBy(ids[1]), ns.FishBy(ids[2])
    if a and b then
        Add(rows, { title = ns.FishName(a) .. " / " .. ns.FishName(b), buttons = {
            { L("Vis side om side", "View side by side"), function() ShowComparison(a, b) end },
        } })
    elseif a then
        Add(rows, { text = L("Vælg en fisk mere fra samme art.", "Choose another fish of the same species.") })
        for _, f in ipairs(ns.db.fish) do
            local fish = f
            if fish ~= a and SameSpecies(a, fish) then
                Add(rows, { title = ns.FishName(fish), fish = { fish.id, ns.FishStyle(fish) },
                    sub = (ns.Weight(fish.w) or "") .. " · " .. ns.SkinName(ns.Worn(fish)),
                    click = function() J.ToggleCompare(fish) end })
            end
        end
    else
        Add(rows, { text = L("Vælg Sammenlign fra et fiskekort.", "Choose Compare from a fish card.") })
    end
    return rows
end

local FILTERS = {
    { key = "pond", label = { "I reserven", "In the reserve" }, test = function(f) return not f.tank end },
    { key = "noted", label = { "Med note", "Has a note" }, test = function(f, s) return s.fish[f.u] ~= nil end },
    { key = "star", label = { "Favorit", "Favourite" }, test = function(f) return f.favorite end },
}
local function CopyFilters(f)
    return { pond = f.pond, noted = f.noted, star = f.star, from = f.from }
end

function J.FilterRows()
    local w, s = Workshop(), State()
    local f = w.filters
    local rows = { { head = L("Filtrér samlingen", "Filter the collection") } }
    local buttons = {}
    for _, item in ipairs(FILTERS) do
        local item = item
        buttons[#buttons + 1] = { L(unpack(item.label)), function() f[item.key] = not f[item.key]; Again() end, { lit = f[item.key] } }
    end
    Add(rows, { text = f.from and L("Fanget i %s", "Caught in %s"):format(f.from) or "", buttons = buttons })
    Add(rows, { text = "", buttons = {
        { L("Fanget i zone", "Caught in zone"), function()
            EditText(L("Søg i zonens navn", "Match zone name"), f.from, 50, function(value) f.from = value end)
        end },
        { L("Gem filter", "Save filter"), function()
            EditText(L("Filternavn", "Filter name"), "", 36, function(name)
                if name then
                    for _, old in ipairs(w.saved) do if old.name == name then old.filters = CopyFilters(f); return end end
                    if #w.saved == 8 then table.remove(w.saved, 1) end
                    w.saved[#w.saved + 1] = { name = name, filters = CopyFilters(f) }
                end
            end)
        end },
        { L("Nulstil", "Reset"), function() w.filters = {}; Again() end },
    } })
    for i, value in ipairs(w.saved) do
        local i, value = i, value
        Add(rows, { title = value.name, buttons = {
            { L("Brug", "Use"), function() w.filters = CopyFilters(value.filters); Again() end },
            { L("Fjern", "Remove"), function() table.remove(w.saved, i); Again() end },
        } })
    end
    local matched = 0
    local from = f.from and f.from:lower()
    for _, fish in ipairs(ns.db.fish) do
        local fish = fish
        local good = not from or (J.Zone(fish.z) or ""):lower():find(from, 1, true)
        for _, item in ipairs(FILTERS) do if f[item.key] and not item.test(fish, s) then good = false; break end end
        if good then
            matched = matched + 1
            Add(rows, { title = ns.FishName(fish), fish = { fish.id, ns.FishStyle(fish) }, sub = s.fish[fish.u] or fish.z,
                click = function() ViewFish(fish) end })
        end
    end
    if matched == 0 then Add(rows, { text = L("Ingen fisk matcher de valgte filtre.", "No fish match these filters.") }) end
    return rows
end

function J.Diagnostic(id, n, zone, evidence)
    local ledger = Workshop().ledger
    local row = { id = id, n = n, zone = zone, evidence = evidence,
        time = GetServerTime and GetServerTime() or time() }
    table.insert(ledger, 1, row)
    if #ledger > 40 then table.remove(ledger) end
end

function J.DiagnosticRows()
    local rows = { { head = L("Fangstdiagnostik", "Catch diagnostics") },
        { text = L("Viser de seneste registreringer. Flere kilder for samme kast tælles kun op til det højeste observerede antal.",
            "Shows recent observations. Multiple sources for one cast count only up to the largest observed amount.") } }
    local ledger = Workshop().ledger
    for _, r in ipairs(ledger) do
        local e = r.evidence
        local facts = { date("%d.%m %H:%M:%S", r.time) }
        if r.zone and r.zone ~= "?" then facts[#facts + 1] = r.zone end
        if e.source == "cast" then
            facts[#facts + 1] = L("Byttevindue %d · chat %d · andet addon %d · talt før %d", "Loot window %d · chat %d · other addon %d · already counted %d")
                :format(e.window, e.chat, e.other, e.before)
        else
            facts[#facts + 1] = e.source == "tfl" and "The Fishing Log" or L("Direkte addonmelding", "Direct addon report")
        end
        facts[#facts + 1] = L("Tilføjet: %d", "Added: %d"):format(r.n)
        Add(rows, { title = ns.species[r.id].name, sub = table.concat(facts, " · ") })
    end
    return rows
end

local sections = {
    { key = "felt", title = { "Feltguide", "Field guide" }, rows = ZoneRows },
    { key = "tur", title = { "Fisketure", "Trips" }, rows = TripRows },
    { key = "kalender", title = { "Fangstkalender", "Catch calendar" }, rows = CalendarRows },
    { key = "udstilling", title = { "Udstilling", "Exhibit" }, rows = ExhibitRows },
    { key = "noter", title = { "Noter", "Notes" }, rows = NotesRows },
    { key = "rute", title = { "Fiskerute", "Route" }, rows = J.RouteRows },
    { key = "sammenlign", title = { "Sammenlign", "Compare" }, rows = J.CompareRows },
    { key = "filtre", title = { "Filtrér fisk", "Fish filters" }, rows = J.FilterRows },
    { key = "diagnostik", title = { "Fangstdiagnostik", "Catch diagnostics" }, rows = J.DiagnosticRows },
}
function J.Navigation(active)
    local now = sections[1]
    for _, section in ipairs(sections) do if section.key == active then now = section end end
    return { text = "", buttons = {
        { L("Album", "Album"), function() ns.albumPlus.Close(); ns.window.OpenTab("album") end, { lit = active == "album" } },
        { L("Fiskenes bog", "The Book of Fishes"), function() ns.book.Open() end, { icon = "samling" } },
        ns.MenuButton(L(unpack(now.title)), function()
            local rows = {}
            for i, section in ipairs(sections) do
                rows[i] = { L(unpack(section.title)), function() ns.window.OpenTab(section.key) end, { lit = active == section.key } }
            end
            return rows
        end, { lit = active == now.key }),
    } }
end
for _, v in ipairs(sections) do
    local section = v
    ns.pages[section.key] = function()
        local rows = section.rows()
        table.insert(rows, 1, J.Navigation(section.key))
        return rows
    end
end

-- A small aquarium for the current fishing trip. Only the live catch event adds fish.
do
    local C = ns.COLOR
    local floor, min, max, sin, cos = math.floor, math.min, math.max, math.sin, math.cos
    local Pond = {}
    ns.pond = Pond

    local WIDTH, HEIGHT = 392, 174
    local LIMIT, GOAL, ARRIVAL = 16, 3, 2.4
    local DEFAULT_SCENE = "Elwynn Forest"
    local SCENES = {
        ["Elwynn Forest"] = {
            backdrop = "Bag_t_a.tga", da = "Elwynn", en = "Elwynn", reward = "lygte",
            decor = { { "p_tang", 30, 2 }, { "p_tangLav", 315, 2 }, { "d_vrag", 270, 1 } },
            accents = { "d_sten", "p_tangLav", "d_vrag" },
            spots = {
                ["crystal lake"] = { { "p_tang", 170 }, { "d_sten", 235 } },
                ["stone cairn lake"] = { { "d_sten", 162 }, { "d_s_a", 225 } },
            },
        },
        Darkshore = {
            backdrop = "Bag_t_i.tga", da = "Mørkekysten", en = "Darkshore", reward = "s_i",
            decor = { { "p_rod", 22, 2 }, { "d_anker", 294, 1 }, { "p_tangLav", 334, 2 } },
            accents = { "p_rodLav", "d_vrag", "d_anker" },
            spots = {
                auberdine = { { "d_anker", 172 }, { "d_vrag", 231 } },
                ["cliffspring falls"] = { { "d_sten", 164 }, { "p_rod", 239 } },
            },
        },
        Wetlands = {
            backdrop = "Bag_t_d.tga", da = "Vådområderne", en = "Wetlands", reward = "s_d",
            decor = { { "p_tang", 19, 2 }, { "d_sten", 276, 1 }, { "p_rod", 325, 2 } },
            accents = { "p_rodLav", "p_tangLav", "d_vrag" },
            spots = {
                ["menethil harbor"] = { { "d_anker", 170 }, { "d_kiste", 233 } },
                ["bluegill marsh"] = { { "p_tang", 162 }, { "p_rodLav", 230 } },
            },
        },
        ["Loch Modan"] = {
            backdrop = "Bag_t_c.tga", da = "Loch Modan", en = "Loch Modan", reward = "s_c",
            decor = { { "d_sten", 20, 1 }, { "p_tangLav", 55, 2 }, { "d_anker", 330, 1 } },
            accents = { "d_sten", "p_tangLav", "d_kiste" },
            spots = {
                ["stonewrought dam"] = { { "d_sten", 176 }, { "d_kiste", 233 } },
                ["the loch"] = { { "p_tangLav", 164 }, { "d_vrag", 240 } },
            },
        },
        ["Stranglethorn Vale"] = {
            backdrop = "Bag_t_f.tga", da = "Stranglethorn", en = "Stranglethorn", reward = "s_f",
            decor = { { "p_rodLav", 24, 2 }, { "d_kranie", 283, 1 }, { "p_tang", 326, 2 } },
            accents = { "p_rodLav", "d_vrag", "d_kranie" },
            spots = {
                ["booty bay"] = { { "d_anker", 168 }, { "d_kiste", 232 } },
                ["lake nazferiti"] = { { "p_rodLav", 166 }, { "d_vrag", 231 } },
            },
        },
        Feralas = {
            backdrop = "Bag_t_g.tga", da = "Feralas", en = "Feralas", reward = "s_g",
            decor = { { "p_tang", 20, 2 }, { "p_rodLav", 295, 2 }, { "d_sten", 340, 1 } },
            accents = { "p_tangLav", "d_sten", "d_koral" },
            spots = {
                ["verdantis river"] = { { "p_tang", 167 }, { "d_sten", 227 } },
                ["the forgotten coast"] = { { "d_koral", 166 }, { "d_vrag", 236 } },
            },
        },
        Tanaris = {
            backdrop = "Bag_t_o.tga", da = "Tanaris", en = "Tanaris", reward = "kiste",
            decor = { { "d_kranie", 26, 1 }, { "d_sten", 288, 1 }, { "d_koral", 344, 1 } },
            accents = { "d_anker", "d_vrag", "d_koral" },
            spots = {
                ["steamwheedle port"] = { { "d_anker", 168 }, { "d_vrag", 238 } },
                ["wavestrider beach"] = { { "d_koral", 172 }, { "d_sten", 230 } },
            },
        },
        ["The Barrens"] = {
            backdrop = "Bag_t_b.tga", da = "The Barrens", en = "The Barrens", reward = "s_b",
            decor = { { "d_sten", 28, 1 }, { "d_kranie", 286, 1 }, { "p_tangLav", 330, 2 } },
            accents = { "d_sten", "p_tangLav", "d_anker" },
            spots = {
                ["lushwater oasis"] = { { "p_tang", 174 }, { "d_sten", 236 } },
                ratchet = { { "d_anker", 168 }, { "d_kiste", 232 } },
            },
        },
        Desolace = {
            backdrop = "Bag_t_e.tga", da = "Desolace", en = "Desolace", reward = "s_e",
            decor = { { "d_kranie", 26, 1 }, { "d_sten", 285, 1 }, { "d_anker", 347, 1 } },
            accents = { "d_koral", "d_kranie", "d_vrag" },
            spots = {
                ["shadowprey village"] = { { "d_anker", 166 }, { "d_vrag", 239 } },
                ["sar'theris strand"] = { { "d_koral", 162 }, { "d_kranie", 232 } },
            },
        },
        Winterspring = {
            backdrop = "Bag_t_h.tga", da = "Winterspring", en = "Winterspring", reward = "s_h",
            decor = { { "d_sten", 24, 1 }, { "d_lygte", 292, 1 }, { "d_jul", 341, 1 } },
            accents = { "d_sten", "d_lygte", "p_rodLav" },
            spots = {
                ["frostfire hot springs"] = { { "d_sten", 172 }, { "d_kiste", 229 } },
                ["lake kel'theril"] = { { "d_lygte", 162 }, { "d_sten", 231 } },
            },
        },
        ["Swamp of Sorrows"] = {
            backdrop = "Bag_t_j.tga", da = "Swamp of Sorrows", en = "Swamp of Sorrows", reward = "s_j",
            decor = { { "p_rod", 25, 2 }, { "d_kranie", 284, 1 }, { "p_tangLav", 335, 2 } },
            accents = { "d_murloc", "d_koral", "p_rodLav" },
            spots = {
                ["pool of tears"] = { { "d_murloc", 174 }, { "d_sten", 237 } },
                ["misty reed strand"] = { { "p_rod", 167 }, { "d_koral", 230 } },
            },
        },
        ["Dun Morogh"] = {
            backdrop = "Bag_t_k.tga", da = "Dun Morogh", en = "Dun Morogh", reward = "jul",
            decor = { { "d_s_h", 25, 1 }, { "d_sten", 280, 1 }, { "d_s_h", 343, 1 } },
            accents = { "d_s_h", "d_s_c", "d_sten" },
            spots = {
                ["iceflow lake"] = { { "d_s_h", 166 }, { "d_s_c", 232 } },
                ["helm's bed lake"] = { { "d_sten", 168 }, { "d_kiste", 234 } },
            },
        },
        ["Redridge Mountains"] = {
            backdrop = "Bag_t_l.tga", da = "Redridge", en = "Redridge", reward = "murloc",
            decor = { { "d_anker", 24, 1 }, { "p_tangLav", 284, 2 }, { "d_lygte", 343, 1 } },
            accents = { "d_kiste", "p_tang", "d_vrag" },
            spots = {
                lakeshire = { { "d_anker", 165 }, { "d_kiste", 233 } },
                ["lake everstill"] = { { "p_tang", 166 }, { "d_vrag", 238 } },
            },
        },
        Teldrassil = {
            backdrop = "Bag_t_m.tga", da = "Teldrassil", en = "Teldrassil", reward = "tang",
            decor = { { "p_rod", 24, 2 }, { "d_sten", 285, 1 }, { "d_lygte", 344, 1 } },
            accents = { "p_rodLav", "d_koral", "d_sten" },
            spots = {
                ["wellspring lake"] = { { "p_rod", 171 }, { "d_sten", 237 } },
                ["rut'theran village"] = { { "d_koral", 166 }, { "d_vrag", 234 } },
            },
        },
        Westfall = {
            backdrop = "Bag_t_n.tga", da = "Westfall", en = "Westfall", reward = "anker",
            decor = { { "d_lygte", 25, 1 }, { "d_vrag", 273, 1 }, { "d_koral", 350, 1 } },
            accents = { "d_lygte", "d_vrag", "d_koral" },
            spots = {
                longshore = { { "d_koral", 168 }, { "d_vrag", 234 } },
                ["westfall lighthouse"] = { { "d_lygte", 171 }, { "d_sten", 238 } },
            },
        },
        Duskwood = {
            backdrop = "Bag_t_p.tga", da = "Duskwood", en = "Duskwood", reward = "slot",
            decor = { { "d_kranie", 25, 1 }, { "d_sten", 281, 1 }, { "d_lygte", 344, 1 } },
            accents = { "d_kranie", "d_lygte", "p_rodLav" },
            spots = {
                ["the darkened bank"] = { { "d_kranie", 171 }, { "d_lygte", 232 } },
                ["darrowmere lake"] = { { "d_sten", 166 }, { "p_rodLav", 239 } },
            },
        },
        Riverglades = {
            backdrop = "Bag_sump.tga", da = "Riverglades", en = "Riverglades", reward = "vrag",
            decor = { { "p_tang", 22, 2 }, { "d_anker", 285, 1 }, { "p_rodLav", 338, 2 } },
            accents = { "d_anker", "p_tangLav", "d_sten" },
            spots = {
                ["powderfuse port"] = { { "d_anker", 170 }, { "d_kiste", 232 } },
                ["windstead lake"] = { { "p_tang", 165 }, { "d_sten", 236 } },
                ["bristle hills"] = { { "p_rodLav", 168 }, { "d_sten", 232 } },
                ["farholde keep"] = { { "d_slot", 173 }, { "p_tangLav", 240 } },
                ["krol'dok stronghold"] = { { "d_kranie", 170 }, { "d_sten", 239 } },
            },
        },
        ["Zephras Isle"] = {
            backdrop = "Bag_lag.tga", da = "Zephras Isle", en = "Zephras Isle", reward = "koral",
            decor = { { "d_sten", 25, 1 }, { "d_vrag", 265, 1 }, { "p_tangLav", 340, 2 } },
            accents = { "d_sten", "d_anker", "p_tangLav" },
            spots = {
                ["windsong lake"] = { { "p_tang", 166 }, { "d_s_a", 231 } },
                ["gustberry lowlands"] = { { "p_rodLav", 168 }, { "d_sten", 237 } },
                valanaar = { { "d_lygte", 167 }, { "d_s_a", 240 } },
            },
        },
        ["Shen'dralas"] = {
            backdrop = "Bag_soe.tga", da = "Shen'dralas", en = "Shen'dralas", reward = "rod",
            decor = { { "p_tang", 25, 2 }, { "d_murloc", 284, 1 }, { "d_kranie", 334, 1 } },
            accents = { "d_murloc", "d_sten", "p_tangLav" },
            spots = {
                ["outcast hideaway"] = { { "d_kranie", 168 }, { "d_murloc", 236 } },
            },
        },
        ["Mount Hyjal"] = {
            backdrop = "Bag_vin.tga", da = "Mount Hyjal", en = "Mount Hyjal", reward = "sten",
            decor = { { "p_tang", 28, 2 }, { "d_lygte", 286, 1 }, { "p_tangLav", 339, 2 } },
            accents = { "d_lygte", "d_vrag", "p_tangLav" },
            spots = {
                ["summit of eternity"] = { { "d_lygte", 168 }, { "p_tang", 236 } },
                ["cradle of tranquility"] = { { "d_vrag", 174 }, { "p_tangLav", 238 } },
                ["felblood scar"] = { { "d_kranie", 170 }, { "d_sten", 241 } },
            },
        },
        ["City of Dalaran"] = {
            backdrop = "Bag_t_c.tga", tint = { 0.79, 0.72, 1 },
            da = "Dalaran i Alterac", en = "Dalaran in Alterac", reward = "slot",
            decor = { { "d_lygte", 25, 1 }, { "d_slot", 263, 1 }, { "d_sten", 343, 1 } },
            accents = { "d_lygte", "d_sten", "p_tangLav" },
            spots = {
                ["the eventide"] = { { "d_lygte", 164 }, { "d_sten", 236 } },
                ["the violet hold"] = { { "d_slot", 166 }, { "d_kiste", 235 } },
                ["the underbelly"] = { { "p_tangLav", 170 }, { "d_kranie", 238 } },
            },
        },
        ["Blackfathom Deeps"] = {
            backdrop = "Bag_lag.tga", da = "Blackfathom Deeps", en = "Blackfathom Deeps", reward = "koral",
            decor = { { "d_koral", 28, 1 }, { "d_murloc", 270, 1 }, { "p_tangLav", 343, 2 } },
            accents = { "d_koral", "d_sten", "p_tangLav" },
        },
        ["The Deadmines"] = {
            backdrop = "Bag_t_n.tga", da = "The Deadmines", en = "The Deadmines", reward = "anker",
            decor = { { "d_sten", 26, 1 }, { "d_vrag", 270, 1 }, { "d_anker", 345, 1 } },
            accents = { "d_anker", "d_vrag", "d_kiste" },
            spots = { ["ironclad cove"] = { { "d_anker", 168 }, { "d_kiste", 236 } } },
        },
        ["Wailing Caverns"] = {
            backdrop = "Bag_t_b.tga", da = "Wailing Caverns", en = "Wailing Caverns", reward = "tang",
            decor = { { "p_tangLav", 27, 2 }, { "d_sten", 271, 1 }, { "p_rodLav", 339, 2 } },
            accents = { "p_tangLav", "d_sten", "p_rodLav" },
        },
        ["Scarlet Monastery"] = {
            backdrop = "Bag_t_p.tga", da = "Scarlet Monastery", en = "Scarlet Monastery", reward = "lygte", goal = 2,
            decor = { { "d_lygte", 34, 1 }, { "d_sten", 275, 1 }, { "d_lygte", 344, 1 } },
            accents = { "d_lygte", "d_sten", "d_kranie" },
        },
        Maraudon = {
            backdrop = "Bag_soe.tga", da = "Maraudon", en = "Maraudon", reward = "rod",
            decor = { { "p_rodLav", 29, 2 }, { "d_sten", 275, 1 }, { "p_tang", 342, 2 } },
            accents = { "p_rodLav", "d_sten", "p_tang" },
        },
        ["Temple of Atal'Hakkar"] = {
            backdrop = "Bag_sump.tga", da = "Sunken Temple", en = "Sunken Temple", reward = "murloc",
            decor = { { "p_tang", 25, 2 }, { "d_murloc", 276, 1 }, { "d_kranie", 339, 1 } },
            accents = { "d_murloc", "d_kranie", "p_tang" },
        },
        Scholomance = {
            backdrop = "Bag_t_p.tga", tint = { 0.72, 0.83, 1 },
            da = "Scholomance", en = "Scholomance", reward = "kranie", goal = 1,
            decor = { { "d_kranie", 27, 1 }, { "d_lygte", 276, 1 }, { "p_rodLav", 337, 2 } },
            accents = { "d_kranie", "d_lygte", "p_rodLav" },
        },
        Stratholme = {
            backdrop = "Bag_t_p.tga", tint = { 1, 0.8, 0.7 },
            da = "Stratholme", en = "Stratholme", reward = "kiste",
            decor = { { "d_sten", 31, 1 }, { "d_slot", 258, 1 }, { "d_kranie", 339, 1 } },
            accents = { "d_sten", "d_kiste", "d_kranie" },
        },
        ["Zul'Gurub"] = {
            backdrop = "Bag_t_f.tga", da = "Zul'Gurub", en = "Zul'Gurub", reward = "s_f",
            decor = { { "p_rodLav", 25, 2 }, { "d_murloc", 270, 1 }, { "d_sten", 342, 1 } },
            accents = { "p_rodLav", "d_sten", "p_tangLav" },
            spots = { ["pagle's point"] = { { "d_vrag", 168 }, { "d_kiste", 236 } } },
        },
        ["Alterac Valley"] = {
            backdrop = "Bag_t_h.tga", da = "Alterac Valley", en = "Alterac Valley", reward = "jul",
            decor = { { "d_sten", 25, 1 }, { "d_lygte", 278, 1 }, { "p_tangLav", 338, 2 } },
            accents = { "d_sten", "d_lygte", "p_tangLav" },
        },
        ["Arathi Basin"] = {
            backdrop = "Bag_t_d.tga", da = "Arathi Basin", en = "Arathi Basin", reward = "s_d",
            decor = { { "p_tang", 25, 2 }, { "d_kiste", 267, 1 }, { "d_sten", 341, 1 } },
            accents = { "p_tang", "d_kiste", "d_sten" },
        },
        ["The Drowned City"] = {
            backdrop = "Bag_lag.tga", tint = { 0.73, 0.92, 0.94 },
            da = "The Drowned City", en = "The Drowned City", reward = "vrag",
            decor = { { "d_koral", 25, 1 }, { "d_slot", 262, 1 }, { "d_vrag", 344, 1 } },
            accents = { "d_koral", "d_slot", "d_vrag" },
        },
        ["Excavation Site: Wetlands"] = {
            backdrop = "Bag_t_d.tga", da = "Excavation Site: Wetlands", en = "Excavation Site: Wetlands",
            reward = "s_c", goal = 2,
            decor = { { "d_sten", 27, 1 }, { "d_kiste", 278, 1 }, { "p_rodLav", 337, 2 } },
            accents = { "d_sten", "d_kiste", "p_rodLav" },
        },
        ["The Hall of Thanes"] = {
            backdrop = "Bag_t_k.tga", da = "The Hall of Thanes", en = "The Hall of Thanes", reward = "slot", goal = 1,
            decor = { { "d_lygte", 25, 1 }, { "d_sten", 277, 1 }, { "d_kiste", 343, 1 } },
            accents = { "d_lygte", "d_sten", "d_kiste" },
        },
        ["Blackmaw Hold"] = {
            backdrop = "Bag_t_p.tga", da = "Blackmaw Hold", en = "Blackmaw Hold", reward = "sten", goal = 1,
            decor = { { "d_sten", 22, 1 }, { "p_rodLav", 280, 2 }, { "d_kranie", 344, 1 } },
            accents = { "d_sten", "p_rodLav", "d_kranie" },
        },
        ["Hyjal Summit"] = {
            backdrop = "Bag_vin.tga", da = "Hyjal Summit", en = "Hyjal Summit", reward = "lygte",
            decor = { { "p_tang", 25, 2 }, { "d_lygte", 275, 1 }, { "d_sten", 341, 1 } },
            accents = { "p_tang", "d_lygte", "d_sten" },
        },
        ["The Barrow Deeps"] = {
            backdrop = "Bag_t_p.tga", tint = { 0.82, 0.75, 1 },
            da = "The Barrow Deeps", en = "The Barrow Deeps", reward = "kranie", goal = 1,
            decor = { { "p_rodLav", 26, 2 }, { "d_kranie", 275, 1 }, { "d_lygte", 343, 1 } },
            accents = { "p_rodLav", "d_kranie", "d_lygte" },
        },
        ["Zul'Farrak"] = {
            backdrop = "Bag_t_o.tga", da = "Zul'Farrak", en = "Zul'Farrak", reward = "murloc",
            decor = { { "d_sten", 26, 1 }, { "d_murloc", 277, 1 }, { "p_tangLav", 341, 2 } },
            accents = { "d_sten", "d_murloc", "p_tangLav" },
        },
    }
    -- Instance IDs, distinct from the area and world-map IDs used elsewhere.
    local instanceScenes = {
        [2959] = "City of Dalaran", [48] = "Blackfathom Deeps", [36] = "The Deadmines",
        [43] = "Wailing Caverns", [189] = "Scarlet Monastery", [349] = "Maraudon",
        [109] = "Temple of Atal'Hakkar", [289] = "Scholomance", [329] = "Stratholme", [309] = "Zul'Gurub",
        [30] = "Alterac Valley", [529] = "Arathi Basin", [2970] = "The Drowned City",
        [2998] = "Excavation Site: Wetlands", [3065] = "The Hall of Thanes", [2974] = "Blackmaw Hold",
        [2981] = "Hyjal Summit", [3052] = "The Barrow Deeps", [209] = "Zul'Farrak",
    }
    -- Some fishing addons label instance catches with the enclosing world map.
    local instanceWorldZones = {
        ["City of Dalaran"] = "Alterac Mountains", ["The Drowned City"] = "Stranglethorn Vale",
        ["Excavation Site: Wetlands"] = "Wetlands", ["Hyjal Summit"] = "Mount Hyjal",
        ["The Barrow Deeps"] = "Mount Hyjal", ["Zul'Farrak"] = "Tanaris",
        ["The Deadmines"] = "Westfall", ["Wailing Caverns"] = "The Barrens",
        ["Blackfathom Deeps"] = "Ashenvale", ["Scarlet Monastery"] = "Tirisfal Glades",
        Maraudon = "Desolace", ["Temple of Atal'Hakkar"] = "Swamp of Sorrows",
        Scholomance = "Western Plaguelands", Stratholme = "Eastern Plaguelands", ["Zul'Gurub"] = "Stranglethorn Vale",
    }
    local sceneAliases = {
        ["Dalaran"] = "City of Dalaran", ["Dalaran in Alterac"] = "City of Dalaran",
        ["Deadmines"] = "The Deadmines", ["The Wailing Caverns"] = "Wailing Caverns",
        ["Sunken Temple"] = "Temple of Atal'Hakkar", ["The Temple of Atal'Hakkar"] = "Temple of Atal'Hakkar",
        ["Excavation Site: Wetland"] = "Excavation Site: Wetlands",
    }
    local dalaranSpots = {
        ["the eventide fountain"] = "The Eventide", ["eventide fountain"] = "The Eventide",
        ["violet hold"] = "The Violet Hold", ["sewers"] = "The Underbelly", ["the sewers"] = "The Underbelly",
    }
    -- Area IDs of the named waters, so their decor also appears when the game is not in English.
    -- The IDs of the places new in Forever are not known yet. In other languages these show the zone's own decor.
    local AREAS = {
        [442] = "auberdine", [1022] = "bluegill marsh", [35] = "booty bay", [445] = "cliffspring falls",
        [18] = "crystal lake", [2297] = "darrowmere lake", [2299] = "darrowmere lake",
        [2246] = "frostfire hot springs", [212] = "helm's bed lake", [211] = "iceflow lake",
        [1582] = "ironclad cove", [68] = "lake everstill", [2251] = "lake kel'theril", [37] = "lake nazferiti",
        [69] = "lakeshire", [2] = "longshore", [387] = "lushwater oasis", [150] = "menethil harbor",
        [300] = "misty reed strand", [74] = "pool of tears", [392] = "ratchet", [702] = "rut'theran village",
        [598] = "sar'theris strand", [2408] = "shadowprey village", [977] = "steamwheedle port",
        [86] = "stone cairn lake", [146] = "stonewrought dam", [799] = "the darkened bank",
        [1108] = "the forgotten coast", [556] = "the loch", [2521] = "verdantis river",
        [988] = "wavestrider beach", [266] = "wellspring lake", [115] = "westfall lighthouse",
    }
    local spotKeys
    local function SpotKey(spot)
        if not spotKeys then
            spotKeys = {}
            for id, key in pairs(AREAS) do
                local name = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(id)
                if name then spotKeys[name] = key end
            end
        end
        return spotKeys[spot] or spot:lower():gsub("’", "'")
    end
    local frame
    local swimmers = {}
    local pending = 0

    local function SpeciesCount(species)
        local n = 0
        for _ in pairs(species) do n = n + 1 end
        return n
    end

    local function NamedPlace(place)
        return place and (sceneAliases[place:gsub("’", "'")] or place)
    end

    local function SceneKey(place)
        place = NamedPlace(place)
        place = place and place:gsub("’", "'")
        if SCENES[place] then return place end
        local water = waters[place]
        if SCENES[water] then return water end
    end

    function Pond.Reward(place) local key = SceneKey(place); return key and SCENES[key].reward end

    local function CatchLocation(zone)
        local place = NamedPlace(J.Zone(zone))
        if not place then return end
        local current = GetRealZoneText and GetRealZoneText()
        local here = NamedPlace(J.Zone(current))
        local spot = GetSubZoneText and GetSubZoneText()
        local instance
        if GetInstanceInfo then
            local name, _, _, _, _, _, _, id = GetInstanceInfo()
            local mapped = instanceScenes[id]
            if mapped and (place == here or place == mapped or zone == name or zone == spot
                or place == instanceWorldZones[mapped]) then
                instance = mapped
                place = mapped
            end
        end
        if (instance or here == place) and spot and spot ~= "" and spot ~= current and NamedPlace(spot) ~= place then
            if place == "City of Dalaran" then spot = dalaranSpots[spot:lower()] or spot end
            return place, spot
        end
        return place
    end

    local function RewardProgress(state, key)
        if not state then return end
        if key == DEFAULT_SCENE then return state end
        return state.sceneRewards and state.sceneRewards[key]
    end

    local function RecordSpecies(state, key, id)
        if not key then return end
        local progress = RewardProgress(state, key)
        if not progress then
            progress = { species = {} }
            state.sceneRewards = state.sceneRewards or {}
            state.sceneRewards[key] = progress
        end
        if progress.unlocked then return end
        local base = ns.species[id].kin
        progress.species[ns.species[base] and base or id] = true
        local scene = SCENES[key]
        if SpeciesCount(progress.species) < (scene.goal or GOAL) then return end
        progress.unlocked = true
        local reward = scene.reward
        ns.GiveDecor(reward)
        return ns.Named(ns.decorBy[reward]), reward
    end

    -- Rings on the surface: where a new fish comes in, and now and then above the one that swims highest
    local rings, nextRing, ringTime = {}, 3, 0
    local function Ring(x)
        for _, ring in ipairs(rings) do if not ring.age then ring.x, ring.age = x, 0 return end end
    end
    local function DrawRings(dt)
        ringTime = ringTime + dt
        if ringTime >= nextRing then
            local top
            for _, fish in ipairs(swimmers) do if fish.catch and fish.drawX and fish.age > ARRIVAL and (not top or fish.drawY < top.drawY) then top = fish end end
            if top then Ring(top.drawX) end
            nextRing = ringTime + (ns.db.opts.calm and 9 or 4) + math.random() * 3
        end
        for _, ring in ipairs(rings) do
            if ring.age then
                ring.age = ring.age + dt
                if ring.age >= 1.5 then ring.age = nil; ring:Hide()
                else
                    local size = 2 + floor(ring.age * 12)
                    ring:SetSize(size * 3, max(2, floor(size * 0.6)))
                    ring:ClearAllPoints()
                    ring:SetPoint("CENTER", frame.water, "TOPLEFT", ring.x, -7)
                    ring:SetAlpha((1 - ring.age / 1.5) * 0.75)
                    ring:Show()
                end
            end
        end
    end

    local function Pose(fish)
        local age = fish.age
        if age < 0 then return end
        local swim = max(0, age - ARRIVAL)
        local angle = fish.phase + swim * (0.32 + fish.lane % 4 * 0.045)
        local radius = max(8, WIDTH / 2 - fish.half - 12)
        local x = WIDTH / 2 + sin(angle) * radius
        local y = fish.y + sin(swim * 0.9 + fish.phase) * 5
        local progress = min(1, age / ARRIVAL)
        if progress < 1 then
            local ease = progress * progress * (3 - 2 * progress)
            x = -fish.half + ease * (x + fish.half)
        end
        local direction = progress < 1 and 1 or (cos(angle) >= 0 and 1 or -1)
        if fish.dir ~= direction then fish.dir = direction; fish:Layout() end
        fish:Animate(floor(age * (6 + fish.lane % 3)) % 4 + 1)
        fish:Face(floor(age * 2) % 4 == 0 and 2 or 1, 1, 0, floor(age * 4) % 4 + 1)
        x, y = ns.Round(x), ns.Round(y)
        if x ~= fish.drawX or y ~= fish.drawY then
            fish:SetPoint("CENTER", frame.water, "TOPLEFT", x, -y)
            fish.drawX, fish.drawY = x, y
        end
        if not fish:IsShown() then fish:Show() end
    end

    -- The fish under the pointer: its name, and a click opens it
    local label
    local function Under()
        if not frame.water:IsMouseOver() then return end
        local cx, cy = GetCursorPosition()
        local s = frame.water:GetEffectiveScale()
        local x, y = cx / s - frame.water:GetLeft(), frame.water:GetTop() - cy / s
        for _, fish in ipairs(swimmers) do
            if fish.catch and fish:IsShown() and fish.drawX and math.abs(x - fish.drawX) < fish.half + 4 and math.abs(y - fish.drawY) < 18 then return fish end
        end
    end
    local function Living(catch) return catch.u and ns.FishBy(catch.u) end
    local function Name()
        local fish = Under()
        if not fish then label:Hide(); return end
        local f = Living(fish.catch)
        local text = f and ns.FishName(f) or ns.species[fish.catch.id].name
        if label.text:GetText() ~= text then label.text:SetText(text) end
        local w = label.text:GetStringWidth() + 12
        label:SetSize(w, ns.U(18))
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", frame.water, "TOPLEFT", ns.Clamp(fish.drawX - w / 2, 2, max(2, WIDTH - w - 2)), -max(2, fish.drawY - 38))
        label:Show()
    end
    local function Open()
        local fish = not InCombatLockdown() and Under()
        if not fish then return end
        local f = Living(fish.catch)
        if f then ns.window.OpenFish(f)
        elseif not (ns.window.photo or ns.window.immersive) then ns.guest = nil; ns.albumPlus.Open(fish.catch.id) end
    end

    local function Update(_, elapsed)
        pending = pending + elapsed
        if pending < 0.04 then return end
        local dt = min(pending, 0.1)
        pending = 0
        Name()
        for _, fish in ipairs(swimmers) do
            if fish.catch then
                if fish.age < 0 and fish.age + dt >= 0 then Ring(24) end
                fish.age = fish.age + dt
                Pose(fish)
            end
        end
        DrawRings(dt)
    end

    local function Attach(fish, catch, delay)
        fish.catch = catch
        fish.age = delay and -delay or ARRIVAL + fish.lane * 0.19
        fish.phase = delay and ((fish.lane * 37) % 19 - 9) / 8 or fish.lane * 2.3
        fish.drawX, fish.drawY = nil, nil
        fish.dir, fish.step, fish.gape, fish.gaze, fish.lid, fish.flap = 1, 1, 1, 1, 0, 2
        local style = ns.FishStyle(catch)
        local shape = ns.Shape(ns.Drawing(catch.id, style), catch.stage)
        local scale = max(1, min(2, floor(145 / shape.w), floor(61 / shape.h)))
        fish:Dress(catch.id, style, catch.stage, scale)
        fish.half = shape.w * scale / 2
        local halfHeight = shape.h * scale / 2
        fish.y = ns.Clamp(29 + (fish.lane * 41) % 98, halfHeight + 8, HEIGHT - halfHeight - 33)
        fish:Hide()
        Pose(fish)
    end

    local function DrawScene(scene)
        frame.title:SetText("Live Pond · " .. ns.ZoneLabel(L(scene.da, scene.en)))
        if frame.scene == scene then return end
        frame.scene = scene
        frame.backdrop:SetTexture(ns.MEDIA .. scene.backdrop, "CLAMP", "CLAMP", "NEAREST")
        local tint = scene.tint
        frame.backdrop:SetVertexColor(tint and tint[1] or 1, tint and tint[2] or 1, tint and tint[3] or 1)
        frame.backdrop:SetTexCoord(0, 320 / 512, (180 - HEIGHT * 320 / WIDTH) / 256, 180 / 256)
        for i, spec in ipairs(scene.decor) do
            local art = frame.decor[i]
            ns.SetArt(art, spec[1])
            art:SetSize(art.w * spec[3], art.h * spec[3])
            art:SetPoint("BOTTOMLEFT", spec[2], 8)
        end
        local decoration = ns.decorBy[scene.reward]
        local reward = ns.SetArt(frame.rewardArt, (decoration.plant and "p_" or "d_") .. scene.reward)
        reward:SetSize(reward.w, reward.h)
    end

    local function PlaceSpotArt(texture, key, x)
        local art = ns.SetArt(texture, key)
        art:SetSize(art.w, art.h)
        art:SetPoint("BOTTOM", frame.water, "BOTTOMLEFT", x, 10)
        art:Show()
    end

    local function DrawSpot(scene, spot)
        frame.spotArt:SetShown(spot ~= nil)
        if not spot then
            frame.spotExtra:Hide()
            frame.spotScene, frame.spot = nil, nil
            return
        end
        if frame.spotScene == scene and frame.spot == spot then return end
        frame.spotScene, frame.spot = scene, spot
        local arrangement = scene.spots and scene.spots[SpotKey(spot)]
        if arrangement then
            PlaceSpotArt(frame.spotArt, arrangement[1][1], arrangement[1][2])
            PlaceSpotArt(frame.spotExtra, arrangement[2][1], arrangement[2][2])
            return
        end
        frame.spotExtra:Hide()
        local seed = 0
        for i = 1, #spot do seed = (seed * 31 + spot:byte(i)) % 4093 end
        PlaceSpotArt(frame.spotArt, scene.accents[seed % #scene.accents + 1], 176 + seed % 66)
    end

    local function Refresh(arrivals)
        if not frame or not frame:IsShown() then return end
        local state = ns.db.livePond
        local trip = state and state.trip
        if trip and trip.character ~= ns.catch.CharKey() then trip = nil end
        local key = SceneKey(trip and trip.zone) or DEFAULT_SCENE
        local scene = SCENES[key]
        DrawScene(scene)
        DrawSpot(scene, trip and trip.spot)
        local active, wanted = {}, {}
        local recent = trip and trip.recent or {}
        for _, catch in ipairs(recent) do wanted[catch] = true end
        for _, fish in ipairs(swimmers) do
            if fish.catch and wanted[fish.catch] then active[fish.catch] = true
            else fish.catch = nil; fish:Hide() end
        end
        for _, catch in ipairs(recent) do
            if ns.species[catch.id] and not active[catch] then
                local slot
                for _, fish in ipairs(swimmers) do
                    if not fish.catch then slot = fish; break end
                end
                if not slot then
                    slot = ns.NewFish(frame.water)
                    slot.lane = #swimmers + 1
                    swimmers[slot.lane] = slot
                end
                Attach(slot, catch, arrivals and arrivals[catch])
            end
        end
        frame.count:SetText(L("Fanget på turen: %s", "Trip catches: %s"):format(ns.Num(trip and trip.count or 0)))
        local location = trip and trip.zone and ns.ZoneLabel(trip.zone) or L("Venter på din første fangst", "Waiting for your first catch")
        frame.location:SetText(trip and trip.spot and (location .. " · " .. trip.spot) or location)
        local progress = RewardProgress(state, key)
        local unlocked = progress and progress.unlocked
        local name = ns.Named(ns.decorBy[scene.reward])
        frame.rewardArt:SetShown(unlocked == true)
        frame.reward:SetText(unlocked and L("%s låst op · se lageret", "%s unlocked · check storage"):format(name)
            or L("%s · %d/%d arter i dette farvand", "%s · %d/%d species in these waters")
                :format(name, progress and SpeciesCount(progress.species) or 0, scene.goal or GOAL))
    end

    local function Build()
        frame = CreateFrame("Frame", "GillMatesLivePond", UIParent)
        frame:SetSize(WIDTH + 16, HEIGHT + 98)
        local position = ns.db.livePondPosition
        if position then
            frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", position.x, position.y)
        else
            frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -28, -212)
        end
        frame:SetFrameStrata("MEDIUM")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:Hide()
        ns.Box(frame, C.deep, C.woodLight, C.woodDark)
        local drag = CreateFrame("Frame", nil, frame)
        drag:SetPoint("TOPLEFT", 8, -5)
        drag:SetSize(WIDTH - 28, 27)
        drag:EnableMouse(true)
        drag:RegisterForDrag("LeftButton")
        drag:SetScript("OnDragStart", function() frame:StartMoving() end)
        drag:SetScript("OnDragStop", function()
            frame:StopMovingOrSizing()
            local x, y = frame:GetLeft(), frame:GetTop()
            if x and y then ns.db.livePondPosition = { x = ns.Round(x), y = ns.Round(y) } end
        end)
        frame.title = ns.Text(drag, 19, C.gold, nil, true)
        frame.title:SetPoint("LEFT", 3, 0)
        frame.title:SetWidth(WIDTH - 34)
        frame.title:SetWordWrap(false)
        local close = ns.Button(frame, 14, true)
        close:SetSize(25, 23)
        close:SetPoint("TOPRIGHT", -8, -7)
        close.Set("×", function() frame:Hide() end)

        local water = CreateFrame("Frame", nil, frame)
        frame.water = water
        water:SetPoint("TOPLEFT", 8, -37)
        water:SetSize(WIDTH, HEIGHT)
        water:SetClipsChildren(true)
        frame:EnableMouse(true) -- clicks on the pond do not go through to the world
        water:EnableMouse(true)
        water:SetScript("OnMouseUp", function(_, b) if b == "LeftButton" then Open() end end)
        label = CreateFrame("Frame", nil, water)
        label:SetFrameLevel(water:GetFrameLevel() + 20)
        ns.Fill(label, { 0.02, 0.09, 0.11 }, "BACKGROUND", 0, 0.78):SetAllPoints()
        label.text = ns.Text(label, 12)
        label.text:SetPoint("CENTER")
        label:Hide()
        frame.backdrop = ns.Tex(water, "Bag_t_a.tga", "BACKGROUND")
        frame.backdrop:SetAllPoints()
        frame.decor = {}
        for i = 1, 3 do frame.decor[i] = ns.Art(water, "d_sten", "ARTWORK") end
        frame.spotArt = ns.Art(water, "d_sten", "ARTWORK")
        frame.spotExtra = ns.Art(water, "d_sten", "ARTWORK")
        frame.spotExtra:Hide()
        frame.rewardArt = ns.Art(water, "d_lygte", "ARTWORK")
        frame.rewardArt:SetPoint("BOTTOMLEFT", 105, 12)

        for i = 1, 4 do rings[i] = ns.Art(water, "vejr_ring", "OVERLAY"); rings[i]:Hide() end
        frame.count = ns.Text(frame, 14, C.gold, nil, true)
        frame.count:SetPoint("TOPLEFT", 10, -(HEIGHT + 42))
        frame.location = ns.Text(frame, 12, C.soft, nil, true)
        frame.location:SetPoint("TOPLEFT", 10, -(HEIGHT + 62))
        frame.location:SetWidth(WIDTH - 4)
        frame.location:SetWordWrap(false)
        frame.reward = ns.Text(frame, 12, C.text, nil, true)
        frame.reward:SetPoint("BOTTOMLEFT", 10, 7)
        frame:SetScript("OnUpdate", Update)
        tinsert(UISpecialFrames, "GillMatesLivePond")
    end

    function Pond.IsShown() return frame and frame:IsShown() end
    function Pond.Close() if frame then frame:Hide() end end
    function Pond.Toggle()
        if not frame then Build() end
        if frame:IsShown() then frame:Hide(); return end
        frame:Show()
        Refresh()
    end

    ns.On("catch", function(id, n, zone, _, fish)
        local journal = State().trip
        if not journal then return end
        local state = ns.db.livePond
        if not state then state = { species = {} }; ns.db.livePond = state end
        local trip = state.trip
        if not trip or trip.character ~= journal.character or trip.started ~= journal.started then
            trip = { character = journal.character, started = journal.started, count = 0, recent = {} }
            state.trip = trip
        end
        trip.count = trip.count + n
        local place, spot = CatchLocation(zone)
        trip.zone = place or trip.zone
        trip.spot = spot
        if place and spot then catalogue.Record(State(), place, spot, SpotKey(spot), FishID(id), n) end
        local unlocked, prize = RecordSpecies(state, SceneKey(place), id)

        local arrivals, visible = {}, min(n, LIMIT)
        local recent = trip.recent
        while #recent + visible > LIMIT do table.remove(recent, 1) end
        for i = 1, visible do
            local actual = i == visible and fish
            local catch = { id = id, sk = actual and actual.sk or "nat", stage = actual and ns.Stage(actual) or 3,
                look = actual and actual.look or nil, u = actual and actual.u or nil }
            recent[#recent + 1] = catch
            arrivals[catch] = (i - 1) * 0.12
        end
        Refresh(arrivals)
        if unlocked then
            ns.Say(L("Live Pond: %s er låst op og lagt på lager.", "Live Pond: %s was unlocked and added to storage."):format(unlocked))
            ns.Fire("reward", "decor", prize, nil, id)
        end
        if unlocked or ns.window and ns.window.shownPage == "felt" then Again() end
    end)
end
