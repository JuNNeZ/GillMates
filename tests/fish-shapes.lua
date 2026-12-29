-- The hand-shaped fish: which fish wear them, how the parts lie, and that trophies are larger fish of the species in their name.
local original = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return original("tests/" .. path) end
    return original(path)
end
LANG = "en"
dofile("demo.lua")
local create = CreateFrame
function CreateFrame(kind, name, ...)
    local f = create(kind, name, ...)
    if kind == "EditBox" then function f:ClearFocus() end end
    if name == "GillMatesMegaAquarium" then function f:EnableKeyboard() end end
    return f
end
Start()

local holder = CreateFrame("Frame")
holder:SetSize(400, 400)
holder:SetPoint("TOPLEFT")
local f = ns.NewFish(holder)
local byName = {}
for id, s in pairs(ns.species) do if s.kin == id then byName[s.name] = id end end

local grown, shapes = 0, 0
for id, s in pairs(ns.species) do
    local style = ns.Style(id, "nat")
    assert(style.shape == "n" .. id, s.name)
    -- Every skin and earned look wears the same shape in layers that take its colours
    for _, key in ipairs({ "kob", "koi", "tig", "spo", "stj", 1, 2, 3 }) do
        local skin = type(key) == "number" and ns.Style(id, "nat", key) or ns.Style(id, key)
        assert(ns.Drawing(id, skin) == "c" .. id, s.name)
        for stage = 1, 4 do
            local q, n = ns.Shape("c" .. id, stage), ns.Shape("n" .. id, stage)
            assert(q.split and not q.whole)
            for _, m in ipairs({ "w", "h", "half", "up", "down", "mouth", "len" }) do assert(q[m] == n[m], s.name .. " " .. m) end
            f.dir, f.sx, f.sy, f.step, f.gape, f.gaze, f.lid, f.flap, f.depth, f.folded = stage % 2 * 2 - 1, 1, 1, 1, 1, 1, 0, 2, 0, false
            f:Dress(id, skin, stage, 1)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT")
            for step = 1, 4 do
                f:Animate(step)
                f:Face(step, step, step > 2 and step - 2 or 0, step)
                f:Fold(step > 2)
                local seen = 0
                for _, t in ipairs(f.tex) do
                    if t:IsShown() then
                        seen = seen + 1
                        local x, y, w, h = rect(t)
                        assert(t.file:match("^Farvefisk%d%.tga$") and x >= -1 and y >= -1 and x + w <= q.w + 1 and y + h <= q.h + 1, s.name .. " leaves its frame")
                    end
                end
                assert(seen >= 4, s.name)
            end
            f:Dress(id, skin, stage, 1, { 0.02, 0.09, 0.12 })
            for _, t in ipairs(f.tex) do assert(not t:IsShown() or t.color[3] < 0.13) end
        end
    end
    for stage = 1, 4 do
        local q = ns.Shape(style.shape, stage)
        shapes = shapes + 1
        assert(q.whole and q.half > 0 and q.up > 0 and q.down > 0 and q.half * 2 <= q.w + 2 and q.mouth <= q.w / 2 + 1, s.name .. stage)
        for _, dir in ipairs({ 1, -1 }) do
            f.dir, f.sx, f.sy, f.step, f.gape, f.gaze, f.lid, f.flap, f.depth, f.folded = dir, 1, 1, 1, 1, 1, 0, 2, 0, false
            f:Dress(id, style, stage, 1)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT")
            for step = 1, 4 do f:Animate(step) end
            for v = 1, 4 do f:Face(v, v, v > 2 and v - 2 or 0, v); f:Fold(v > 2) end
            local seen = 0
            for _, t in ipairs(f.tex) do
                if t:IsShown() then
                    seen = seen + 1
                    local x, y, w, h = rect(t)
                    assert(t.file:match("^Nyfisk%d%.tga$") and x >= -1 and y >= -1 and x + w <= q.w + 1 and y + h <= q.h + 1, s.name .. " leaves its frame")
                    assert(t.color[1] == 1 and t.color[2] == 1 and t.color[3] == 1)
                end
            end
            assert(seen >= 2, s.name)
        end
    end
    if s.trophy then
        local kin = s.name:match("Pound (.+)$")
        local parent = ({ Yellowtail = "Spotted Yellowtail", Salmon = "Whitescale Salmon", Catfish = "Bristle Whisker Catfish", ["Mud Snapper"] = "Longjaw Mud Snapper",
            Lobster = "Darkclaw Lobster", Mightfish = "Large Mightfish" })[kin] or kin
        local look = ns.looks[style.shape]
        assert(look.kin == "n" .. assert(byName[parent], parent), s.name .. " wears " .. look.kin)
        assert(ns.Shape(style.shape, 3).len > ns.Shape(look.kin, 4).len, s.name)
        for _, letter in ipairs({ "n", "c" }) do -- a trophy has a drawing of its own, and starts out as a grown fish of its kind
            local own, adult = ns.looks[letter .. id], ns.looks[letter .. byName[parent]]
            assert(ns.Shape(letter .. id, 4) ~= ns.Shape(own.kin, 4) and ns.Shape(letter .. id, 1) == ns.Shape(own.kin, 4) and own.file == adult.file and #own == 1, s.name)
            assert(ns.Shape(letter .. id, 2) == ns.Shape(letter .. id, 4))
        end
        for other, o in pairs(ns.species) do
            if o.trophy and ns.looks["n" .. other].kin == look.kin and o.min > s.min then assert(ns.looks["n" .. other].zoom > look.zoom, o.name) end
        end
        grown = grown + 1
    end
end
assert(grown == 35 and shapes == 83 * 4)

-- Growing is more than getting bigger: longer at every size, and the eye of a young salmon takes up more of it
for id, s in pairs(ns.species) do
    local look = ns.looks["n" .. id]
    if look and not look.kin then
        for stage = 2, 4 do assert(ns.Shape("n" .. id, stage).len > ns.Shape("n" .. id, stage - 1).len, s.name .. stage) end
    end
end
local function Eye(id, stage) local q = ns.Shape("c" .. id, stage); return q.eyes[1][4] / q.len end
assert(Eye(13760, 1) > 1.15 * Eye(13760, 4) and Eye(13916, 4) < Eye(13893, 4))

-- Unknown species stay dark, and a skin after a natural fish gets its own colours and sheet back
f:Dress(6289, ns.Style(6289, "nat"), 4, 1, { 0.02, 0.09, 0.12 })
for _, t in ipairs(f.tex) do if t:IsShown() then assert(t.color[3] < 0.13) end end
f:Dress(6289, ns.Style(6289, "gul"), 4, 1)
assert(not f.tex[3].file:match("^Nyfisk") and f.tex[3].color[1] ~= 1)
assert(ns.Drawing(6289, ns.Style(6289, "jz")) == "junnez", "JuNNeZ keeps its own drawing")

-- The preview shows every species and leaves the collection alone
local command = assert(SlashCmdList.GILLMATES)
command("megasprites")
local frame = assert(GillMatesMegaAquarium)
assert(frame:IsShown() and frame.status:GetText() == "Sprite preview · 42 sample fish")
Tick(120)
assert(#ns.db.fish == 0 and #ns.db.megaWeek == 0 and not next(ns.db.seen))
command("megasprites")
assert(#ns.db.fish == 0 and frame.viewsButton:IsShown())
print("OK: 83 catches wear the new shapes at four sizes, trophies grow from the right species, skins and earned looks colour the same shapes and the preview shows 42 species.")
