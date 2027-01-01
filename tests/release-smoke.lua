local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then
        return originalDofile("tests/" .. path)
    end
    return originalDofile(path)
end
INTRO, LANG = true, arg[1] or "en"
SW, SH = tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
dofile("demo.lua")

local originalCreate = CreateFrame
function CreateFrame(kind, name, ...)
    local object = originalCreate(kind, name, ...)
    if kind == "EditBox" then function object:ClearFocus() end end
    if name == "GillMatesWindow" or name == "GillMatesMegaAquarium" then
        function object:EnableKeyboard(enabled) self.keyboard = enabled end
    end
    return object
end

Start()
local db, window = ns.db, ns.window
local command = assert(SlashCmdList.GILLMATES)
assert(#db.fish == 0 and not window.IsShown())
command("")
assert(window.IsShown() and db.view == "F")
command("")
assert(not window.IsShown())

local saltFish = 6358
assert(GillMates.AddCatch(saltFish, 1, "Darkshore", 4))
assert(ns.Caught(saltFish) == 1 and #db.fish == 1 and db.fish[1].tank == "S")
command("")
assert(db.view == "S", "First fish is in the saltwater tank but the window opened on freshwater.")
local function TextVisible(text)
    for _, object in ipairs(objs) do
        if type(object.text) == "string" and object.text:find(text, 1, true) and object:IsVisible() then
            return true
        end
    end
end
assert(TextVisible(ns.L("Her bor de fisk", "This is where the fish")))
Press(ns.L("Næste", "Next"))
assert(db.intro == 2 and TextVisible(ns.L("Klik i vandet", "Click the water")))
Press(ns.L("Spring over", "Skip"))
assert(db.intro == 0)
assert(window.OpenTab("kalender"))
assert(TextVisible(ns.L("Fangstkalender", "Catch calendar")) and TextVisible(ns.L("1 fanget", "1 caught")))

command("fordybelse")
assert(window.immersive and GillMatesWindow.keyboard)
GillMatesWindow.scr.OnKeyDown(GillMatesWindow, "ESCAPE")
assert(not window.immersive and window.IsShown() and not GillMatesWindow.keyboard)
Choose(ns.L("Vis som", "View as"), ns.L("Megaakvarium", "Megaquarium"))
local mega = assert(GillMatesMegaAquarium)
assert(mega:IsShown() and mega.keyboard and not window.IsShown())
local tank
for _, object in ipairs(objs) do
    if object.parent == mega.viewport and object.scr.OnUpdate and object.scr.OnClick then tank = object end
end
assert(tank)
local function Up(name)
    for i = 1, 60 do
        local key, value = debug.getupvalue(tank.scr.OnUpdate, i)
        if key == name then return value end
    end
    error(name)
end
local originalFish = db.fish[1]
local seen = db.seen
seen[6291] = { Loch = { 600, 0 } }
seen[6308] = { Loch = { 8, 0 } }
for _, limit in ipairs({ 100, 250, 500 }) do
    ns.mega.Population(true, 100, limit)
    local fish, swimmers = Up("individuals"), Up("swimmers")
    assert(#fish == limit and swimmers[limit].sprite:IsShown())
    local initialX, initialY = swimmers[limit].x, swimmers[limit].y
    for _ = 1, 60 do tank.scr.OnUpdate(tank, 0.1) end
    assert(swimmers[limit].x ~= initialX or swimmers[limit].y ~= initialY)
    for i = 1, #fish do
        local q = swimmers[i]
        assert(q.x >= q.rx and q.x <= Up("width") - q.rx and q.y >= q.ry and q.y <= Up("bottom") - q.ry)
    end
end
mega.scr.OnKeyDown(mega, "ESCAPE")
assert(not mega:IsShown() and not mega.keyboard and window.IsShown())
assert(#db.fish == 1 and db.fish[1] == originalFish and db.seen == seen)
db.opts.lang = LANG == "da" and "en" or "da"
ns.Fire("size")
command("mega")
assert(mega.speciesButton.text:GetText() == ns.L("Artsoversigt", "Species overview"),
    "Megaquarium kept labels from the previous language after reopening.")
Press(ns.L("Visning og ugeblik", "View and weekly views"))
local function ButtonNamed(text)
    for _, object in ipairs(mega.controls.kids) do
        if object.IsShown and object:IsShown() and type(object.text) == "table" and object.text.text == text then
            return object
        end
    end
end
local apply = assert(ButtonNamed(ns.L("Anvend", "Apply")))
assert(mega.controls.cap:GetLeft() + mega.controls.cap:GetWidth() < apply:GetLeft(),
    "The fish cap field overlaps Apply.")
print(("OK: %s %dx%d, fresh profile, first saltwater catch, tour, calendar, immersive return, 100/250/500 fish, locale switch and controls layout.")
    :format(LANG, SW, SH))
