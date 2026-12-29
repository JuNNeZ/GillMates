-- Weather in the tank: rain, snow, sandstorms and mist, seen from below the surface.
-- The game tells what the weather is. If it ever cannot, every kind of land has weather of its own that changes every other hour.
local _, ns = ...
local K, S = ns.scene.kit, ns.scene
local min, max, floor, random, sin = math.min, math.max, math.floor, math.random, math.sin
local V = { kind = "clear", power = 0, sun = 1, deep = 0, pace = 1 }
ns.weather = V

local KINDS = { [0] = "clear", "rain", "snow", "sand", "mist" } -- the game's own numbers (Enum.WeatherType)
-- tint of the water with its strength, and how much sunlight is lost
local LOOK = {
    rain = { 0.10, 0.17, 0.25, 0.30, 0.75 }, snow = { 0.78, 0.90, 1.00, 0.14, 0.35 },
    sand = { 0.80, 0.55, 0.22, 0.30, 0.70 }, mist = { 0.62, 0.70, 0.68, 0.24, 0.65 },
}
-- map id = kind and how often. Only used when the game does not answer.
local LAND = {
    [1416] = { "snow", 0.4 }, [1426] = { "snow", 0.5 }, [1452] = { "snow", 0.6 },
    [1446] = { "sand", 0.35 }, [1451] = { "sand", 0.4 }, [1441] = { "sand", 0.2 }, [1418] = { "sand", 0.25 }, [1413] = { "rain", 0.1 }, [1411] = { "rain", 0.05 },
    [1422] = { "mist", 0.5 }, [1423] = { "mist", 0.5 }, [1448] = { "mist", 0.4 }, [1430] = { "mist", 0.5 }, [1431] = { "rain", 0.4 },
    [1434] = { "rain", 0.45 }, [1444] = { "rain", 0.45 }, [1449] = { "rain", 0.35 }, [1435] = { "rain", 0.45 }, [1445] = { "rain", 0.45 }, [1437] = { "rain", 0.45 },
    [1443] = { "clear", 0 }, [1419] = { "clear", 0 }, [1427] = { "clear", 0 }, [1428] = { "clear", 0 },
}

local try -- { kind, until }: shown on command
local function FromGame()
    if not (C_Weather and C_Weather.GetCurrentWeather) then return end
    local ok, info = pcall(C_Weather.GetCurrentWeather)
    if not ok or type(info) ~= "table" then return end
    local kind, power = info.type, info.intensity
    if issecretvalue and (issecretvalue(kind) or issecretvalue(power)) or type(kind) ~= "number" or type(power) ~= "number" then return end
    kind = KINDS[kind] or "clear"
    if kind == "clear" or not (power > 0) then return "clear", 0 end
    return kind, ns.Clamp(power, 0.25, 1)
end
local function FromLand()
    if IsInInstance and IsInInstance() then return "clear", 0 end
    local _, id = ns.Zone(GetRealZoneText and GetRealZoneText() or "?")
    if not id then return "clear", 0 end
    local l = LAND[id] or { "rain", 0.25 }
    local slot = floor(GetServerTime() / 7200)
    if ns.Hash(id, slot, "vejr") >= l[2] then return "clear", 0 end
    return l[1], 0.35 + 0.65 * ns.Hash(id, slot, "styrke")
end

local PACE = { snow = 0.65, mist = 0.8, sand = 0.85 } -- cold and thick water makes everyone slower
local goal, strength, wait, told = "clear", 0, 0, nil
function V.Read()
    if not ns.db.opts.weather then goal, strength = "clear", 0; return end
    if try and GetTime() < try[2] then goal, strength = try[1], 1; return end
    try = nil
    goal, strength = FromGame()
    if not goal then goal, strength = FromLand() end
end
-- Looks at each kind for a minute, to see what they are like
function V.Try()
    local nr = 0
    for i, k in ipairs(KINDS) do if try and try[1] == k then nr = i end end
    try = KINDS[nr + 1] and { KINDS[nr + 1], GetTime() + 60 } or nil
    V.Read()
end

