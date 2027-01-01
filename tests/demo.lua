-- A made-up log with many species. Same for all pictures.
dofile("stub.lua")
math.randomseed(SEED or 5)
ns = Load({})
AkvarietDB, GillMatesDB = nil
function Start(rich)
    if rich then
        local ci, zones, i = {}, { "Darkshore", "Stranglethorn Vale", "Loch Modan", "The Barrens", "Feralas", "Winterspring" }, 0
        local ids = {} for id in pairs(ns.species) do ids[#ids + 1] = id end table.sort(ids)
        for _, id in ipairs(ids) do i = i + 1; if i % 3 ~= 0 then local s = ns.species[id]; ci[id] = { [zones[i % 6 + 1]] = { c = 20 + i * 13 % 170, b = s.min + (s.max - s.min) * .6, s = 0 } } end end
        TheFishingLogChar = { caughtIn = ci }
        TheFishingLog = { On = function(_, e, f) TFLON = f end }
        LOADED = "TheFishingLog"
    end
    Event("ADDON_LOADED", "GillMates"); ns.db.opts.lang = LANG or "da"; if not INTRO then ns.db.intro = 0 end Event("PLAYER_LOGIN"); Tick(150)
end
function Go(sec) Tick(math.floor(sec * 30)) end
function Press(name) for _, o in ipairs(objs) do if rawget(o, "Set") and o.text and type(o.text) == "table" and o:IsVisible() and o.text.text:find(name, 1, true) then assert(not o.off, "slukket: " .. name); o.scr.OnClick(o); return end end error("ingen knap " .. name) end
-- Opens the menu behind a button and presses a line in it
function Choose(button, line) Press(button); assert(ns.MenuShown(), "no menu behind " .. button); Press(line); assert(not ns.MenuShown(), "the menu stays open") end
-- Types in the search field of the page
function Type(text) local f = assert(ns.window.list.Field(), "no search field"); assert(f:IsVisible()); f.edit:SetText(text); f.edit.scr.OnTextChanged(f.edit, true) end
function Mouse(x, y) local l, t = rect(ns.scene.water); local z = ns.Size(ns.View()); CX, CY = l + (x - z.x) * ns.scene.k + 1, SH - (t + (y - z.y) * ns.scene.k + 1) end
function Click(x, y) Mouse(x, y); Tick(2); local w = ns.scene.water; w.scr.OnMouseDown(w, "LeftButton"); Tick(1); w.scr.OnMouseUp(w, "LeftButton"); Tick(1) end
