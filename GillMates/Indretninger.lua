-- Per-tank snapshots. Saving and previewing a layout never spends pearls or moves decorations.
local _, ns = ...
local L = ns.L
local floor, min, max = math.floor, math.min, math.max
local MAX_LAYOUTS = 6
local MAX_NAME = 24
local M = {}
ns.layouts = M

local function TankKey(t) return t == "F" or t == "S" end

local function State(t)
    if not TankKey(t) then return end
    if type(ns.db.layouts) ~= "table" then ns.db.layouts = {} end
    local sets = ns.db.layouts
    if type(sets[t]) ~= "table" then sets[t] = { slots = {} } end
    local state = sets[t]
    if type(state.slots) ~= "table" then state.slots = {} end
    return state
end

local function ValidSlot(slot)
    return type(slot) == "number" and slot == floor(slot) and slot >= 1 and slot <= MAX_LAYOUTS
end

local function CopyDecor(decor, limit)
    if type(decor) ~= "table" or #decor > limit then return end
    local out = {}
    for i, d in ipairs(decor) do
        if type(d) ~= "table" or not ns.decorBy[d.k] then return end
        local x, y = tonumber(d.x), tonumber(d.y)
        if not x or not y or x ~= x or y ~= y then return end
        out[i] = { k = d.k, x = ns.Clamp(floor(x), 0, 320), y = ns.Clamp(floor(y), 130, 178), f = d.f and true or nil, o = (d.o == "f" or d.o == "r" or d.o == "l") and d.o or nil,
            a = ns.Tilt(d.a), up = ns.Lift(d.up), v = d.v and 1 or nil }
    end
    return out
end

local function Get(t, slot)
    local state = State(t)
    if not state or not ValidSlot(slot) then return end
    local layout = state.slots[slot]
    if type(layout) ~= "table" or not ns.themeBy[layout.theme] or not ns.SIZES[layout.size] then return end
    local decor = CopyDecor(layout.decor, ns.SIZES[layout.size].decor)
    if not decor then return end
    -- bed: the shape of the sand, "" when it was smooth. Layouts from before 1.15 have none, and leave the sand alone.
    return { theme = layout.theme, size = layout.size, decor = decor, name = type(layout.name) == "string" and layout.name or nil,
        bed = ns.IsBed(layout.bed) and layout.bed or layout.bed == "" and "" or nil, flow = tonumber(layout.flow) }
end

function M.Name(layout, slot)
    return (layout.name or L("Indretning %d", "Layout %d"):format(slot)) .. " · " .. ns.Named(ns.themeBy[layout.theme])
end

function M.Rename(t, slot, name)
    if ns.guest or not Get(t, slot) then return false end
    ns.db.layouts[t].slots[slot].name = name and name ~= "" and name:sub(1, MAX_NAME * 4) or nil
    return true
end

function M.Save(t, slot)
    local state = State(t)
    if ns.guest or not state or not ValidSlot(slot) or state.slots[slot] then return false end
    local tank = ns.Tank(t)
    if ns.sand then ns.sand.Keep() end
    local decor = CopyDecor(tank.decor, ns.Size(t).decor)
    if not decor then return false end
    state.slots[slot] = { theme = tank.theme, size = tank.size, decor = decor, bed = tank.bed or "", flow = tank.flow }
    return true
end

local function Inventory(t, layout)
    if not ns.db.ownThemes[layout.theme] or #layout.decor > ns.Size(t).decor then return end
    local reserve = {}
    for key, n in pairs(ns.db.store) do reserve[key] = n end
    for _, d in ipairs(ns.Tank(t).decor) do reserve[d.k] = (reserve[d.k] or 0) + 1 end
    for _, d in ipairs(layout.decor) do
        if (reserve[d.k] or 0) < 1 then return end
        reserve[d.k] = reserve[d.k] - 1
        if reserve[d.k] == 0 then reserve[d.k] = nil end
    end
    return reserve
end

function M.Apply(t, slot)
    if ns.guest then return false end
    local layout = Get(t, slot)
    if not layout then return false end
    local reserve = Inventory(t, layout)
    if not reserve then return false end
    local tank = ns.Tank(t)
    if t == ns.db.view then ns.sand.Remember(layout) end
    ns.db.store, tank.decor, tank.theme = reserve, layout.decor, layout.theme
    if layout.bed then
        tank.bed, tank.flow = layout.bed ~= "" and layout.bed or nil, layout.flow
        ns.sand.Reload(tank)
    end
    ns.scene.edit, ns.scene.chosen = false, nil
    ns.CheckThemes()
    ns.Fire("size", t)
    ns.Fire("decor")
    return true
end

function M.Delete(t, slot)
    local state = State(t)
    if ns.guest or not state or not ValidSlot(slot) or not state.slots[slot] then return false end
    state.slots[slot] = nil
    if state.shared == slot then state.shared = nil end
    return true
end

function M.ToggleShared(t, slot)
    local state = State(t)
    if ns.guest or not state or not Get(t, slot) then return false end
    if state.shared == slot then state.shared = nil else state.shared = slot end
    return true
end

-- Sharing is opt-in. The selected display changes only what is sent to guests.
function M.ForVisit(t)
    local state = State(t)
    local slot = state and state.shared
    local layout = Get(t, slot)
    if layout and Inventory(t, layout) then return layout, M.Name(layout, slot) end
end

local confirm, seen = {}, {}

