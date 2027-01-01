-- Starts everything and decides when the aquarium opens, shrinks or hides.
local addon, ns = ...
local L, W = ns.L, ns.window
local f = CreateFrame("Frame")

---------------------------------------------------------------- sound
-- The game cannot play one sound more quietly, so our own sounds come in three strengths.
local OWN = { click = "klik", feed = "foder", pearl = "perle", buy = "koeb", place = "stil", quack = "rap", tap = "klik" }
local GAME = { goal = { "IG_QUEST_LIST_COMPLETE", "IG_QUEST_LIST_OPEN" }, level = { "UI_EPICLOOT_TOAST", "IG_QUEST_LIST_COMPLETE" },
    record = { "IG_QUEST_LIST_COMPLETE" }, skin = { "UI_EPICLOOT_TOAST", "IG_QUEST_LIST_COMPLETE" }, trophy = { "UI_EPICLOOT_TOAST", "IG_QUEST_LIST_COMPLETE" } }
local FANFARE = { goal = "maal_", level = "niveau_", record = "rekord_", skin = "skin_", trophy = "trofae_" }
local MURLOC = 416 -- the sound kit murlocs use when they see you
local last = {}
ns.On("sound", function(name)
    local o, now = ns.db.opts, GetTime()
    local big = GAME[name]
    if o.volume < 1 or name ~= "murloc" and not big and (not OWN[name] or not o.taps or W.mode == "small") or big and o.fanfare == "off" then return end
    if last[name] and now - last[name] < (name == "murloc" and 2 or 0.08) then return end
    last[name] = now
    if name == "murloc" then PlaySound(MURLOC, "SFX") return end
    if big and o.fanfare == "game" then
        for _, k in ipairs(big) do if SOUNDKIT and SOUNDKIT[k] then PlaySound(SOUNDKIT[k], "SFX"); return end end
        return
    end
    local file = big and FANFARE[name] .. (o.fanfare == "bell" and "k" or "b") or OWN[name]
    PlaySoundFile(ns.MEDIA .. "Lyd\\" .. file .. o.volume .. ".ogg", "SFX")
end)