---------------------------------------------------------------- what falls
local drops, tint, flash = {}, nil, nil
local owed, thunder, glow = 0, 20, 0
local RATE = { rain = 70, snow = 14, sand = 18, mist = 0 }
local function Free()
    for _, d in ipairs(drops) do if d.left <= 0 then return d end end
    if #drops < 48 then
        local d = ns.Art(K.lay.top, "prik", "ARTWORK", 2)
        d.left = 0
        drops[#drops + 1] = d
        return d
    end
end
local function Fall(kind, view)
    local d = Free()
    if not d then return end
    d.kind, d.x, d.y, d.t = kind, view.x + random() * view.w, view.y + 3, 0
    d.seed = random() * 6
    ns.SetArt(d, kind == "rain" and "vejr_regn" or kind == "snow" and "vejr_sne" or "vejr_sand")
    if kind == "rain" then d.left = 0.45; d:SetVertexColor(0.88, 0.97, 1)
    elseif kind == "snow" then d.left, d.size = 3 + random() * 2, random() < 0.4 and 2 or 1; d:SetVertexColor(1, 1, 1)
    else d.left, d.size = 3.5 + random() * 2, 1; d:SetVertexColor(1, 0.86, 0.52) end
    d.full = d.left
    d:Show()
end
local function Move(d, dt)
    d.left, d.t = d.left - dt, d.t + dt
    if d.left <= 0 then d:Hide() return end
    if d.kind == "rain" then
        if d.t < 0.12 then -- the drop goes through the surface
            K.Fit(d, 2, 5); K.Put(d, d.x, d.y + floor(d.t * 50)); d:SetAlpha(0.67)
        else -- and leaves a ring that widens
            if d.art ~= "vejr_ring" then ns.SetArt(d, "vejr_ring") end
            local w = 3 + 2 * floor((d.t - 0.12) * 14)
            K.Fit(d, w, 2); K.Put(d, d.x - (w - 1) / 2, d.y); d:SetAlpha(0.72 * d.left / 0.33)
        end
        return
    end
    d.y = d.y + dt * (d.kind == "snow" and 5 or 15)
    local size = d.kind == "snow" and d.size + 1 or 2
    K.Fit(d, size, size)
    K.Put(d, d.x + sin(d.t * 1.3 + d.seed) * (d.kind == "snow" and 4 or 2) + (d.kind == "sand" and d.t * 5 or 0), d.y)
    d:SetAlpha(0.85 * min(1, d.left / d.full * 1.6))
end

local function PhotoWeather()
    local options = ns.window and ns.window.photoOptions
    return not options or options.weather ~= false
end

function V.RefreshPhoto()
    local visible = PhotoWeather()
    if tint then tint:SetShown(visible and LOOK[V.kind] ~= nil and V.power > 0) end
    if flash then flash:SetShown(visible and not ns.db.opts.calm and glow > 0) end
    for _, d in ipairs(drops) do d:SetShown(visible and d.left > 0) end
end

function V.Update(dt)
    local visible, calm = PhotoWeather(), ns.db.opts.calm
    wait = wait - dt
    if wait <= 0 then wait = 3; V.Read() end
    -- one kind fades away before the next one comes
    if V.kind ~= goal then
        V.power = max(0, V.power - dt * 0.35)
        if V.power == 0 then V.kind = goal end
    elseif V.power < strength then V.power = min(strength, V.power + dt * 0.2)
    elseif V.power > strength then V.power = max(strength, V.power - dt * 0.2) end
    local p, look = V.power, LOOK[V.kind]
    local view = K.view()
    V.pace = 1 - (1 - (PACE[V.kind] or 1)) * p
    if p < 0.05 then told = nil elseif look and p > 0.25 and told ~= V.kind then told = V.kind; S.WeatherTurn(V.kind) end
    V.sun = look and 1 - look[5] * p or 1
    V.deep = (V.kind == "rain" or V.kind == "sand") and view.h * 0.13 * max(0, p - 0.3) / 0.7 or 0
    if look and not tint then
        tint = K.lay.night:CreateTexture(nil, "BACKGROUND"); tint:SetAllPoints(); tint:SetColorTexture(1, 1, 1, 1)
        flash = K.lay.night:CreateTexture(nil, "ARTWORK", nil, 3); flash:SetAllPoints(); flash:SetColorTexture(0.85, 0.92, 1, 1); flash:Hide()
    end
    if tint then
        tint:SetShown(visible and look ~= nil and p > 0)
        if look then
            tint:SetVertexColor(look[1], look[2], look[3])
            tint:SetAlpha(look[4] * p * S.glass * (V.kind == "mist" and 0.85 + 0.15 * sin(K.clock() * 0.4) or 1))
        end
    end
    if visible and look and p > 0.05 then
        owed = min(4, owed + dt * RATE[V.kind] * p * view.w / 320 * (calm and 0.40 or 1))
        while owed >= 1 do
            owed = owed - 1
            Fall(V.kind, view)
            if V.kind == "rain" and random() < 0.12 then K.Part(view.x + random() * view.w, view.y + 12 + random() * 6, 0, -9, 0.9, nil, true) end
        end
    end
    for _, d in ipairs(drops) do
        if d.left > 0 then
            Move(d, dt)
            d:SetShown(visible and d.left > 0)
        end
    end
    -- lightning far away: one soft glow, never a flicker, and never when the world shows through
    if flash then
        if visible and not calm and V.kind == "rain" and p > 0.7 and S.glass == 1 then
            thunder = thunder - dt
            if thunder <= 0 then thunder, glow = 25 + random() * 45, 1; S.Startle() end
        end
        glow = max(0, glow - dt * 1.4)
        flash:SetShown(visible and not calm and glow > 0)
        flash:SetAlpha(0.16 * glow)
    end
end

function V.Start()
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "WEATHER_CHANGED")
    f:SetScript("OnEvent", function() wait = 0 end)
end
