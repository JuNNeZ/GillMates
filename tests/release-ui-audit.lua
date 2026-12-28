local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then
        return originalDofile("tests/" .. path)
    end
    return originalDofile(path)
end
LANG = arg[1] or "en"
dofile("demo.lua")
local originalCreate = CreateFrame
function CreateFrame(kind, name, ...)
    local frame = originalCreate(kind, name, ...)
    if name == "GillMatesWindow" or name == "GillMatesMegaAquarium" then
        function frame:EnableKeyboard(enabled) self.keyboard = enabled end
    end
    return frame
end

Start()
local function Click(text)
    for _, object in ipairs(objs) do
        if rawget(object, "Set") and type(object.text) == "table" and object.text.text == text
            and object:IsVisible() and not object.off then
            object.scr.OnClick(object)
            return
        end
    end
    error("Expected visible button: " .. text)
end
local db, window, scene = ns.db, ns.window, ns.scene
local command = assert(SlashCmdList.GILLMATES)
assert(GillMates.AddCatch(6291, 1, "Elwynn Forest", 0.3))
local fish = assert(db.fish[1])
command("")
local pages = {}
for key in pairs(ns.pages) do pages[#pages + 1] = key end
table.sort(pages)
for _, key in ipairs(pages) do
    assert(window.OpenTab(key), key)
    assert(window.shownPage == key, key)
end

local function EditBox(dialog)
    for _, object in ipairs(objs) do
        if object.objectType == "EditBox" and object:IsVisible() and dialog(object.parent) then return object end
    end
    error("Expected a visible editor.")
end

window.OpenTab("fisk")
scene.Select(fish.u)
local function PressCardButton(text)
    for _, object in ipairs(objs) do
        if object.items and rawget(object, "Draw") and object:IsVisible() then
            for _, item in ipairs(object.items) do
                for _, button in ipairs(item.buttons or {}) do
                    if button[1] == text then
                        object.at = item.y
                        object.Draw()
                        Click(text)
                        return
                    end
                end
            end
        end
    end
    error("Expected card button: " .. text)
end
PressCardButton(ns.L("Giv navn", "Name it"))
local rename = EditBox(function(parent) return parent.no ~= nil end)
rename:SetText("Finley")
rename.scr.OnEnterPressed(rename)
assert(fish.name == "Finley" and not rename:IsVisible())
PressCardButton(ns.L("Redigér note", "Edit note"))
local notes = EditBox(function(parent) return parent.close ~= nil end)
notes:SetText("First catch")
notes.scr.OnEnterPressed(notes)
assert(db.fieldBook.fish[fish.u] == "First catch" and not notes:IsVisible())
print(("OK: %d %s pages rendered. Rename and journal EditBoxes saved their values."):format(#pages, LANG))

assert(ns.extras.OpenZone("Teldrassil"))
local foundPassport
for _, row in ipairs(ns.pages.felt()) do
    if row.title == ns.L("Fangstpas", "Fishing passport") then
        assert(row.art == "p_tangLav" and ns.art[row.art])
        foundPassport = true
    end
end
assert(foundPassport)
for _, zone in ipairs(ns.PLACES) do
    assert(ns.extras.OpenZone(zone[2]), zone[2])
end
print("OK: every field guide zone rendered the passport reward with a valid icon.")

command("foto")
assert(window.photoOptions and not scene.water.mouse)
Click(ns.L("Kvadrat", "Square"))
assert(window.photoOptions.mode == "square")
Click(ns.L("Nærbillede", "Close-up"))
assert(window.photoOptions.mode == "fish")
Click(ns.L("Tag foto", "Take photo"))
Tick(45)
assert(SHOTS == 1 and window.photoOptions.saved)
Click(ns.L("Luk", "Close"))
assert(not window.photo and scene.water.mouse)
command("pause")
assert(window.resting and not scene.water.mouse)
command("pause")
assert(not window.resting and scene.water.mouse and window.IsShown())

db.opts.visitNames = true
local pack = ns.visit.Pack("F")
local guest = assert(ns.visit.Unpack(pack, "Fixture"))
assert(#guest.fish == 1 and guest.fish[1].name == "Finley")
ns.guest = guest
ns.Fire("size")
Click(ns.L("Gå hjem", "Go home"))
assert(not ns.guest and window.IsShown() and #db.fish == 1)
print("OK: photo composition, screenshot callback, screensaver and visit views return to the aquarium.")

command("mega")
assert(GillMatesMegaAquarium:IsShown() and not window.IsShown())
local mega = GillMatesMegaAquarium
assert(mega.title:GetLeft() + mega.title:GetWidth() < mega.remodel:GetLeft())
assert(mega.remodel.text:GetStringWidth() < mega.remodel:GetWidth())
assert(mega.viewsButton.text:GetStringWidth() < mega.viewsButton:GetWidth())
assert(mega.viewsButton:GetLeft() + mega.viewsButton:GetWidth() < mega.searchBox:GetLeft())
Click(ns.L("Indret og plej", "Arrange and care"))
assert(mega.edit:IsShown() and not mega.speciesButton:IsShown(), "The species button overlaps the decoration panel.")
Click(ns.L("Indret og plej", "Arrange and care"))
assert(not mega.edit:IsShown() and mega.speciesButton:IsShown())
Click(ns.L("Visning og ugeblik", "View and weekly views"))
assert(mega.controls:IsShown() and not mega.speciesButton:IsShown())
Click(ns.L("Visning og ugeblik", "View and weekly views"))
assert(not mega.controls:IsShown() and mega.speciesButton:IsShown())
Click(ns.L("Visning og ugeblik", "View and weekly views"))
command("mega")
command("mega")
assert(mega.speciesButton:IsShown() and not mega.controls:IsShown())
command("")
assert(window.IsShown() and not GillMatesMegaAquarium:IsShown(), "The aquarium and Megaquarium are open at the same time.")
assert(not GillMatesMegaAquarium.keyboard)
print("OK: reopening the aquarium releases Megaquarium's fullscreen and keyboard focus.")