---------------------------------------------------------------- old catches
local function Sync(tell)
    local n, list = ns.catch.Sync()
    if n > 0 then
        ns.Say(L("%s fangster er hentet fra din log, og %d fisk er flyttet ind.", "%s catches were read from your log and %d fish moved in."):format(ns.Num(n), #list))
        if #list > 3 then print("|cff5cbfe0GillMates|r: " .. L("%s fangster hentet. Skriv /gillmates for at se dine %d fisk.", "%s catches read. Type /gillmates to see your %d fish."):format(ns.Num(n), #ns.db.fish)) end
        -- a first visit with an old log: a little to begin with
        local db = ns.db
        if n >= 20 and not db.gift and db.casts == n then
            db.gift = math.min(200, 60 + math.floor(n / 25))
            db.pearls, db.food = db.pearls + db.gift, math.min(ns.MAX_FOOD, db.food + 20)
            ns.Say(L("Velkommen! For dine gamle fangster får du %d perler. Brug dem i butikken.", "Welcome! Your old catches give you %d pearls. Spend them in the shop."):format(db.gift))
        end
        ns.Fire("fish")
    elseif tell then ns.Say(L("Alt er allerede hentet.", "Everything has already been read.")) end
end
ns.On("sync", function() Sync(true) end)

---------------------------------------------------------------- a present in the Winter Veil days
local function Present()
    local d = date("*t")
    local year = d.month == 12 and d.day >= 15 and d.year or d.month == 1 and d.day <= 2 and d.year - 1
    if not year or ns.db.present == year then return end
    ns.db.present = year
    ns.db.store.jul = (ns.db.store.jul or 0) + 1
    ns.Say(L("Glædelig vinterfest! Et juletræ til akvariet ligger på lageret i butikken.", "Merry Winter Veil! A tree for the aquarium is in storage in the shop."))
end

-- One line in chat the first time each day
local function Daily()
    local db, day = ns.db, date("%Y%m%d")
    if not db.opts.daily or #db.fish == 0 or db.today == day then return end
    db.today = day
    local jobs, text = ns.Jobs(), {}
    for i = 1, 3 do if not jobs[i].done then text[#text + 1] = (ns.JobText(jobs[i])) end end
    if #text == 0 then return end
    print("|cff5cbfe0GillMates|r: " .. L("Perler på bunden: %d. Dagens opgaver: %s.", "Pearls on the sand: %d. Daily jobs: %s."):format(#db.tanks.F.pearls + #db.tanks.S.pearls, table.concat(text, ", ")))
end

---------------------------------------------------------------- fishing, flying and fighting
local rest, hidden, pond, flying, book = nil, nil, nil, nil, nil
ns.On("fishing", function(on)
    rest = nil
    if on then
        -- The first time a line goes in: there is a small window made for this
        if not ns.db.pondOffer and ns.db.casts > 0 and not W.photo and not W.immersive and not W.resting then
            ns.db.pondOffer = 1
            if not ns.pond.IsShown() then
                ns.Toast({ f = { id = 6303, sk = "nat" }, top = L("Et tip til fisketuren", "A tip for the trip"), name = "Live Pond", life = 12, prio = 0, sub = L("Dagens fangster samler sig her", "Today's catches gather here"),
                    hint = L("Klik for at åbne det", "Click to open it"), click = function() if not ns.pond.IsShown() then ns.pond.Toggle() end end })
            end
        end
        if ns.db.opts.fishing and W.IsShown() and W.mode == "big" and not W.Reading() and not W.photo and not W.immersive then W.auto = "fishing"; W.SetMode("small") end
    elseif W.auto == "fishing" then rest = GetTime() + 25 end
end)

local function Tick()
    if not ns.db then return end
    local now = GetTime()
    if rest and now > rest then
        rest = nil
        if W.auto == "fishing" and W.mode == "small" then W.auto = nil; if W.IsShown() then W.SetMode("big") else W.mode = "big" end end
    end
    local taxi = UnitOnTaxi("player")
    if taxi and not flying then
        flying = { shown = W.IsShown() }
        if ns.db.opts.flight and not flying.shown and not InCombatLockdown() then W.Show("big"); flying.opened = true end
    elseif flying and not taxi then
        local opened = flying.opened
        flying = nil
        C_Timer.After(1, function() ns.Landed(GetRealZoneText()) end)
        if opened then C_Timer.After(6, function() if W.mode == "big" and not W.resting and not W.photo and not UnitOnTaxi("player") then W.Hide() end end) end
    end
end

---------------------------------------------------------------- minimap button
local mini
local function MiniPlace()
    local a, r = math.rad(ns.db.opts.minimap), (Minimap:GetWidth() / 2) + 10
    mini:ClearAllPoints()
    mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
local function MiniButton()
    if not Minimap then return end
    if not ns.db.opts.button then if mini then mini:Hide() end return end
    if not mini then
        mini = CreateFrame("Button", "GillMatesMinimapButton", Minimap)
        mini:SetSize(31, 31)
        mini:SetFrameStrata("MEDIUM")
        mini:SetFrameLevel(8)
        mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        mini:RegisterForDrag("LeftButton")
        local back = mini:CreateTexture(nil, "BACKGROUND")
        back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
        back:SetSize(20, 20); back:SetPoint("TOPLEFT", 7, -5)
        local icon = mini:CreateTexture(nil, "ARTWORK")
        icon:SetTexture("Interface\\Icons\\INV_Misc_Fish_02")
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:SetSize(17, 17); icon:SetPoint("TOPLEFT", 7, -6)
        local ring = mini:CreateTexture(nil, "OVERLAY")
        ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        ring:SetSize(53, 53); ring:SetPoint("TOPLEFT")
        mini:SetScript("OnClick", function(_, b)
            if b == "RightButton" then W.auto = nil; if W.IsShown() then W.SetMode(W.mode == "big" and "small" or "big") else W.Show("small") end else W.Toggle() end
        end)
        mini:SetScript("OnDragStart", function() mini:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local s, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
            ns.db.opts.minimap = math.deg(math.atan2(y / s - cy, x / s - cx))
            MiniPlace()
        end) end)
        mini:SetScript("OnDragStop", function() mini:SetScript("OnUpdate", nil) end)
        mini:SetScript("OnEnter", function()
            local d = ns.db
            ns.Tip(mini, "GillMates", L("%d fisk, vand %d %%, %d perler på bunden\nKlik: åbn. Højreklik: lille vindue.", "%d fish, water %d%%, %d pearls on the sand\nClick: open. Right-click: small window."):format(
                ns.CountIn("F") + ns.CountIn("S"), math.min(ns.WaterClean("F"), ns.WaterClean("S")), #d.tanks.F.pearls + #d.tanks.S.pearls))
        end)
        mini:SetScript("OnLeave", function() ns.Tip() end)
    end
    MiniPlace()
    mini:Show()
end
ns.On("minimap", MiniButton)

---------------------------------------------------------------- commands
function GillMates_Toggle() if ns.db then W.Toggle() end end
function GillMates_Pond() if ns.db then ns.pond.Toggle() end end
-- What the two keys in Bindings.xml are called in the game options
local function KeyNames()
    BINDING_HEADER_GILLMATES = "GillMates"
    BINDING_NAME_GILLMATES_TOGGLE = L("Åbn eller luk akvariet", "Open or close the aquarium")
    BINDING_NAME_GILLMATES_POND = L("Åbn eller luk Live Pond", "Open or close Live Pond")
end

---------------------------------------------------------------- a line on the fish in your bags
local function BagText(tip, data)
    if not ns.db or not ns.db.opts.tooltip or tip ~= GameTooltip and tip ~= ItemRefTooltip then return end
    local id = data and data.id
    if issecretvalue and issecretvalue(id) or type(id) ~= "number" or not ns.species[id] then return end
    local n = ns.Caught(id)
    if n == 0 then tip:AddLine("GillMates: " .. L("Ikke fanget endnu", "Not caught yet"), 0.36, 0.80, 0.88) return end
    local goal, p = ns.Goals(id)[ns.LookRank(id) + 1], ns.Points(id)
    tip:AddLine("GillMates: " .. L("%s fanget", "%s caught"):format(ns.Num(n)) .. " · " ..
        (goal and L("artspoint %d/%d", "species points %d/%d"):format(p, goal) or L("Alle tre udseender er dine", "All three looks are yours")), 0.36, 0.80, 0.88)
end

local function Command(text)
    local word, more = (text or ""):match("^%s*(%S*)%s*(.-)%s*$")
    word = word:lower()
    if word == "" then W.Toggle()
    elseif word == "lille" or word == "small" then W.auto = nil; W.Show("small")
    elseif word == "stor" or word == "big" then W.auto = nil; W.Show("big")
    elseif word == "besøg" or word == "besoeg" or word == "visit" then ns.visit.Ask(more ~= "" and more or nil)
    elseif word == "foto" or word == "photo" then W.Show("big"); W.Photo()
    elseif word == "nat" or word == "night" then ns.nightTest = not ns.IsNight(); W.Show()
    elseif word == "vejr" or word == "weather" then W.Show(); ns.weather.Try()
    elseif word == "pause" or word == "screensaver" then W.Rest()
    elseif word == "fordybelse" or word == "immersive" then W.Immerse()
    elseif word == "mega" or word == "megaakvarium" or word == "megaquarium" then ns.mega.Toggle()
    elseif word == "megasprites" then ns.mega.PreviewSprites()
    elseif word == "pond" or word == "livepond" or word == "dam" then ns.pond.Toggle()
    elseif (word == "prøv" or word == "try") and tonumber(more) then W.Show("big"); ns.Eggs.Try(tonumber(more))
    elseif word == "felt" or word == "field" then if more ~= "" then ns.extras.OpenZone(more) else W.OpenTab("felt") end
    elseif word == "bog" or word == "book" then ns.book.Toggle()
    elseif word == "tur" or word == "trip" then W.OpenTab("tur")
    elseif word == "guide" then W.Show("big"); ns.db.opts.panel = true; ns.scene.Select(nil); W.tab = "guide"; ns.Fire("size")
    else
        print("|cff5cbfe0GillMates|r: " .. L("/gillmates åbner og lukker. Du kan også skrive bog, pause, guide, lille, stor, foto, nat eller besøg Navn.", "/gillmates opens and closes. You can also add book, screensaver, guide, small, big, photo, night or visit Name."))
    end
end

---------------------------------------------------------------- events
local E = {}
function E.ADDON_LOADED(name)
    if name ~= addon then return end
    f:UnregisterEvent("ADDON_LOADED")
    -- the addon was called Akvariet until 0.7, and its save came along under that name
    if type(GillMatesDB) ~= "table" then GillMatesDB = type(AkvarietDB) == "table" and AkvarietDB or ns.NewDB() end
    AkvarietDB = nil
    ns.db = ns.Upgrade(GillMatesDB)
    ns.copy.Tidy()
end
function E.PLAYER_LOGIN()
    W.Start()
    ns.catch.Start()
    ns.visit.Start()
    ns.Eggs.Start()
    ns.weather.Start()
    SLASH_GILLMATES1, SLASH_GILLMATES2, SLASH_GILLMATES3, SLASH_GILLMATES4 = "/gillmates", "/gill", "/akvariet", "/aquarium"
    SlashCmdList.GILLMATES = Command
    MiniButton()
    KeyNames()
    if TooltipDataProcessor and Enum and Enum.TooltipDataType then TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, BagText) end
    if ns.ClientLang() ~= "en" then -- the game knows what the fish are called in its own language
        for id in pairs(ns.species) do C_Item.RequestLoadItemDataByID(id) end
        local function Names()
            for id, s in pairs(ns.species) do s.name = C_Item.GetItemNameByID(id) or s.name end
            ns.Fire("fish")
        end
        for _, wait in ipairs({ 2, 8, 30 }) do C_Timer.After(wait, Names) end
    end
    local away = ns.CatchUp(GetServerTime())
    C_Timer.NewTicker(5, function() ns.CatchUp(GetServerTime()); ns.Fire("stats") end)
    C_Timer.NewTicker(0.5, Tick)
    C_Timer.After(4, function() -- other addons have their data ready by now
        Sync()
        local db = ns.db
        if not db.welcomed and #db.fish == 0 and db.casts == 0 then
            db.welcomed = 1
            print("|cff5cbfe0GillMates|r: " .. L("Dit akvarie er klar. Tag ud at fiske, så flytter din første fangst ind. Åbn det med fisken ved minikortet, eller skriv /gillmates.",
                "Your aquarium is ready. Go fishing and your first catch moves in. Open it with the fish by the minimap, or type /gillmates."))
        end
        Present()
        ns.CheckPrizes()
        Daily()
        ns.book.Offer()
        if away > 1 and #ns.db.fish > 0 then
            local n = #ns.db.tanks.F.pearls + #ns.db.tanks.S.pearls
            if n > 0 then ns.Say(L("Mens du var væk, er der kommet %d perler på bunden.", "While you were away, %d pearls have gathered on the sand."):format(n)) end
        end
    end)
end
function E.PLAYER_FLAGS_CHANGED(unit)
    if unit ~= "player" or not ns.db then return end
    local afk = UnitIsAFK("player")
    if issecretvalue and issecretvalue(afk) then return end
    if afk and ns.db.opts.afk then W.Rest(true, "afk")
    elseif not afk and W.resting and W.resting.why == "afk" then W.Rest(false) end
end
function E.PLAYER_REGEN_DISABLED()
    W.DropKeys()
    ns.book.Keys(true)
    if ns.typing then ns.typing:ClearFocus(); ns.typing = nil end -- the search field
    ns.copy.Hide() -- its text field would keep the keyboard
    ns.mega.Close(false)
    if W.resting then W.Rest(false) end
    if W.immersive then W.Immerse(false) end
    if not (ns.db and ns.db.opts.combat) then return end
    W.Fight(true)
    ns.extras.PauseEditor()
    if ns.book.IsShown() then book = true; ns.book.Hide() end
    if ns.pond.IsShown() then pond = true; ns.pond.Close() end
    if W.IsShown() then hidden = true; W.Hide() end
end
function E.PLAYER_REGEN_ENABLED()
    W.Keys()
    ns.book.Keys()
    W.Fight(false)
    if hidden then hidden = nil; W.Show() end
    if pond then pond = nil; if not ns.pond.IsShown() then ns.pond.Toggle() end end
    if book then book = nil; ns.book.Open() end
    ns.extras.ResumeEditor()
end
function E.DISPLAY_SIZE_CHANGED() if ns.db then W.NewScreen() end end
E.UI_SCALE_CHANGED = E.DISPLAY_SIZE_CHANGED
function E.CHAT_MSG_ADDON(...) if ns.db then ns.visit.OnMessage(...) end end
function E.BN_CHAT_MSG_ADDON(prefix, text, how, id)
    if not ns.db or issecretvalue and issecretvalue(id) or type(id) ~= "number" then return end
    ns.visit.OnMessage(prefix, text, how, ("bn:%.0f"):format(id))
end
function E.PLAYER_LOGOUT() if ns.db then ns.sand.Sleep(); ns.db.time = GetServerTime() end end

for name in pairs(E) do f:RegisterEvent(name) end
f:SetScript("OnEvent", function(_, event, ...) E[event](...) end)

-- For other addons: GillMates.AddCatch(itemID, amount, zone, weight)
GillMates = { AddCatch = ns.catch.AddCatch, Toggle = GillMates_Toggle }
