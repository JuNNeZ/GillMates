-- The rules of the game. Nothing in this file touches frames, so it can be tested without the game.
local _, ns = ...
local L, Clamp = ns.L, ns.Clamp
local floor, max, min, random, abs = math.floor, math.max, math.min, math.random, math.abs

---------------------------------------------------------------- constants
local COLS, ROWS, CELL = 20, 11, 16
ns.COLS, ns.ROWS, ns.CELL = COLS, ROWS, CELL

ns.RANKS = {
    { "Common", 0.76, 0.83, 0.82 }, { "Uncommon", 0.37, 0.88, 0.48 }, { "Rare", 0.43, 0.71, 1.00 },
    { "Epic", 0.84, 0.61, 1.00 }, { "Legendary", 1.00, 0.64, 0.30 },
}

-- w: width in fish pixels, fish and decor: room, price in pearls, level
ns.SIZES = {
    { da = "Lille", en = "Small", w = 192, fish = 4, decor = 6, price = 0, level = 1 },
    { da = "Mellem", en = "Medium", w = 224, fish = 6, decor = 8, price = 60, level = 2 },
    { da = "Stort", en = "Large", w = 256, fish = 8, decor = 10, price = 350, level = 4 },
    { da = "Meget stort", en = "Very large", w = 288, fish = 11, decor = 13, price = 1000, level = 8 },
    { da = "Kæmpe", en = "Giant", w = 320, fish = 14, decor = 16, price = 2500, level = 12 },
}
for _, s in ipairs(ns.SIZES) do
    s.x, s.h = (320 - s.w) / 2, s.w * 9 / 16
    s.y, s.r = 180 - s.h, s.x + s.w
    s.c0, s.c1, s.r0 = s.x / CELL, s.r / CELL, floor(s.y / CELL)
end

ns.GEAR_CATCHES = { 0, 400, 2000, 5000, 10000 }
ns.GEAR = {
    { key = "filter", da = "Filter", en = "Filter", price = { 80, 240, 650, 1400, 2800 }, value = { [0] = 0, 10, 20, 30, 40, 50 },
        text = function(v) return L("Alger vokser %d %% langsommere", "Algae grow %d%% slower"):format(v) end },
    { key = "magnet", da = "Magnetskraber", en = "Magnet scraper", price = { 90, 280, 750, 1500, 3000 }, value = { [0] = 0, 12, 8, 6, 4, 2 },
        text = function(v) return L("Skraber en femtedel af ruden hver %d. time", "Scrapes a fifth of the glass every %d hours"):format(v) end },
    { key = "snegl", da = "Sneglesalat", en = "Snail salad", price = { 50, 150, 400, 900, 1900 }, value = { [0] = 0, 25, 50, 75, 100, 125 },
        text = function(v) return L("Snegle spiser %d %% hurtigere", "Snails eat %d%% faster"):format(v) end },
    { key = "krebs", da = "Eremitkrebs", en = "Hermit crab", price = { 100, 300, 800, 1600, 3300 }, value = { [0] = 0, 2, 5, 10, 20, 40 },
        text = function(v) return L("Samler op til %d perler i timen", "Gathers up to %d pearls an hour"):format(v) end },
    { key = "fod", da = "Foderautomat", en = "Feeder", price = { 60, 180, 500, 1100, 2200 }, value = { [0] = 0, 50, 60, 70, 75, 80 },
        text = function(v) return L("Holder fiskene mindst %d %% mætte med dit foder", "Keeps fish at least %d%% full with your food"):format(v) end },
    { key = "ur", da = "Vandur", en = "Water clock", price = { 70, 200, 550, 1200, 2500 }, value = { [0] = 12, 16, 20, 24, 36, 48 },
        text = function(v) return L("Akvariet kører op til %d timer uden dig", "The aquarium runs up to %d hours without you"):format(v) end },
}

-- Cabinets: something to save for when the equipment waits for more catches. Colours: wood, light, dark.
ns.WOODS = {
    { key = "eg", da = "Eg", en = "Oak", price = 0, c = { { 0.45, 0.28, 0.16 }, { 0.62, 0.41, 0.23 }, { 0.24, 0.14, 0.09 } } },
    { key = "driv", da = "Drivtømmer", en = "Driftwood", price = 400, c = { { 0.47, 0.45, 0.40 }, { 0.66, 0.64, 0.57 }, { 0.23, 0.22, 0.20 } } },
    { key = "mahogni", da = "Mahogni", en = "Mahogany", price = 1500, c = { { 0.42, 0.13, 0.10 }, { 0.66, 0.26, 0.18 }, { 0.20, 0.06, 0.06 } } },
    { key = "nat", da = "Natalvernes træ", en = "Night elf wood", price = 3000, c = { { 0.30, 0.23, 0.45 }, { 0.54, 0.43, 0.74 }, { 0.14, 0.10, 0.23 } } },
    { key = "is", da = "Isblokke", en = "Blocks of ice", price = 6000, c = { { 0.32, 0.55, 0.68 }, { 0.68, 0.88, 0.96 }, { 0.13, 0.27, 0.37 } } },
    { key = "guld", da = "Goblinguld", en = "Goblin gold", price = 12000, c = { { 0.66, 0.46, 0.13 }, { 0.98, 0.82, 0.38 }, { 0.32, 0.20, 0.06 } } },
}
function ns.Wood()
    for _, w in ipairs(ns.WOODS) do if w.key == ns.db.wood then return w end end
    return ns.WOODS[1]
end
function ns.UseWood(w)
    local db = ns.db
    if not db.woods[w.key] then
        if db.pearls < w.price then return false end
        db.pearls, db.woods[w.key] = db.pearls - w.price, 1
        ns.Fire("sound", "buy")
    end
    db.wood = w.key
    ns.Fire("size")
    return true
end

-- A look that only comes on one day of the year. It is never part of the ordinary dice.
table.insert(ns.skins, { key = "jz", rank = 5, secret = true, da = "JuNNeZ", colors = { { 0.09, 0.26, 0.49 }, { 1.00, 0.93, 0.80 }, { 0.98, 0.72, 0.20 }, { 0.98, 0.72, 0.20 } }, pattern = "plain",
    glow = { 1.00, 0.86, 0.45 }, fx = "star", shape = "junnez" }) -- a drawing of its own: glasses and a moustache
ns.gear, ns.decorBy, ns.themeBy, ns.skinBy = {}, {}, {}, {}
for _, g in ipairs(ns.GEAR) do ns.gear[g.key] = g end
for _, d in ipairs(ns.decor) do ns.decorBy[d.key] = d end
for _, t in ipairs(ns.themes) do ns.themeBy[t.key] = t end
for _, s in ipairs(ns.skins) do ns.skinBy[s.key] = s end

local ALBUM_XP = { 5, 10, 25, 60, 150 }     -- first of a rarity in a species
local PEARL_RATE = { 1, 1.5, 2.2, 3.5, 6 }  -- by rarity
local FREE_POINTS = { 5, 10, 20, 50, 125 }  -- species points when set free
local FREE_PEARLS = { 1, 3, 8, 25, 80 }
ns.FREE_POINTS, ns.FREE_PEARLS = FREE_POINTS, FREE_PEARLS
local LIVE, WEIGHTS, PITY = 0.12, { 55, 28, 12, 4.2, 0.8 }, 40
ns.ODDS = WEIGHTS
-- How many living fish from now an epic or legendary skin comes at the latest
function ns.SureIn() return max(1, PITY + 1 - ns.db.dry) end
local SNAIL_RATE = 7.5                      -- algae steps an hour and snail
ns.THEME_FISH, ns.THEME_DECOR = 3, 2
ns.MAX_FOOD = 200
ns.MAX_SAND = 15 -- pearls on the sand in one aquarium
ns.PEARL_RATE = PEARL_RATE
local RECORD_AFTER = 5 -- earlier catches of a species in one water before beating the weight counts as a record

---------------------------------------------------------------- saved data
local function NewTank(theme)
    local a = {}
    for i = 1, COLS * ROWS do a[i] = 0 end
    return { size = 1, theme = theme, decor = {}, pearls = {}, algae = a, snails = {}, growth = 0 }
end

function ns.NewDB()
    return {
        v = 1, tanks = { F = NewTank("soe"), S = NewTank("lag") }, view = "F", fish = {}, nextFish = 1,
        pearls = 40, food = 20, xp = 0, level = 1, casts = 0, dry = 0, goal = 80,
        album = {}, skins = { nat = 1 }, free = {}, seen = {}, mystery = {}, credit = {}, gear = {}, store = {}, souvenirs = {},
        eggs = { found = {}, duck = 0, wait = { murloc = 60 * random(20, 60), duck = 60 * random(4, 15), old = 60 } },
        ownThemes = { soe = 1, lag = 1 }, prizes = { species = 0, skins = 0 }, themeGoals = {}, flights = 0, time = 0, recent = {}, wood = "eg", woods = { eg = 1 },
        opts = { lang = "auto", zoom = 0, small = 2, volume = 2, fanfare = "soft", taps = true, fishing = true, flight = true, combat = true, minimap = 200, toast = true, daily = true, tooltip = true, calm = false, visits = true, wishes = true, button = true, panel = true, afk = false, glass = 40, weather = true, ticker = true },
    }
end

---------------------------------------------------------------- mystery fish: caught in the game, but newer than this version
-- They borrow a drawing in starry colours and are kept in db.mystery. A version that knows the species takes over with every catch intact.
local NEW_ITEMS = 200000 -- every fish from before Forever has a lower number and is in ns.species already
local FISH_ICONS = { { 133887, 133934 }, { 237300, 237327 }, { 347920, 347920 }, { 348528, 348532 }, { 349117, 349117 }, { 349503, 349504 },
    { 350650, 350650 }, { 350867, 350870 }, { 396545, 396545 }, { 630618, 630619 }, { 630789, 630789 }, { 630935, 630935 }, { 631037, 631038 },
    { 632355, 632356 }, { 632856, 632858 }, { 633440, 633440 }, { 645491, 645491 }, { 645525, 645525 } }
local RECIPE = 9

