-- A short tour the first time: feed, scrub, gather, meet a fish. Doing the thing moves on by itself.
local _, ns = ...
local L, C, U, W, S = ns.L, ns.COLOR, ns.U, ns.window, ns.scene
local I = {}
ns.Intro = I
local box, planted

local STEPS = {
    { text = function() return L("Velkommen! Her bor de fisk, du selv har fanget i spillet.", "Welcome! This is where the fish you caught in the game live.") end },
    { kind = "feed", fish = true, text = function() return L("Klik i vandet for at fodre fiskene.", "Click the water to feed the fish.") end },
    { kind = "scrub", text = function() return L("Alger gør ruden grøn. Hold musen nede og træk for at skrubbe dem væk.", "Algae turn the glass green. Hold the mouse button and drag to scrub them off.") end,
        ready = function(t) if ns.WaterClean(t) > 95 then for _ = 1, 8 do ns.Grow(t) end end end },
    { kind = "pearl", text = function() return L("Glade fisk laver perler. Før musen hen over perlen på bunden for at tage den.", "Happy fish make pearls. Move the mouse over the pearl on the sand to take it.") end,
        ready = function(t) local p, z = ns.Tank(t).pearls, ns.Size(t); if #p == 0 then p[1] = { x = z.x + math.floor(z.w / 2), y = 120, g = 165 } end end },
    { kind = "look", fish = true, text = function() return L("Klik på en fisk for at se, hvordan den har det.", "Click a fish to see how it is doing.") end },
    { kind = "tap", fish = true, text = function() return L("Højreklik i vandet for at banke på ruden. Hver fisk svarer på sin egen måde.", "Right-click the water to tap the glass. Every fish answers in its own way.") end },
    { kind = "plant", text = function() return L("Du har fået en plante. Pynt gør fiskene gladere, og der er mere i butikken.", "Here is a plant for you. Decorations make the fish happier, and there are more in the shop.") end,
        fits = function(t) return #ns.Tank(t).decor < ns.Size(t).decor and (not ns.db.plantGift or (ns.db.store.tang or 0) > 0) end,
        ready = function(t)
            if not ns.db.plantGift then ns.db.plantGift = 1; ns.GiveDecor("tang") end
            planted = #ns.Tank(t).decor
        end,
        act = { function() return L("Stil planten op", "Place the plant") end, function() ns.PlaceDecor("tang", ns.db.view) end } },
    { text = function() return L("Så er du klar. Tag ud at fiske, så flytter der flere ind. Hele guiden ligger under ?, og der kan du også se introen igen.", "You are ready. Go fishing and more will move in. The full guide is under ?, and you can see this intro again there.") end },
}

local function Fits(s) return (not s.fish or #ns.InTank(ns.db.view) > 0) and (not s.fits or s.fits(ns.db.view)) end

local function ShowPopulatedTank()
    local db = ns.db
    if #ns.InTank(db.view) == 0 then
        local other = db.view == "F" and "S" or "F"
        if #ns.InTank(other) > 0 then db.view = other; return true end
    end
end

function I.Prepare()
    if ns.db.intro == nil and not ns.guest then ShowPopulatedTank() end
end

local function Go(n)
    if ShowPopulatedTank() then ns.Fire("size") end
    while STEPS[n] and not Fits(STEPS[n]) do n = n + 1 end
    ns.db.intro = STEPS[n] and n or 0
    local s = STEPS[n]
    if s and s.ready then s.ready(ns.db.view); S.Draw() end
    I.Draw()
end
function I.Start()
    ns.Fire("select", nil)
    Go(1)
    if #ns.db.fish == 0 then ns.Say(ns.Greeting()) end
end

function I.Draw()
    local n = ns.db.intro or 1
    local s = STEPS[n]
    if not s or #ns.db.fish == 0 or not W.IsShown() or W.mode == "small" or W.photo or W.immersive or ns.guest then if box then box:Hide() end return end
    ns.db.intro = n
    if not box then
        box = CreateFrame("Frame", nil, S.water)
        box:SetFrameLevel(S.water:GetFrameLevel() + 90)
        box:EnableMouse(true)
        box.box = ns.Box(box, C.deep, C.gold, C.woodDark)
        box.text, box.at = ns.Text(box, 14), ns.Text(box, 12, C.soft)
        box.text:SetSpacing(2)
        box.next, box.skip, box.act = ns.Button(box), ns.Button(box), ns.Button(box)
    end
    local w = math.min(ns.Size(ns.View()).w * S.k - U(20), U(440))
    box.text:SetWidth(w - U(24)); box.text:SetText(s.text())
    box.text:ClearAllPoints(); box.text:SetPoint("TOPLEFT", U(12), -U(10))
    local h = ceil(box.text:GetStringHeight())
    box:ClearAllPoints(); box:SetPoint("TOP", S.water, "TOP", 0, -U(8)); box:SetSize(w, h + U(52))
    box.at:SetText(n .. "/" .. #STEPS); box.at:ClearAllPoints(); box.at:SetPoint("TOPLEFT", U(12), -(h + U(23)))
    local a = box.next.Set(n == #STEPS and L("Færdig", "Done") or L("Næste", "Next"), function() Go(n + 1) end, { kind = "main" })
    local b = box.skip.Set(L("Spring over", "Skip"), function() Go(#STEPS + 1) end)
    box.next:ClearAllPoints(); box.next:SetSize(a, U(24)); box.next:SetPoint("TOPRIGHT", -U(12), -(h + U(18)))
    box.skip:ClearAllPoints(); box.skip:SetSize(b, U(24)); box.skip:SetPoint("RIGHT", box.next, "LEFT", -U(6), 0)
    box.skip:SetShown(n < #STEPS)
    box.act:SetShown(s.act ~= nil)
    box.at:SetShown(s.act == nil)
    if s.act then
        local c = box.act.Set(s.act[1](), s.act[2], { kind = "main" })
        box.act:ClearAllPoints(); box.act:SetSize(c, U(24)); box.act:SetPoint("TOPLEFT", U(12), -(h + U(18)))
    end
    box:Show()
end

-- Without fish there is nothing to show, so the tour waits for the first one
ns.On("catch", function() if ns.db.intro ~= 0 and #ns.db.fish > 0 and not (box and box:IsShown()) and W.IsShown() then Go(ns.db.intro or 1) end end)
ns.On("did", function(kind)
    local n = ns.db.intro or 1
    if STEPS[n] and STEPS[n].kind == kind and box and box:IsShown() then ns.Fire("sound", "goal"); Go(n + 1) end
end)
ns.On("decor", function()
    local s = STEPS[ns.db.intro or 1]
    if s and s.kind == "plant" and box and box:IsShown() and #ns.Tank().decor > (planted or 99) then ns.Fire("sound", "goal"); Go(ns.db.intro + 1) end
end)