function M.Rows(t)
    local state = State(t)
    if ns.guest or not state then return {} end
    local rows = { { head = L("Gemte indretninger", "Saved layouts") } }
    local actions, empty = {}, nil
    for slot = 1, MAX_LAYOUTS do if not state.slots[slot] then empty = slot; break end end
    if empty then actions[#actions + 1] = { L("Gem nuværende", "Save current"), function()
        if M.Save(t, empty) then
            seen[t], confirm[t] = empty, nil
            ns.Fire("page")
        end
    end } end
    if t == ns.db.view and ns.sand.LayoutUsed() then
        actions[#actions + 1] = { L("Fortryd", "Undo"), function() ns.sand.Undo(); ns.Fire("page") end,
            { kind = "main", tip = L("Ét skridt tilbage: pynt, sand og lager", "One step back: decorations, sand and storage") } }
    end
    actions[#actions + 1] = { ns.db.opts.visitNames and L("Skjul navne og venner", "Hide names and friends") or L("Del navne og venner", "Share names and friends"),
        function()
            ns.db.opts.visitNames = not ns.db.opts.visitNames or nil
            ns.Fire("page")
        end, { lit = ns.db.opts.visitNames } }
    rows[#rows + 1] = { text = L("Gem tema, sand og pynt, som det står nu. Vælg en forhåndsvisning, før du bruger en indretning.", "Save the theme, the sand and the decorations as they are now. Preview a layout before using it."), buttons = actions }
    for i = 1, MAX_LAYOUTS do
        local slot = i
        local layout = Get(t, slot)
        if layout then
            local preview = seen[t] == slot
            local available = Inventory(t, layout) ~= nil
            local details = L("%d stykker pynt", "%d decorations"):format(#layout.decor)
            if state.shared == slot then details = details .. " · " .. L("Delt med gæster", "Shared with guests") end
            if not available then details = details .. "\n" .. L("Kræver ledig pynt, et oplåst tema eller et større akvarie.", "Requires available decorations, an unlocked theme or a larger tank.") end
            rows[#rows + 1] = { bag = layout.theme, title = M.Name(layout, slot), sub = details, buttons = {
                { preview and L("Luk visning", "Close preview") or L("Se indretning", "Preview layout"), function()
                    seen[t] = not preview and slot or nil; confirm[t] = nil; ns.Fire("page")
                end, { lit = preview } },
                ns.MenuButton("···", function() return {
                { state.shared == slot and L("Stop deling", "Stop sharing") or L("Del med gæster", "Share with guests"), function()
                    if M.ToggleShared(t, slot) then ns.Fire("page") end
                end, { off = state.shared ~= slot and not available } },
                { L("Navn", "Name"), function()
                    ns.window.Ask(L("Hvad skal indretningen hedde?", "What is this layout called?"), layout.name or "", MAX_NAME, function(name)
                        M.Rename(t, slot, name); ns.Fire("page")
                    end)
                end },
                { L("Slet", "Delete"), function() confirm[t] = slot; ns.Fire("page") end },
                } end, { more = false }),
            } }
            if confirm[t] == slot then
                rows[#rows + 1] = { text = L("Slet %s?", "Delete %s?"):format(M.Name(layout, slot)), color = ns.COLOR.text, buttons = {
                    { L("Slet nu", "Delete now"), function() M.Delete(t, slot); confirm[t], seen[t] = nil, nil; ns.Fire("page") end, { kind = "danger" } },
                    { L("Fortryd", "Cancel"), function() confirm[t] = nil; ns.Fire("page") end } } }
            end
            if preview then
                rows[#rows + 1] = { hero = true, bag = layout.theme, layout = layout, title = L("Forhåndsvisning", "Preview"),
                    sub = L("Din nuværende indretning ændres først, når du trykker Brug.", "Your current layout changes when you select Use.") }
                rows[#rows + 1] = { text = "", buttons = { { L("Brug", "Use"), function()
                    if M.Apply(t, slot) then ns.Say(L("Indretningen er lagt ind.", "The layout is now in use.")); ns.Fire("page") end
                end, { lit = available, off = not available } } } }
            end
        end
    end
    return rows
end

function M.ClearPreview(p)
    if not p.layoutProps then return end
    for _, tex in pairs(p.layoutProps) do tex:Hide() end
    p.bag:ClearAllPoints()
    p.bag:SetAllPoints(p)
end

function M.DrawPreview(p, layout, w, h)
    p.layoutProps = p.layoutProps or {}
    local z = ns.SIZES[layout.size]
    local scale = min(w / z.w, h / z.h)
    local x0, y0 = (w - z.w * scale) / 2, (h - z.h * scale) / 2
    p.bag:ClearAllPoints()
    p.bag:SetSize(z.w * scale, z.h * scale)
    p.bag:SetPoint("CENTER", p, "CENTER")
    p.bag:SetTexCoord(z.x / 512, z.r / 512, z.y / 256, (z.y + z.h) / 256)
    for i, d in ipairs(layout.decor) do
        local spec = ns.decorBy[d.k]
        local key = spec.plant and "p_" .. d.k .. (i % 3 == 2 and "Lav" or "") or "d_" .. d.k
        local atlas = ns.art[key]
        if atlas then
            local tex = p.layoutProps[i]
            if not tex then tex = ns.Tex(p, "Ting.tga", "ARTWORK", 2); p.layoutProps[i] = tex end
            ns.SetArt(tex, key)
            if d.f then tex:SetTexCoord((atlas[1] + atlas[3]) / 512, atlas[1] / 512, atlas[2] / 512, (atlas[2] + atlas[4]) / 512) end
            tex:SetSize(max(1, floor(atlas[3] * scale + 0.5)), max(1, floor(atlas[4] * scale + 0.5)))
            tex:ClearAllPoints()
            tex:SetPoint("BOTTOM", p, "TOPLEFT", floor(x0 + (d.x - z.x) * scale + 0.5), -floor(y0 + (d.y - z.y) * scale + 0.5))
            tex:Show()
        end
    end
end