local function MysteryName(id)
    local name = C_Item.GetItemNameByID(id)
    if name then ns.db.mystery[id] = name end
    ns.species[id].name = name or ns.db.mystery[id] or L("Mystisk fisk", "Mystery fish")
    return name
end

local function AddMystery(id)
    ns.species[id] = { name = ns.db.mystery[id] or L("Mystisk fisk", "Mystery fish"), look = "1467", min = 0.5, max = 4, spec = 5.2, water = "B", way = "nys", own = "star", kin = id,
        mystery = true, colors = { { 0.22, 0.19, 0.42 }, { 0.60, 0.64, 0.90 }, { 0.38, 0.33, 0.66 }, { 0.98, 0.93, 0.66 } } }
end

-- Clams, bottles and boots come up on the same line, so only the fish icons count.
local function IsNewFish(id)
    if id < NEW_ITEMS or not C_Item.GetItemInfoInstant then return false end
    local _, _, _, _, icon, class = C_Item.GetItemInfoInstant(id)
    if type(icon) ~= "number" or class == RECIPE then return false end
    for _, span in ipairs(FISH_ICONS) do if icon >= span[1] and icon <= span[2] then return true end end
    return false
end

-- Asked about something that was really fished up. A new fish becomes a species on the spot.
function ns.Fished(id)
    if not id then return false end
    if ns.species[id] then return true end
    if not ns.db or not IsNewFish(id) then return false end
    ns.db.mystery[id] = false
    AddMystery(id)
    if not MysteryName(id) then
        C_Item.RequestLoadItemDataByID(id)
        for _, wait in ipairs({ 1, 5, 20 }) do C_Timer.After(wait, function() if MysteryName(id) then ns.Fire("fish") end end) end
    end
    return true
end

-- Fill in what an older save lacks. Never removes anything.
function ns.Upgrade(db)
    local fresh = ns.NewDB()
    local function Fill(to, from)
        for k, v in pairs(from) do
            if to[k] == nil then to[k] = v
            elseif type(v) == "table" and type(to[k]) == "table" and (k == "tanks" or k == "opts" or k == "F" or k == "S") then Fill(to[k], v) end
        end
    end
    if db.opts and db.opts.sound == false and not db.opts.volume then db.opts.volume = 0 end -- sound was one switch until 0.3
    if type(db.tanks) ~= "table" then db.tanks = nil end
    for _, t in ipairs({ "F", "S" }) do if db.tanks and type(db.tanks[t]) ~= "table" then db.tanks[t] = nil end end
    Fill(db, fresh)
    -- What this version does not know is put aside in db.lost, never thrown away. It moves back in when a version knows it again.
    for id in pairs(db.mystery) do
        local s = ns.species[id]
        if s and not s.mystery then db.mystery[id] = nil end -- this version has a drawing of its own
    end
    ns.db = db
    for id in pairs(db.mystery) do AddMystery(id) end
    local lost = db.lost or {}
    lost.fish, lost.decor, lost.seen = lost.fish or {}, lost.decor or {}, lost.seen or {}
    local function Sort(list, away, known)
        for i = #away, 1, -1 do if known(away[i]) then list[#list + 1] = table.remove(away, i) end end
        for i = #list, 1, -1 do if not known(list[i]) then away[#away + 1] = table.remove(list, i) end end
    end
    Sort(db.fish, lost.fish, function(f) return ns.species[f.id] ~= nil end)
    local nextFish = max(1, floor(tonumber(db.nextFish) or 1))
    for _, fish in ipairs({ db.fish, lost.fish }) do
        for _, f in ipairs(fish) do
            if type(f.u) == "number" then nextFish = max(nextFish, floor(f.u) + 1) end
        end
    end
    db.nextFish = nextFish
    for _, f in ipairs(db.fish) do
        if not ns.skinBy[f.sk] then f.sk = "nat" end
        if f.look and not ns.LOOKS[f.look] then f.look = nil end
        if f.wear and not ns.skinBy[f.wear] then f.wear = nil end
    end
    for id, e in pairs(lost.seen) do if ns.species[id] then db.seen[id], lost.seen[id] = db.seen[id] or e, nil end end
    for id, e in pairs(db.seen) do if not ns.species[id] then lost.seen[id], db.seen[id] = e, nil end end
    for i = #db.recent, 1, -1 do if not ns.species[db.recent[i].id] then table.remove(db.recent, i) end end
    for t, theme in pairs({ F = "soe", S = "lag" }) do
        local tank = db.tanks[t]
        tank.size = ns.Clamp(floor(tonumber(tank.size) or 1), 1, #ns.SIZES)
        if not ns.themeBy[tank.theme] then tank.theme = theme end
        lost.decor[t] = lost.decor[t] or {}
        Sort(tank.decor, lost.decor[t], function(d) return ns.decorBy[d.k] ~= nil end)
        for _, d in ipairs(tank.decor) do
            d.x, d.y, d.a, d.up = ns.Clamp(tonumber(d.x) or 160, 0, 320), ns.Clamp(tonumber(d.y) or 165, 130, 178), ns.Tilt(d.a), ns.Lift(d.up)
        end
        if not ns.IsBed(tank.bed) then tank.bed = nil end
        if tank.flow ~= nil then tank.flow = ns.Clamp(floor(tonumber(tank.flow) or 1), 1, 6) end
        for i = #tank.snails, 1, -1 do if not ns.art["s_" .. tostring(tank.snails[i].k) .. "1"] then table.remove(tank.snails, i) end end
    end
    db.lost = lost
    return db
end

-- How far a decoration leans, and how much it is held up by something else. Anything odd becomes nothing.
function ns.Tilt(a) a = tonumber(a); return a and a == a and a ~= 0 and max(-24, min(24, floor(a))) or nil end
function ns.Lift(n) n = tonumber(n); return n and n == n and n > 0 and min(60, floor(n)) or nil end
-- The shape of the sand: 160 letters, each a height from -30 to 30
function ns.IsBed(bed) return type(bed) == "string" and #bed == 160 and not bed:find("[^0-l]") end

-- Something for the storage. Souvenirs only count as found in the album after a landing.
function ns.GiveDecor(key, n) ns.db.store[key] = (ns.db.store[key] or 0) + (n or 1) end
function ns.OwnsDecor(key)
    if (ns.db.store[key] or 0) > 0 then return true end
    for _, t in ipairs({ "F", "S" }) do for _, d in ipairs(ns.db.tanks[t].decor) do if d.k == key then return true end end end
    return false
end

---------------------------------------------------------------- small helpers
-- ns.guest is a friend's aquarium on a visit: { name, tank, fish }. It has the key "G" and is never saved.
function ns.View() return ns.guest and "G" or ns.db.view end
function ns.Tank(t)
    if t == "G" then return ns.guest.tank end
    return ns.db.tanks[t or ns.db.view]
end
function ns.Size(t) return ns.SIZES[ns.Tank(t).size] end
function ns.WaterName(t) return t == "F" and L("Ferskvand", "Freshwater") or t == "S" and L("Saltvand", "Saltwater") or L("Begge slags vand", "Both waters") end

function ns.InTank(t)
    if t == "G" then return ns.guest.fish end
    local out = {}
    for _, f in ipairs(ns.db.fish) do if f.tank == t then out[#out + 1] = f end end
    return out
end

function ns.CountIn(t)
    local n = 0
    for _, f in ipairs(ns.db.fish) do if f.tank == t then n = n + 1 end end
    return n
end

function ns.Fits(f, t)
    local w = ns.species[f.id].water
    return w == "B" or w == t
end

function ns.Room(t) return ns.Size(t).fish - ns.CountIn(t) end

function ns.SetFishingTarget(id)
    if id ~= nil and not ns.species[id] then return false end
    ns.db.fishingTarget, ns.db.targetHit = id, nil
    ns.Fire("fishingTarget", id)
    return true
end


-- Longer than a quarter of the tank
function ns.Giant(f, t)
    return ns.Shape and ns.Shape(ns.LookOf(f), ns.Stage(f)).half * 2 > ns.Size(t).w * 0.27 or false
end

function ns.FreeTank(f)
    local first = ns.db.view
    local second = first == "F" and "S" or "F"
    if ns.Fits(f, first) and ns.Room(first) > 0 then return first end
    if ns.Fits(f, second) and ns.Room(second) > 0 then return second end
end

function ns.FishBy(u)
    if ns.guest then for i, f in ipairs(ns.guest.fish) do if f.u == u then return f, i end end return end
    for i, f in ipairs(ns.db.fish) do if f.u == u then return f, i end end
end

function ns.FishName(f) return f.name or ns.species[f.id].name end
-- The species as well, when the fish has a name of its own
function ns.Species(f) return f.name and f.name ~= ns.species[f.id].name and ns.species[f.id].name or nil end
function ns.SkinName(key)
    local s = ns.skinBy[key]
    return s and L(s.da, ns.SKIN_EN[key]) or key
end
function ns.Named(d, en) return L(d.da, (en or ns.EN)[d.key] or d.en or d.da) end

-- English names for what the prototype only had in Danish
ns.SKIN_EN = { nat = "Natural", kob = "Copper", mos = "Moss", kor = "Coral", sky = "Twilight", koi = "Koi", tig = "Tiger", leo = "Leopard",
    zeb = "Zebra", fel = "Fel", fro = "Frost", ark = "Arcane", mag = "Magma", aze = "Azerite", spo = "Ghost", gul = "Cast in gold", jz = "JuNNeZ", stj = "Starry sky" }
ns.EN = { tang = "Seagrass", rod = "Red weed", sten = "Stone arch", koral = "Coral", kiste = "Treasure chest", anker = "Anchor", murloc = "Murloc statue",
    lygte = "Deep sea lantern", kranie = "Dragon skull", vrag = "Shipwreck", slot = "Sunken castle", jul = "Winter Veil tree", s_a = "Signpost", s_b = "Cactus",
    s_c = "Dwarven mug", s_d = "Raptor nest", s_e = "Kodo ribs", s_f = "Jungle palm", s_g = "Ogre totem", s_h = "Icicles", s_i = "Moon lantern", s_j = "Swamp mushrooms",
    drivtoemmer = "Driftwood", flaskeskib = "Ship in a bottle", slange = "Bubble hose", kompas = "Tidal Compass",
    soe = "Forest lake", lag = "Lagoon", vin = "Ice water", sump = "Mangrove", lava = "Volcanic deep", t_f = "Jungle ruins", t_i = "Moonlit coast", t_b = "The oasis",
    t_k = "Under the ice", t_l = "Lakeshire bridge", t_a = "The moat", t_c = "The dam", t_d = "Reed marsh", t_e = "Kodo graveyard", t_g = "Rainforest",
    t_h = "Crystal cave", t_j = "The sunken temple", t_m = "The great roots", t_n = "The lighthouse", t_o = "Pirate cove", t_p = "The haunted lake" }

---------------------------------------------------------------- levels
function ns.NeedXP(level) return 40 * level end

function ns.Gain(n)
    local db = ns.db
    db.xp = db.xp + n
    while db.xp >= ns.NeedXP(db.level) do
        db.xp = db.xp - ns.NeedXP(db.level)
        db.level = db.level + 1
        local extra = ""
        for _, s in ipairs(ns.SIZES) do
            if s.level == db.level then
                extra = L(" Akvarierne kan nu udvides til størrelsen %s.", " The aquariums can now grow to size %s."):format(L(s.da, s.en))
            end
        end
        ns.Say(L("Du er nu akvarieniveau %d.%s", "You reached aquarium level %d.%s"):format(db.level, extra), true)
        ns.Fire("sound", "level")
    end
end

---------------------------------------------------------------- water and algae
local function Cell(x, y) return y * COLS + x + 1 end
ns.Cell = Cell

function ns.WaterClean(t)
    local z, a, sum = ns.Size(t), ns.Tank(t).algae, 0
    for y = z.r0, ROWS - 1 do for x = z.c0, z.c1 - 1 do sum = sum + a[Cell(x, y)] end end
    local cells = (z.c1 - z.c0) * (ROWS - z.r0)
    return floor(100 * (1 - min(1, sum / (cells * 3) * 1.7)) + 0.5)
end

-- Algae start at the edges and near the sand, and spread from where they are.
local function Grow(t)
    local z, a = ns.Size(t), ns.Tank(t).algae
    for _ = 1, 30 do
        local x, y = random(z.c0, z.c1 - 1), random(z.r0, ROWS - 1)
        local i = Cell(x, y)
        local near = (x > z.c0 and a[i - 1] or 0) + (x < z.c1 - 1 and a[i + 1] or 0) + (y > z.r0 and a[i - COLS] or 0) + (y < ROWS - 1 and a[i + COLS] or 0)
        local edge = min(x - z.c0, z.c1 - 1 - x, ROWS - 1 - y)
        if a[i] < 3 and (near > a[i] * 2.2 or random() < 0.012 + (edge < 2 and 0.05 or 0)) then
            a[i] = a[i] + 1
            return i
        end
    end
    for y = ROWS - 1, z.r0, -1 do for x = z.c0, z.c1 - 1 do
        local i = Cell(x, y)
        if a[i] < 3 then a[i] = a[i] + 1; return i end
    end end
end
ns.Grow = Grow

-- Wipe round a point. Gives 1 XP for every third patch.
local wiped = 0
function ns.Wipe(t, px, py, radius)
    local a, hit = ns.Tank(t).algae, 0
    for y = 0, ROWS - 1 do for x = 0, COLS - 1 do
        local dx, dy = x * CELL + 8 - px, y * CELL + 8 - py
        local i = Cell(x, y)
        if a[i] > 0 and dx * dx + dy * dy < radius * radius then
            a[i], hit = 0, hit + 1
        end
    end end
    if hit > 0 then
        wiped = wiped + hit
        while wiped >= 3 do wiped = wiped - 3; ns.Gain(1) end
        ns.Did("scrub", hit)
    end
    return hit
end

---------------------------------------------------------------- behaviour, wishes and mood
ns.WAYS = {
    hule = { "Gemmer sig om dagen og jager om natten.", "Hides by day and hunts at night.", "et vrag, slot, kranie, ribben eller en stenbue", "a wreck, castle, skull, ribs or stone arch" },
    bund = { "Roder i sandet efter mad.", "Digs in the sand for food." },
    klo = { "Vandrer på bunden.", "Walks along the bottom." },
    stime = { "Svømmer i stime med andre småfisk.", "Schools with other small fish.", "mindst tre småfisk i akvariet", "at least three small fish in the aquarium" },
    lur = { "Står stille og skyder så afsted.", "Hangs still, then darts off." },
    jag = { "Krydser rastløst frem og tilbage.", "Cruises restlessly back and forth." },
    revir = { "Vogter et stykke pynt som sit eget.", "Guards a decoration as its own.", "et stykke pynt at vogte", "a decoration to guard" },
    sten = { "Holder sig tæt ved klipper og huler.", "Stays close to rocks and caves.", "et vrag, slot, kranie, ribben eller en stenbue", "a wreck, castle, skull, ribs or stone arch" },
    top = { "Holder sig nær overfladen og snapper efter luft.", "Stays near the surface and gulps air." },
    nys = { "Er nysgerrig og følger din markør.", "Is curious and follows your cursor." },
    plante = { "Svæver mellem planterne.", "Hovers among the plants.", "tang, koral eller palme", "weed, coral or a palm" },
    puls = { "Bevæger sig i stød.", "Moves in pulses." },
    ro = { "Glider roligt gennem vandet.", "Glides calmly through the water." },
    nat = { "Hviler om dagen og vågner om natten.", "Rests by day and wakes at night." },
    fri = { "Svømmer frit omkring.", "Swims about freely." },
}
---------------------------------------------------------------- personality and friends
-- Every fish has one trait. It follows from its number, so it needs no saving and old fish have one too.
ns.TRAITS = {
    { "nysgerrig", "Nysgerrig", "Curious", "Skal se alt på nært hold.", "Has to see everything up close." },
    { "sky", "Sky", "Shy", "Gemmer sig ved bratte bevægelser og bank på ruden.", "Hides from sudden moves and taps on the glass." },
    { "graadig", "Grådig", "Greedy", "Er først ved maden og tigger om mere.", "First to the food, and begs for more." },
    { "doven", "Doven", "Lazy", "Tager den med ro og hviler på bunden.", "Takes it easy and rests on the bottom." },
    { "legesyg", "Legesyg", "Playful", "Svømmer i ringe af bar glæde.", "Swims in circles just for fun." },
    { "modig", "Modig", "Brave", "Svømmer lige op til de største fisk.", "Swims right up to the biggest fish." },
    { "selskabelig", "Selskabelig", "Sociable", "Er helst sammen med andre og får let en ven.", "Likes company and makes friends easily." },
    { "drillesyg", "Drillesyg", "Cheeky", "Sniger sig ind på andre og nipper dem i halen.", "Sneaks up on others and nips their tails." },
}
function ns.Trait(f)
    local n = f.tr or (f.u * 5 + floor(f.u / 8)) % #ns.TRAITS + 1 -- f.tr: told by a friend's aquarium
    return ns.TRAITS[n][1], ns.TRAITS[n], n
end

-- Its best friend, wherever that lives. A friend that was set free is forgotten.
function ns.Pal(f)
    if not f.pal then return nil end
    local g
    local fish = f.tank == "G" and ns.guest and ns.guest.fish or ns.db.fish
    for _, v in ipairs(fish) do if v.u == f.pal then g = v; break end end
    if not g or g.pal ~= f.u then f.pal = nil; return nil end
    return g
end

-- Fish that share an aquarium become friends in time, two and two
local function Befriend(fish, h)
    for _, f in ipairs(fish) do
        if not ns.Pal(f) and random() < h * (ns.Trait(f) == "selskabelig" and 0.5 or 0.15) then
            local best, bs
            for _, g in ipairs(fish) do
                if g ~= f and not ns.Pal(g) then
                    local score = random() * 3 + (g.id == f.id and 1 or 0) + (ns.Way(g) == ns.Way(f) and 1 or 0) + (ns.Trait(g) == ns.Trait(f) and 1 or 0)
                    if not bs or score > bs then best, bs = g, score end
                end
            end
            if best then
                f.pal, best.pal = best.u, f.u
                ns.Say(L("%s og %s er blevet venner.", "%s and %s have become friends."):format(ns.FishName(f), ns.FishName(best)))
                ns.Fire("friends", f, best)
            end
        end
    end
end

local HIDE = { vrag = 1, slot = 1, sten = 1, kranie = 1, s_e = 1 }
local PLANT = { tang = 1, rod = 1, koral = 1, s_f = 1 }

function ns.Way(f) return ns.species[f.id].way end

-- Decorations this behaviour cares about
function ns.Spots(way, t)
    local out = {}
    for _, d in ipairs(ns.Tank(t).decor) do
        if way == "revir" or (way == "plante" and PLANT or HIDE)[d.k] then out[#out + 1] = d end
    end
    return out
end

-- nil: the species has no wish
function ns.WishMet(f, t)
    local way = ns.Way(f)
    if not ns.WAYS[way][3] then return nil end
    t = t or f.tank
    if not t then return false end
    if way == "stime" then
        local n = 0
        for _, g in ipairs(ns.db.fish) do if g.tank == t and ns.Way(g) == "stime" then n = n + 1 end end
        return n > 2
    end
    return #ns.Spots(way, t) > 0
end

function ns.IsNight()
    if ns.nightTest ~= nil then return ns.nightTest end
    local h = GetGameTime and GetGameTime() or 12
    return h >= 20 or h < 6
end

-- The decorations that grant the wish of a fish, those you own first and then the cheapest. nil: decorations do not help.
function ns.WishDecor(f)
    local way = ns.Way(f)
    if not ns.WAYS[way][3] or way == "stime" then return nil end
    local out, set = {}, way == "plante" and PLANT or HIDE
    for _, d in ipairs(ns.decor) do
        if (way == "revir" or set[d.key]) and (not d.souvenir or (ns.db.store[d.key] or 0) > 0) then out[#out + 1] = d end
    end
    table.sort(out, function(a, b)
        local x, y = (ns.db.store[a.key] or 0) > 0, (ns.db.store[b.key] or 0) > 0
        if x ~= y then return x end
        if (a.price or 0) ~= (b.price or 0) then return (a.price or 0) < (b.price or 0) end
        return a.key < b.key
    end)
    for i = #out, 6, -1 do out[i] = nil end
    return out
end

-- Where the mood comes from: { food, water, home, company and hour }, and the most each can give
function ns.MoodParts(f)
    local wish, n = ns.WishMet(f), min(6, #ns.Tank(f.tank).decor) / 6
    local pal, time = ns.Pal(f), ns.species[f.id].time
    return { floor(f.fd * 0.5 + 0.5), floor(ns.WaterClean(f.tank) * 0.3 + 0.5), floor((wish == nil and n * 20 or n * 10 + (wish and 10 or 0)) + 0.5),
        (pal and pal.tank == f.tank and 5 or 0) + (time and (time == "N") == ns.IsNight() and 10 or 0) }, { 50, 30, 20 }
end
-- Hours until the next level at the present mood
function ns.HoursToLevel(f)
    if not f.tank or f.lv > 9 then return end
    return max(0, 10 * f.lv - f.xp) / (12 * max(1, ns.Mood(f)) / 100)
end

function ns.Mood(f, clean)
    if not f.tank then return 60 end
    clean = clean or ns.WaterClean(f.tank)
    local time = ns.species[f.id].time
    local bonus = time and (time == "N") == ns.IsNight() and 10 or 0
    local wish, decor = ns.WishMet(f), min(6, #ns.Tank(f.tank).decor) / 6
    local home = wish == nil and decor * 20 or decor * 10 + (wish and 10 or 0)
    local pal = ns.Pal(f)
    if pal and pal.tank == f.tank then bonus = bonus + 5 end
    return Clamp(floor(f.fd * 0.5 + clean * 0.3 + home + bonus + 0.5), 0, 100)
end

---------------------------------------------------------------- species points and looks
ns.LOOKS = { { "Aftegning", "Markings" }, { "Juvel", "Jewel" }, { "Mester", "Master" } }

function ns.Goals(id)
    local s = ns.species[id]
    if s.trophy or s.bloated then return { 10, 25, 60 } end
    return { 25, 150, 500 }
end

function ns.Caught(id)
    local n = 0
    for _, e in pairs(ns.db.seen[id] or {}) do n = n + e[1] end
    return n
end

function ns.Best(id)
    local b, where = 0, nil
    for z, e in pairs(ns.db.seen[id] or {}) do if e[2] > b then b, where = e[2], z end end
    return b, where
end

function ns.Points(id) return ns.Caught(id) + (ns.db.free[id] or 0) end

function ns.LookRank(id)
    local p, r = ns.Points(id), 0
    for i, g in ipairs(ns.Goals(id)) do if p >= g then r = i end end
    return r
end

local function Mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
ns.Mix = Mix
local WHITE, INK = { 1, 1, 1 }, { 0.031, 0.047, 0.157 }
local function Vivid(c, f)
    local m = (c[1] + c[2] + c[3]) / 3
    return { Clamp(m + (c[1] - m) * f, 0, 1), Clamp(m + (c[2] - m) * f, 0, 1), Clamp(m + (c[3] - m) * f, 0, 1) }
end

-- Colours, pattern and effects of a fish: { back, belly, fin, mark }, always with a line colour in [5]
local styles = {}
-- Kinds that are known by their marking keep it in every skin: bands, red gills, lightning, and spots where the name says so
local KEEP = { clown = true, gill = true, vein = true, bars = true }
local GILL = { 0.91, 0.18, 0.15 } -- red in every skin
local NAMED = { [1467] = true, [4603] = true, [19807] = true }
local SKIN_EFFECT = { fel = "fel", fro = "frost", ark = "arcane", mag = "ember",
    aze = "azerite", spo = "mist", gul = "gold", stj = "star" }

function ns.Style(id, skin, look)
    local key = id .. (look and "m" .. look or skin)
    local st = styles[key]
    if st then return st end
    local s = ns.species[id]
    local c = s.colors
    if look == 1 then
        local alts = {}
        for _, p in ipairs({ "bars", "koi", "clown", "spots" }) do if p ~= s.own then alts[#alts + 1] = p end end
        local dark = c[1][1] + c[1][2] + c[1][3] < 1.3
        st = { rank = 1, pattern = alts[id % 3 + 1], colors = { c[1], c[2], c[3], dark and Mix(c[2], WHITE, 0.15) or Mix(c[1], INK, 0.55) } }
    elseif look == 2 then
        st = { rank = 4, pattern = "vein", effect = "jewel", glow = Mix(Vivid(c[1], 1.6), WHITE, 0.55),
            colors = { Mix(Vivid(c[1], 1.9), INK, 0.25), Mix(Vivid(c[1], 1.7), WHITE, 0.35), Mix(Vivid(c[3], 1.6), WHITE, 0.3), Mix(Vivid(c[1], 1.5), WHITE, 0.7) } }
    elseif look == 3 then
        st = { rank = 5, pattern = s.plain and "scale" or "own", glow = { 1, 0.886, 0.478 }, fx = "shine", effect = "gold",
            colors = { Mix(c[1], INK, 0.3), c[2], { 0.941, 0.737, 0.204 }, { 1, 0.886, 0.478 } } }
    else
        local k = ns.skinBy[skin] or ns.skinBy.nat
        local pattern = k.pattern or s.mystery and "star" or "own"
        if k.pattern == "plain" then pattern = nil end
        st = { rank = k.rank, pattern = pattern, glow = k.glow, fx = k.fx, effect = SKIN_EFFECT[skin], colors = { unpack(k.colors or c) }, colors2 = k.colors2, natural = not k.colors,
            shape = k.shape or k == ns.skinBy.nat and ns.looks["n" .. id] and "n" .. id or nil }
    end
    st.colors[5] = Mix(st.colors[1], INK, 0.62)
    if st.colors2 then st.colors2[5] = Mix(st.colors2[1], INK, 0.62) end
    st.keep = not st.natural and not st.shape and st.pattern ~= "own" and st.pattern ~= s.own and (KEEP[s.own] or NAMED[id] or s.trophy and NAMED[s.kin]) or nil
    st.colors[6] = s.own == "clown" and Mix(st.colors[2], WHITE, 0.45) or s.name:find("Redgill", 1, true) and GILL or st.colors[3]
    if st.colors2 then st.colors2[6] = s.own == "clown" and Mix(st.colors2[2], WHITE, 0.45) or s.name:find("Redgill", 1, true) and GILL or st.colors2[3] end
    styles[key] = st
    return st
end
local NEMO = { rank = 3, pattern = "clown", colors = { { 0.96, 0.42, 0.08 }, { 1.00, 0.68, 0.28 }, { 0.98, 0.50, 0.12 }, { 1, 1, 1 }, { 0.16, 0.08, 0.06 } } }
ns.NEMO = NEMO
-- Which drawing a fish uses
function ns.LookOf(f) return ns.Eggs and ns.Eggs.IsJuNNeZ(f) and not f.look and "junnez" or ns.species[f.id].look end
-- The drawing it wears right now
function ns.FormOf(f) return ns.Drawing(f.id, ns.FishStyle(f)) end
function ns.FishStyle(f, stored)
    if not stored and ns.db and ns.db.opts.naturals then return ns.Style(f.id, "nat") end
    if ns.LookOf(f) == "junnez" then return ns.Style(f.id, "jz") end
    if f.nemo or f.name and f.name:lower() == "nemo" then return NEMO end
    return ns.Style(f.id, f.wear or f.sk, f.look)
end
-- The skin it wears. A fish is born with one (sk) and may be given another that you have found (wear).
function ns.Worn(f) return f.wear or f.sk end
ns.SKIN_PRICE = { 10, 25, 60, 200, 600 }
function ns.SkinPrice(f, key) return key == f.sk and 0 or ns.SKIN_PRICE[ns.skinBy[key].rank] end
function ns.CanDress(f)
    local style = ns.FishStyle(f, true)
    return f.tank ~= "G" and style ~= NEMO and ns.LookOf(f) ~= "junnez"
end
function ns.Dress(f, key)
    local db, skin = ns.db, ns.skinBy[key]
    if not skin or skin.secret or not ns.CanDress(f) or key ~= f.sk and not db.skins[key] or key == ns.Worn(f) and not f.look then return false end
    local price = key == ns.Worn(f) and 0 or ns.SkinPrice(f, key)
    if db.pearls < price then return false end
    db.pearls = db.pearls - price
    f.wear, f.look = key ~= f.sk and key or nil, nil
    ns.Fire("sound", "buy")
    ns.Say(L("%s har fået et nyt skin: %s.", "%s got a new skin: %s."):format(ns.FishName(f), ns.SkinName(key)))
    ns.Fire("fish")
    return true
end
function ns.FishRank(f) return ns.skinBy[f.sk].rank end
local RARITY = { "Almindelig", "Usædvanlig", "Sjælden", "Episk", "Legendarisk" }
function ns.RarityName(r) return L(RARITY[r], ns.RANKS[r][1]) end
-- Sizes 1-4 are 66, 83, 100 and 120 percent. Fish grow with their level, and a grown fish follows its own weight.
function ns.Stage(f)
    if f.st then return f.st elseif f.sp then return 4 elseif f.lv < 3 then return 1 elseif f.lv < 6 then return 2 end
    local s, l = ns.species[f.id], ns.looks[ns.LookOf(f)]
    if not l or not l.weight then return 3 end
    local r = (s.trophy and (s.min + s.max) / 2 or f.w or l.weight) / l.weight
    return r > 1.31 and 4 or s.trophy and r < 0.76 and 2 or 3
end

function ns.Growing(f) local s = ns.Stage(f); return s < 3 and s or nil end -- for pictures: only the young differ

---------------------------------------------------------------- a catch becomes a fish
-- Every catch gets one roll of the dice, decided by species, water and number. The same log always gives the same fish.
local PRIME = 67108859
local function Hash(a, b, c)
    local h = 5381
    local s = a .. "|" .. b .. "|" .. c
    for i = 1, #s do h = (h * 33 + s:byte(i)) % PRIME end
    for i = 1, 4 do h = (h * h + 7919 * i) % PRIME end
    return h / PRIME
end
ns.Hash = Hash

local function Rarity(big, x)
    local w = { unpack(WEIGHTS) }
    if big then w[1], w[2] = 0, 0 end
    if ns.db.dry >= PITY then w[1], w[2], w[3] = 0, 0, 0 end
    local total = 0
    for i = 1, 5 do total = total + w[i] end
    x = x * total
    for i = 1, 5 do
        if x < w[i] then return i end
        x = x - w[i]
    end
    return 5
end

local byRank = { {}, {}, {}, {}, {} }
for _, s in ipairs(ns.skins) do if not s.secret then table.insert(byRank[s.rank], s.key) end end

local function Note(f, quiet)
    local db, r = ns.db, ns.FishRank(f)
    local a = db.album[f.id]
    local first = not a
    if first then a = { 0, 0, 0, 0, 0 }; db.album[f.id] = a end
    a[r] = a[r] + 1
    local fresh = a[r] == 1
    f.newSkin = not db.skins[f.sk] or nil
    db.skins[f.sk] = 1
    if fresh and not quiet then ns.Gain(ALBUM_XP[r]) end
    f.newSpecies, f.newRank = first or nil, fresh or nil
end

local function NewFish(id, sk, w, spec, lv, zone)
    local db = ns.db
    local f = { u = db.nextFish, id = id, sk = sk, w = w > 0 and floor(w * 100 + 0.5) / 100 or nil, sp = spec or nil, lv = lv, z = zone, xp = 0, fd = 80, pa = random() }
    db.nextFish = db.nextFish + 1
    return f
end

ns.CATCH_PEARL = 5
---------------------------------------------------------------- rewards for the collection
-- { how many, pearls }, once each. Trophies and mystery fish are extra and do not count.
ns.PRIZES = {
    species = { { 5, 25 }, { 10, 40 }, { 15, 60 }, { 20, 80 }, { 25, 100 }, { 30, 150 }, { 35, 200 }, { 40, 400 }, { 44, 500 }, { 48, 800 } },
    skins = { { 3, 20 }, { 6, 40 }, { 9, 80 }, { 12, 150 }, { 15, 250 }, { 17, 500 } },
    masters = { { 1, 50 }, { 3, 100 }, { 6, 200 }, { 12, 400 }, { 24, 800 }, { 48, 1500 } }, -- species worn as Master
    animals = { { 3, 60 }, { 6, 200 } },
}
ns.CATCH_GOAL, ns.CATCH_PRIZE = 500, 150 -- every so many catches, for ever
function ns.Collected(kind)
    local n = 0
    if kind == "species" then
        for id in pairs(ns.db.album) do local s = ns.species[id]; if s and not s.trophy and not s.mystery then n = n + 1 end end
    elseif kind == "masters" then
        for id in pairs(ns.db.album) do local s = ns.species[id]; if s and not s.trophy and not s.mystery and ns.LookRank(id) > 2 then n = n + 1 end end
    elseif kind == "animals" then return ns.animals.Count()
    else
        for key in pairs(ns.db.skins) do if ns.skinBy[key] and not ns.skinBy[key].secret then n = n + 1 end end
    end
    return n
end
function ns.NextPrize(kind) return ns.PRIZES[kind][(ns.db.prizes[kind] or 0) + 1] end
function ns.CheckPrizes()
    local db, pearls, more = ns.db, 0, 0 -- more: from the goals beside the collection
    for kind in pairs(ns.PRIZES) do
        local n, prize = ns.Collected(kind), ns.NextPrize(kind)
        while prize and n >= prize[1] do
            if kind == "masters" or kind == "animals" then more = more + prize[2] else pearls = pearls + prize[2] end
            db.prizes[kind] = (db.prizes[kind] or 0) + 1
            prize = ns.NextPrize(kind)
        end
    end
    if pearls + more == 0 then return 0 end
    db.pearls = db.pearls + pearls + more
    if more > 0 then ns.Say(L("Mål nået: %d arter som Mester og %d dyr på besøg. +%d perler.", "Goal reached: %d species as Master and %d visiting animals. +%d pearls."):format(ns.Collected("masters"), ns.Collected("animals"), more), true) end
    if pearls > 0 then ns.Say(L("Din samling: %d arter og %d skins. +%d perler.", "Your collection: %d species and %d skins. +%d pearls."):format(ns.Collected("species"), ns.Collected("skins"), pearls), true) end
    ns.Fire("sound", "goal")
    ns.Fire("stats")
    return pearls + more
end

-- One catch. rec: the heaviest from this water. Returns the living fish, if it became one.
function ns.Today() return date("*t") end
function ns.JunnezDay() local d = ns.Today(); return d.month == 7 and d.day == 23 and d.year end

local function Roll(id, zone, w, spec, rec, quiet, gift)
    local db = ns.db
    local here = db.seen[id]
    if not here then here = {}; db.seen[id] = here end
    local e = here[zone]
    if not e then e = { 0, 0 }; here[zone] = e end
    e[1] = e[1] + 1
    db.casts, db.food = db.casts + 1, min(ns.MAX_FOOD, db.food + 1)
    if not quiet and db.casts % ns.CATCH_GOAL == 0 then
        db.pearls = db.pearls + ns.CATCH_PRIZE
        ns.Say(L("%s fangster! +%d perler.", "%s catches! +%d pearls."):format(ns.Num(db.casts), ns.CATCH_PRIZE), true)
        ns.Fire("sound", "goal")
    end
    local key = id .. "@" .. zone
    local s = ns.species[id]
    -- the first of a trophy like "32 Pound Catfish" looks the way it does in the game. The next ones have the fine skins
    local plain = s.trophy and not gift and not (db.album[id] and db.album[id][1] > 0)
    if not gift and not plain and not rec and db.album[id] and Hash(key, e[1], "l") >= LIVE then return end
    local r = plain and 1 or Rarity(rec and (spec or s.trophy), Hash(key, e[1], "r"))
    db.dry = r > 3 and 0 or db.dry + 1
    local keys = byRank[r]
    -- A new catch starts out young and grows up here. Trophies, specimens and beaten records are big from the first day,
    -- and so are the catches from an old log.
    local lv = (rec or not quiet and (gift or s.trophy)) and 6 or 3
    if not quiet and not gift and not s.trophy and not (rec and (spec or e[2] > 0)) then lv = 1 end
    local f = NewFish(id, gift and "jz" or plain and "nat" or keys[floor(Hash(key, e[1], "s") * #keys) + 1], rec and w or 0, rec and spec, lv, zone)
    Note(f, quiet)
    return f
end

local function Remember(id, zone, n, w, spec, fish)
    local r = ns.db.recent
    table.insert(r, 1, { id = id, z = zone, n = n, w = w > 0 and w or nil, sp = spec or nil, sk = fish and fish.sk or nil })
    while #r > 12 do table.remove(r) end
end

-- A catch made just now. Returns the best living fish or nil.
function ns.Catch(id, n, zone, w, spec)
    if not ns.species[id] or n < 1 then return end
    local db, best = ns.db, nil
    zone, w = zone or "?", w or 0
    local before = ns.LookRank(id)
    local old = db.seen[id] and db.seen[id][zone]
    local record = w > (old and old[2] or 0) + 0.001
    local proven = record and old and old[2] > 0 and (spec or old[1] >= RECORD_AFTER)
    local food = db.food
    for i = 1, n do
        local e = db.seen[id] and db.seen[id][zone]
        local rec = i == 1 and w > 0 and w > (e and e[2] or 0) + 0.001
        local gift = i == 1 and ns.JunnezDay() -- the first catch of the 23rd of July
        if gift and db.eggs.jz == gift then gift = nil end
        -- the first few of a species beat each other all the time: the log keeps the weight, but the fish is an ordinary one
        local counts = rec and (spec or (e and e[1] or 0) >= RECORD_AFTER)
        local f = Roll(id, zone, w, spec, counts, nil, gift)
        if f and rec and not counts then f.w = floor(w * 100 + 0.5) / 100 end
        if gift then f.name, db.eggs.jz = "JuNNeZ", gift; if ns.Eggs then ns.Eggs.Found(1) end end
        if rec then db.seen[id][zone][2] = w end
        if f then
            f.tank = ns.FreeTank(f)
            if f.tank and ns.Giant(f, f.tank) then -- like the old catches: a small tank has room for one giant, a larger one for more
                local giants = 0
                for _, o in ipairs(ns.InTank(f.tank)) do if ns.Giant(o, f.tank) then giants = giants + 1 end end
                if giants >= ns.Tank(f.tank).size then f.tank = nil end
            end
            table.insert(db.fish, f)
            if ns.albumPlus then ns.albumPlus.CaughtFish(f) end
            if not best or ns.FishRank(f) > ns.FishRank(best) then best = f end
        end
    end
    food = db.food - food -- what was really added: none when the food is full
    Remember(id, zone, n, w, spec, best)
    ns.Did("catch", n)
    local today = ns.Jobs()
    today.kinds = today.kinds or {}
    if not today.kinds[id] then today.kinds[id] = true; ns.Did("kinds", 1) end
    ns.MonthCatch(n, zone)
    -- What was special about it, for the card and the sound
    local news = { food = food, record = proven, skin = best and best.newSkin, trophy = ns.species[id].trophy and best and true, species = best and best.newSpecies }
    if best then best.newSkin = nil end
    if db.fishingTarget == id and not db.targetHit then db.targetHit, news.target = true, true end
    -- Every fifth catch brings a pearl along
    db.netted = (db.netted or 0) + n
    news.pearls = floor(db.netted / ns.CATCH_PEARL)
    db.netted, db.pearls = db.netted - news.pearls * ns.CATCH_PEARL, db.pearls + news.pearls
    ns.Fire("catch", id, n, zone, w, best, record, news)
    ns.CheckPrizes()
    local rank = ns.LookRank(id)
    if rank > before then ns.Fire("look", id, rank) end
    ns.CheckThemes()
    return best
end

-- A fair place to begin for someone who has fished for years: levels only, no pearls and no prizes. Level 8 at the most.
local function StartLevel(total)
    local db, species = ns.db, 0
    for _ in pairs(db.album) do species = species + 1 end
    local xp, was = db.xp + min(1120, species * 10 + floor(total / 10)), db.level
    while xp >= ns.NeedXP(db.level) do xp, db.level = xp - ns.NeedXP(db.level), db.level + 1 end
    db.xp = xp
    if db.level > was then ns.Say(L("Dine gamle fangster giver dig akvarieniveau %d.", "Your old catches put you at aquarium level %d."):format(db.level), true) end
end

-- Old catches from a log: rows of { id, zone, count, best weight, specimen weight }. No XP, no pearls.
function ns.Import(rows)
    local db, list, total = ns.db, {}, 0
    local first = db.casts == 0 and #db.fish == 0 and db.level == 1 and db.xp == 0 -- an old log read into a new collection
    local kept = {}
    for _, f in ipairs(db.fish) do local k = f.id .. f.sk; kept[k] = (kept[k] or 0) + 1 end
    for _, r in ipairs(rows) do
        local id, zone, n, best, spec = r[1], r[2] or "?", r[3], r[4] or 0, r[5] or 0
        if ns.species[id] and n > 0 then
            local e = db.seen[id] and db.seen[id][zone]
            local better = best > (e and e[2] or 0) + 0.001
            for i = 1, n do
                total = total + 1
                local rec = better and i == n
                local f = Roll(id, zone, best, rec and spec >= best, rec, true)
                if f then
                    f.newSpecies, f.newRank, f.newSkin = nil, nil, nil
                    local k, rank = f.id .. f.sk, ns.FishRank(f)
                    if (kept[k] or 0) >= 1 and rank < 4 and not f.w then
                        db.free[id] = (db.free[id] or 0) + FREE_POINTS[rank] -- one more of the same kind goes straight to species points
                    else
                        kept[k] = (kept[k] or 0) + 1
                        list[#list + 1] = f
                    end
                end
            end
            if better then db.seen[id][zone][2] = best end
        end
    end
    table.sort(list, function(a, b)
        local x, y = ns.FishRank(a), ns.FishRank(b)
        if x ~= y then return x > y end
        if (a.w or 0) ~= (b.w or 0) then return (a.w or 0) > (b.w or 0) end
        return a.u < b.u
    end)
    -- The finest move in, one of each species, but only one or two giants so the small tank is not packed.
    local here, giants = {}, { F = 0, S = 0 }
    for _, f in ipairs(db.fish) do
        if f.tank then
            here[f.id] = true
            if ns.Giant(f, f.tank) then giants[f.tank] = giants[f.tank] + 1 end
        end
    end
    for _, f in ipairs(list) do table.insert(db.fish, f) end
    for pass = 1, 2 do -- the second time around empty places are filled with whatever is left
        for _, f in ipairs(list) do
            local t = not f.tank and (pass == 2 or not here[f.id]) and ns.FreeTank(f)
            local big = t and ns.Giant(f, t)
            if t and not (big and giants[t] >= ns.Tank(t).size) then
                f.tank, here[f.id] = t, true
                if big then giants[t] = giants[t] + 1 end
            end
        end
    end
    ns.CheckThemes(true)
    if first and total > 0 then StartLevel(total) end
    return total, list
end

---------------------------------------------------------------- moving and setting free
function ns.Move(f, t)
    if t and not ns.Fits(f, t) then return false end
    if t and t ~= f.tank and ns.Room(t) < 1 then
        ns.Say(L("%s er fuldt. Flyt en fisk til reserven, eller udvid akvariet i butikken.", "%s is full. Move a fish to the reserve, or expand the aquarium in the shop."):format(ns.WaterName(t)))
        return false
    end
    f.tank = t
    ns.CheckThemes()
    ns.Fire("fish")
    return true
end

-- Who gives up a place in a full aquarium: the plainest fish that has no name and is no favourite
function ns.SwapFor(t)
    local out
    for _, f in ipairs(ns.InTank(t)) do
        if not f.favorite and not f.name then
            local a, b = ns.FishRank(f), out and ns.FishRank(out)
            if not out or a < b or a == b and (f.w and 1 or 0) < (out.w and 1 or 0) or a == b and not f.w == not out.w and f.lv < out.lv then out = f end
        end
    end
    return out
end
function ns.Swap(f, t)
    if not t or f.tank == t or not ns.Fits(f, t) then return false end
    if ns.Room(t) > 0 then return ns.Move(f, t) end
    local out = ns.SwapFor(t)
    if not out then return false end
    out.tank, f.tank = nil, t
    ns.CheckThemes()
    ns.Fire("fish")
    ns.Say(L("%s er flyttet ind. %s venter i reserven.", "%s moved in. %s is waiting in the reserve."):format(ns.FishName(f), ns.FishName(out)))
    return true
end

local function Keep(f) return f.favorite or f.tank or f.name or f.wear or f.w or f.sp or f.look or ns.FishRank(f) > 2 end

-- Ordinary fish in the pond that you have another of
function ns.Duplicates()
    local groups, out = {}, {}
    for _, f in ipairs(ns.db.fish) do
        local k = f.id .. f.sk
        groups[k] = groups[k] or {}
        table.insert(groups[k], f)
    end
    for _, g in pairs(groups) do
        local loose, held = {}, false
        for _, f in ipairs(g) do if Keep(f) then held = true else loose[#loose + 1] = f end end
        table.sort(loose, function(a, b) if a.lv ~= b.lv then return a.lv > b.lv end return a.u < b.u end)
        for i = held and 1 or 2, #loose do out[#out + 1] = loose[i] end
    end
    return out
end

-- Fish set free can come back for five minutes, for the pearls and points they gave. The last ones come back first.
local freed = {}
local REGRET = 300
function ns.Freed()
    while freed[1] and GetTime() - freed[1].at >= REGRET do table.remove(freed, 1) end
    local last = freed[#freed]
    return last and #last.list or 0, last and last.pearls or 0
end
function ns.UndoFree()
    if ns.Freed() == 0 then return false end
    local db, last = ns.db, freed[#freed]
    if db.pearls < last.pearls then
        ns.Say(L("Det koster %d perler at fortryde, og du har brugt dem.", "Undoing this costs %d pearls, and you have spent them."):format(last.pearls))
        return false
    end
    table.remove(freed)
    db.pearls = db.pearls - last.pearls
    for _, f in ipairs(last.list) do
        local left = (db.free[f.id] or 0) - FREE_POINTS[ns.FishRank(f)]
        db.free[f.id] = left > 0 and left or nil
        if f.tank and ns.Room(f.tank) < 1 then f.tank = nil end
        table.insert(db.fish, f)
    end
    ns.Say(#last.list == 1 and L("%s er tilbage.", "%s is back."):format(ns.FishName(last.list[1])) or L("%d fisk er tilbage.", "%d fish are back."):format(#last.list))
    ns.CheckThemes()
    ns.Fire("fish")
    return true
end

function ns.SetFree(wanted)
    local db, gone, points, pearls, before, list = ns.db, {}, 0, 0, {}, {}
    for _, f in ipairs(wanted) do if not f.favorite then list[#list + 1] = f end end -- a favourite is never set free
    if #list == 0 then return end
    for _, f in ipairs(list) do before[f.id] = before[f.id] or ns.LookRank(f.id) end
    for _, f in ipairs(list) do
        local r = ns.FishRank(f)
        gone[f.u] = true
        db.free[f.id] = (db.free[f.id] or 0) + FREE_POINTS[r]
        points, pearls = points + FREE_POINTS[r], pearls + FREE_PEARLS[r]
    end
    for i = #db.fish, 1, -1 do if gone[db.fish[i].u] then table.remove(db.fish, i) end end
    db.pearls = db.pearls + pearls
    freed[#freed + 1] = { list = list, pearls = pearls, at = GetTime() }
    ns.Say(#list == 1 and L("%s blev sat fri. +%d artspoint og +%d perler.", "%s was set free. +%d species points and +%d pearls."):format(ns.FishName(list[1]), points, pearls)
        or L("%d fisk blev sat fri. +%d artspoint og +%d perler.", "%d fish were set free. +%d species points and +%d pearls."):format(#list, points, pearls))
    for id, r in pairs(before) do
        local now = ns.LookRank(id)
        if now > r then ns.Fire("look", id, now) end
    end
    ns.Fire("fish")
end

---------------------------------------------------------------- themes
function ns.ThemeFish(theme, t)
    local n = 0
    for _, f in ipairs(ns.db.fish) do if f.tank == t and ns.Zone(f.z) == theme.zone then n = n + 1 end end
    return n
end

function ns.ThemeDecor(theme, t)
    local n, has = 0, {}
    for _, d in ipairs(ns.Tank(t).decor) do has[d.k] = true end
    for _, k in ipairs(theme.decor) do if has[k] then n = n + 1 end end
    return n, has
end

function ns.ActiveTheme(t)
    local th = ns.themeBy[ns.Tank(t).theme]
    if th and th.zone and ns.ThemeFish(th, t) >= ns.THEME_FISH and ns.ThemeDecor(th, t) >= ns.THEME_DECOR then return th end
end

function ns.NewSnail(kind) return random(500) == 1 and "guld" or kind end -- one in 500 is made of gold and eats like five
function ns.CheckThemes(quiet)
    local db = ns.db
    for _, t in ipairs({ "F", "S" }) do
        for _, th in ipairs(ns.themes) do
            if th.zone and (db.themeGoals[th.key] or 0) < 2 and ns.ThemeFish(th, t) >= ns.THEME_FISH then
                if not db.themeGoals[th.key] then
                    db.themeGoals[th.key], db.ownThemes[th.key] = 1, 1
                    ns.Say(L("Mål nået: tre fisk fra %s. Baggrunden %s er din.", "Goal reached: three fish from %s. The background %s is yours."):format(ns.Places(th.zone), ns.Named(th)), true)
                    ns.Fire("sound", "goal")
                    if not quiet then ns.Fire("reward", "theme", th.key, t) end
                end
                if ns.ThemeDecor(th, t) >= ns.THEME_DECOR then
                    db.themeGoals[th.key] = 2
                    local z = ns.Size(t)
                    table.insert(ns.Tank(t).snails, { k = ns.NewSnail(th.id), x = random() < 0.5 and z.x + 14 or z.r - 14, y = 150 })
                    ns.Gain(15)
                    ns.Say(L("Mål nået: %s er indrettet. En snegl er flyttet ind (%s).", "Goal reached: %s is furnished. A snail moved in (%s)."):format(ns.Named(th), ns.WaterName(t)), true)
                    ns.Fire("sound", "goal")
                    ns.Fire("decor")
                end
            end
        end
    end
end

-- The nearest goals: the theme that lacks the least and the species closest to a new look.
-- Returns { theme, tank, step = "gather", "decor" or nil, have, need } and { id, look, have, need }.
function ns.NextGoals()
    local db, have, best, look = ns.db, { F = {}, S = {} }, nil, nil
    for _, f in ipairs(db.fish) do
        local z = ns.Zone(f.z)
        for t, n in pairs(have) do if z and ns.Fits(f, t) then n[z] = (n[z] or 0) + 1 end end
    end
    for _, th in ipairs(ns.themes) do
        if th.zone and (db.themeGoals[th.key] or 0) < 2 then
            for _, t in ipairs({ "F", "S" }) do
                local n, inside, g = have[t][th.zone] or 0, ns.ThemeFish(th, t), nil
                if n >= ns.THEME_FISH and inside >= ns.THEME_FISH then g = { theme = th, tank = t, step = "decor", have = (ns.ThemeDecor(th, t)), need = ns.THEME_DECOR, score = 3 }
                elseif n >= ns.THEME_FISH then g = { theme = th, tank = t, step = "gather", have = n, need = ns.THEME_FISH, score = 2 }
                elseif n > 0 then g = { theme = th, tank = t, have = n, need = ns.THEME_FISH, score = n / ns.THEME_FISH } end
                if g and (not best or g.score > best.score) then best = g end
            end
        end
    end
    for id in pairs(db.album) do
        local r, p = ns.LookRank(id), ns.Points(id)
        local need = ns.Goals(id)[r + 1]
        if need and (not look or p / need > look.have / look.need or p / need == look.have / look.need and id < look.id) then look = { id = id, look = r + 1, have = p, need = need } end
    end
    return best, look
end

-- Put the best fish from one water into the tank: one of each species first
function ns.FillTheme(theme, t)
    local mine, seen, pick = {}, {}, {}
    for _, f in ipairs(ns.db.fish) do if ns.Zone(f.z) == theme.zone and ns.Fits(f, t) then mine[#mine + 1] = f end end
    table.sort(mine, function(a, b)
        local x, y = ns.FishRank(a), ns.FishRank(b)
        if x ~= y then return x > y end
        if (a.w or 0) ~= (b.w or 0) then return (a.w or 0) > (b.w or 0) end
        return a.u < b.u
    end)
    local room, n = ns.Size(t).fish, 0
    for pass = 1, 2 do
        for _, f in ipairs(mine) do
            if n < room and not pick[f.u] and (pass == 2 or not seen[f.id]) then pick[f.u], seen[f.id], n = true, true, n + 1 end
        end
    end
    -- the others stay as long as there is room
    local left = room - n
    for _, f in ipairs(ns.db.fish) do
        if pick[f.u] then f.tank = t
        elseif f.tank == t then
            if left > 0 then left = left - 1 else f.tank = nil end
        end
    end
    ns.CheckThemes()
    ns.Fire("fish")
    return n
end

---------------------------------------------------------------- shop
function ns.GearLevel(key) return ns.db.gear[key] or 0 end
function ns.GearValue(key) return ns.gear[key].value[ns.GearLevel(key)] end
function ns.GearSum()
    local n = 0
    for _, g in ipairs(ns.GEAR) do n = n + ns.GearLevel(g.key) end
    return n
end

-- Food for snails is no use before there is a snail
function ns.GearIdle(key) return key == "snegl" and ns.GearLevel(key) == 0 and #ns.db.tanks.F.snails + #ns.db.tanks.S.snails == 0 end
function ns.BuyGear(key)
    local db, g, l = ns.db, ns.gear[key], ns.GearLevel(key)
    if ns.GearIdle(key) or l > 4 or db.casts < ns.GEAR_CATCHES[l + 1] or db.pearls < g.price[l + 1] then return false end
    db.pearls = db.pearls - g.price[l + 1]
    db.gear[key] = l + 1
    ns.Say(ns.GearSum() == 30 and L("Alt udstyr er bygget. Akvariet passer nu sig selv.", "All equipment is built. The aquarium now looks after itself.")
        or L("%s er nu på trin %d. %s.", "%s is now step %d. %s."):format(L(g.da, g.en), l + 1, g.text(ns.GearValue(key))))
    ns.Fire("sound", "buy")
    ns.Fire("gear")
    return true
end

function ns.Expand(t)
    local db, tank = ns.db, ns.Tank(t)
    local z = ns.SIZES[tank.size + 1]
    if not z or db.level < z.level or db.pearls < z.price then return false end
    db.pearls, tank.size = db.pearls - z.price, tank.size + 1
    ns.Say(L("%s er nu størrelsen %s med plads til %d fisk.", "%s is now size %s with room for %d fish."):format(ns.WaterName(t), L(z.da, z.en), z.fish))
    ns.Fire("sound", "level")
    ns.Fire("size", t)
    return true
end

function ns.PlaceDecor(key, t)
    local db, tank, d, z = ns.db, ns.Tank(t), ns.decorBy[key], ns.Size(t)
    if #tank.decor >= z.decor then
        ns.Say(L("Der er kun plads til %d stykker pynt her. Et større akvarie har plads til mere.", "There is only room for %d decorations here. A larger aquarium holds more."):format(z.decor))
        return false
    end
    if (db.store[key] or 0) > 0 then
        if t == db.view and ns.sand then ns.sand.Remember() end -- a purchase cannot be undone, but a piece from storage can go back
        db.store[key] = db.store[key] > 1 and db.store[key] - 1 or nil
    elseif d.souvenir or db.level < d.level or db.pearls < d.price then return false
    else db.pearls = db.pearls - d.price end
    table.insert(tank.decor, { k = key, x = random(z.x + 30, z.r - 30), y = random(158, 173) })
    ns.CheckThemes()
    ns.Fire("sound", "place")
    ns.Fire("decor", true)
    return #tank.decor
end

function ns.StoreDecor(t, i)
    local tank, db = ns.Tank(t), ns.db
    local d = table.remove(tank.decor, i)
    if not d then return end
    db.store[d.k] = (db.store[d.k] or 0) + 1
    ns.Fire("decor", true)
end

function ns.UseTheme(key, t)
    local db, th = ns.db, ns.themeBy[key]
    if not db.ownThemes[key] then
        if th.zone or db.level < th.level or db.pearls < th.price then return false end
        db.pearls = db.pearls - th.price
        db.ownThemes[key] = 1
        ns.Fire("sound", "buy")
    end
    ns.Tank(t).theme = key
    ns.Fire("size", t)
    return true
end

function ns.TakePearl(t, i)
    local p = table.remove(ns.Tank(t).pearls, i)
    if p then ns.db.pearls = ns.db.pearls + 1; ns.Did("pearl", 1) end
    return p
end

---------------------------------------------------------------- three small jobs a day
local JOBS = {
    { "catch", 12, "Fang %d fisk", "Catch %d fish" }, { "feed", 12, "Få fiskene til at spise %d foderpiller", "Let the fish eat %d pellets" },
    { "scrub", 15, "Skrub %d alger af ruden", "Scrub %d patches of algae" }, { "pearl", 6, "Saml %d perler", "Gather %d pearls" },
    { "look", 5, "Kig til %d af dine fisk", "Look in on %d of your fish" },
    { "dig", 2, "Tryk på Flyt pynt, og grav %d ting fri af sandet", "Press Arrange and dig %d things out of the sand" }, { "kinds", 3, "Fang %d forskellige arter", "Catch %d different species" },
}
ns.JOBS = JOBS
ns.JOB_PEARLS, ns.JOB_BONUS = 8, 12

-- The goal that can be reached with what the player has now, or nothing when the job cannot be done at all.
-- Catching and digging always can, so there are always three jobs to draw from.
local function Doable(kind, goal)
    local db = ns.db
    if kind == "kinds" then
        local n = 0
        for _ in pairs(db.album) do n = n + 1 end
        return min(goal, n < 3 and 2 or 3)
    elseif kind == "feed" then -- a fish eats about two pellets before it is full
        local n = ns.CountIn("F") + ns.CountIn("S")
        return n > 0 and min(goal, n * 2) or nil
    elseif kind == "scrub" then
        local n = 0
        for _, t in ipairs({ "F", "S" }) do for _, v in ipairs(db.tanks[t].algae) do if v > 0 then n = n + 1 end end end
        return n >= 5 and min(goal, n) or nil
    elseif kind == "pearl" then -- those on the sand, and what the fish can make in a little while
        local n = #db.tanks.F.pearls + #db.tanks.S.pearls
        for _, f in ipairs(db.fish) do if f.tank then n = n + PEARL_RATE[ns.FishRank(f)] * 1.5 end end
        return n >= 2 and min(goal, floor(n)) or nil
    elseif kind == "look" then
        return #db.fish > 0 and min(goal, #db.fish) or nil
    end
    return goal
end

function ns.Jobs()
    local db, day = ns.db, date("%Y%m%d")
    if not db.jobs or db.jobs.day ~= day then
        local order = {}
        for i = 1, #JOBS do order[i] = i end
        table.sort(order, function(a, b) return Hash(day, a, "j") < Hash(day, b, "j") end)
        db.jobs = { day = day }
        local i = 0
        for _, j in ipairs(order) do
            local goal = i < 3 and Doable(JOBS[j][1], JOBS[j][2])
            if goal then
                i = i + 1
                db.jobs[i] = { k = JOBS[j][1], j = j, n = 0, goal = goal ~= JOBS[j][2] and goal or nil }
            end
        end
    end
    return db.jobs
end

function ns.JobText(job)
    local j = JOBS[job.j]
    local goal = job.goal or j[2] -- jobs from an older save have the fixed goal
    return L(j[3], j[4]):format(goal), min(job.n, goal), goal
end

function ns.Did(kind, n, what) -- what: the fish looked at, so each counts once
    ns.Fire("did", kind)
    local db, jobs, all = ns.db, ns.Jobs(), true
    for i = 1, 3 do
        local job = jobs[i]
        local goal = job.goal or JOBS[job.j][2]
        local again = what and job.seen and job.seen[what]
        if job.k == kind and not job.done and not again then
            if what then job.seen = job.seen or {}; job.seen[what] = true end
            job.n = job.n + n
            if job.n >= goal then
                job.done = true
                db.pearls = db.pearls + ns.JOB_PEARLS
                ns.Gain(10)
                ns.Say(L("Dagens opgave klaret: %s. +%d perler.", "Daily job done: %s. +%d pearls."):format(ns.JobText(job), ns.JOB_PEARLS), true)
                ns.Fire("sound", "goal")
            end
            ns.Fire("jobs")
        end
        all = all and job.done
    end
    if all and not jobs.bonus then
        jobs.bonus = true
        db.pearls, db.food = db.pearls + ns.JOB_BONUS, min(ns.MAX_FOOD, db.food + 20)
        ns.Say(L("Alle dagens opgaver er klaret. +%d perler og 20 foder ekstra.", "All daily jobs done. +%d pearls and 20 extra food."):format(ns.JOB_BONUS), true)
    end
end

---------------------------------------------------------------- the water of the month
-- One of the waters you have fished in before, so everyone can get there
ns.MONTH_CATCH, ns.MONTH_PEARLS = 25, 30
function ns.Month()
    local db, key = ns.db, date("%Y%m")
    local m = db.month
    if m and m.key == key and ns.themeBy[m.k] then return m end
    local been, list = {}, {}
    for _, zones in pairs(db.seen) do for zone in pairs(zones) do been[ns.Zone(zone)] = true end end
    for _, th in ipairs(ns.themes) do if th.zone and been[th.zone] then list[#list + 1] = th.key end end
    if #list == 0 then return nil end
    local at = floor(Hash(key, "water", "month") * #list) + 1
    if m and list[at] == m.k then at = at % #list + 1 end -- not the same water twice in a row
    db.month = { key = key, k = list[at], n = 0 }
    return db.month
end
function ns.MonthCatch(n, zone)
    local db, m = ns.db, ns.Month()
    if not m or m.done or ns.Zone(zone) ~= ns.themeBy[m.k].zone then return end
    m.n = m.n + n
    if m.n < ns.MONTH_CATCH then return end
    m.n, m.done = ns.MONTH_CATCH, true
    db.pearls = db.pearls + ns.MONTH_PEARLS
    ns.Gain(20)
    ns.Say(L("Månedens farvand er klaret: %s. +%d perler.", "Water of the month done: %s. +%d pearls."):format(ns.Named(ns.themeBy[m.k]), ns.MONTH_PEARLS), true)
    ns.Fire("sound", "goal")
end

---------------------------------------------------------------- landing after a flight
function ns.Landed(zone)
    local db, found = ns.db, nil
    local water = ns.Zone(zone)
    for _, d in ipairs(ns.decor) do if d.souvenir == water then found = d end end
    if found and not db.souvenirs[found.key] and (random() < 0.5 or db.flights >= 2) then
        db.flights = 0
        db.souvenirs[found.key] = 1
        ns.GiveDecor(found.key)
        ns.Gain(20)
        ns.Say(L("Du fandt en souvenir i %s: %s. Den ligger på lageret i butikken.", "You found a souvenir in %s: %s. It is in storage in the shop."):format(zone, ns.Named(found)))
        ns.Fire("sound", "goal")
        ns.Fire("decor")
        return found
    end
    if found and not db.souvenirs[found.key] then db.flights = db.flights + 1 end
    db.pearls = db.pearls + 3
    ns.Say(L("Du er landet og fandt 3 perler til akvariet.", "You landed and found 3 pearls for the aquarium."))
    ns.Fire("stats")
end

---------------------------------------------------------------- time
-- A snail eats the spot it set out for
function ns.Nibble(tank, s)
    local i = s.eat
    s.eat = nil
    if i and (tank.algae[i] or 0) > 0 then tank.algae[i] = tank.algae[i] - 1 end
end

local function Snails(t, h)
    local tank = ns.Tank(t)
    if #tank.snails == 0 then return end
    local eaters = 0
    for _, s in ipairs(tank.snails) do eaters = eaters + (s.k == "guld" and 5 or 1) end
    tank.eat = (tank.eat or 0) + SNAIL_RATE * h * eaters * (1 + ns.GearValue("snegl") / 100)
    while tank.eat >= 1 do
        tank.eat = tank.eat - 1
        if ns.WaterClean(t) >= ns.db.goal then tank.eat = 0; return end
        tank.turn = (tank.turn or 0) % #tank.snails + 1
        local s, best, bd = tank.snails[tank.turn], nil, nil
        ns.Nibble(tank, s)
        for i, v in ipairs(tank.algae) do
            if v > 0 then
                local x, y = (i - 1) % COLS * CELL + 8, floor((i - 1) / COLS) * CELL + 8
                local d = (x - s.x) ^ 2 + (y - s.y) ^ 2
                if not bd or d < bd then best, bd, s.tx, s.ty = i, d, x, y end
            end
        end
        if not best then return end
        s.eat = best
        if not (ns.Crawling and ns.Crawling(t)) then ns.Nibble(tank, s) end
    end
end

local function Machines(t, h, fish)
    local db, tank, z = ns.db, ns.Tank(t), ns.Size(t)
    if ns.GearLevel("magnet") > 0 then
        tank.scrape = (tank.scrape or 0) + h
        if tank.scrape >= ns.GearValue("magnet") then
            tank.scrape = 0
            if ns.WaterClean(t) < 97 then
                tank.band = ((tank.band or -1) + 1) % 5
                local n = z.c1 - z.c0
                for x = 0, n - 1 do
                    if floor(x * 5 / n) == tank.band then
                        for y = 0, ROWS - 1 do tank.algae[Cell(z.c0 + x, y)] = 0 end
                    end
                end
                ns.Fire("scrape", t, tank.band)
            end
        end
    end
    if ns.GearLevel("fod") > 0 and #fish > 0 then
        for _ = 1, 20 do
            local low = fish[1]
            for _, f in ipairs(fish) do if f.fd < low.fd then low = f end end
            if low.fd >= ns.GearValue("fod") or db.food < 1 then break end
            db.food = db.food - 1
            for _ = 1, 5 do
                low = fish[1]
                for _, f in ipairs(fish) do if f.fd < low.fd then low = f end end
                low.fd = min(100, low.fd + 14)
            end
            ns.Fire("feeder", t)
        end
    end
    if ns.GearLevel("krebs") > 0 then
        local speed = ns.GearValue("krebs") -- it can always take a quarter of an hour's work at a time
        tank.crab = min(max(3, speed / 4), (tank.crab or 0) + speed * h)
        while tank.crab >= 1 and #tank.pearls > 0 do
            tank.crab = tank.crab - 1
            table.remove(tank.pearls, 1)
            db.pearls = db.pearls + 1
            ns.Did("pearl", 1)
            ns.Fire("crab", t)
        end
    end
end

local function StepTank(t, h)
    local db, tank, z = ns.db, ns.Tank(t), ns.Size(t)
    local clean, bonus, fish = ns.WaterClean(t), ns.ActiveTheme(t) and 1.25 or 1, ns.InTank(t)
    for _, f in ipairs(fish) do
        local m = ns.Mood(f, clean) / 100
        f.fd = max(min(f.fd, 35), f.fd - 12.5 * h)
        f.pa = min(3, f.pa + PEARL_RATE[ns.FishRank(f)] * m * h * 0.9 * bonus)
        if f.lv < 10 then
            f.xp = f.xp + 12 * m * h
            while f.lv < 10 and f.xp >= 10 * f.lv do
                f.xp, f.lv = f.xp - 10 * f.lv, f.lv + 1
                if f.lv == 3 or f.lv == 6 then ns.Fire("grown", f) end
            end
        end
        if f.pa >= 1 and #tank.pearls < ns.MAX_SAND then
            f.pa = f.pa - 1
            local x, y = random(z.x + 20, z.r - 20), 120
            if ns.Where then local fx, fy = ns.Where(f); if fx then x, y = Clamp(fx, z.x + 8, z.r - 8), fy end end
            table.insert(tank.pearls, { x = floor(x), y = floor(y), g = random(156, 173) })
            ns.Fire("pearl", t)
        end
    end
    Befriend(fish, h)
    tank.growth = tank.growth + 13.75 * (z.c1 - z.c0) * (ROWS - z.r0) / (COLS * ROWS) * h * min(2, 0.3 + #fish / 6) * (1 - ns.GearValue("filter") / 100)
    if clean < 50 then tank.growth = 0 end
    while tank.growth >= 1 do tank.growth = tank.growth - 1; Grow(t) end
    Snails(t, h)
    Machines(t, h, fish)
    -- Told once when the sand fills up, and again only after most of them have been gathered
    if #tank.pearls >= ns.MAX_SAND then
        if not tank.full then
            tank.full = true
            ns.Say(L("%s: sandet er fuldt med %d perler. Saml dem, så fiskene kan lave flere.", "%s: the sand is full with %d pearls. Gather them so the fish can make more."):format(ns.WaterName(t), ns.MAX_SAND))
        end
    elseif #tank.pearls < ns.MAX_SAND / 2 then tank.full = nil end
end

-- h hours pass
function ns.Pass(h)
    while h > 0 do
        local d = min(0.25, h)
        StepTank("F", d)
        StepTank("S", d)
        h = h - d
    end
end

-- Catch up after time away. Returns the hours that counted.
function ns.CatchUp(now)
    local db = ns.db
    local away = db.time > 0 and (now - db.time) / 3600 or 0
    db.time = now
    away = min(ns.GearValue("ur"), away)
    if away > 0 then ns.Pass(away) end
    return max(0, away)
end
