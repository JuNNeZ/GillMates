-- The full-screen views may only keep Escape. Every other key must reach the game.
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
local fight = false
function InCombatLockdown() return fight end
local create = CreateFrame
function CreateFrame(...)
    local f = create(...)
    function f:EnableKeyboard(on) self.keyboard = on end
    function f:SetPropagateKeyboardInput(on) assert(not fight, "protected in combat"); self.propagate = on end
    return f
end
Start()
local function Keys(frame)
    assert(frame.keyboard and frame.propagate)
    for _, key in ipairs({ "W", "SPACE", "1", "ENTER", "F1" }) do
        frame.scr.OnKeyDown(frame, key)
        assert(frame.propagate and frame:IsShown(), key)
    end
end
ns.window.Show("big")
ns.window.Immerse(true)
Keys(GillMatesWindow)
GillMatesWindow.scr.OnKeyDown(GillMatesWindow, "ESCAPE")
assert(GillMatesWindow.propagate == false and not GillMatesWindow.keyboard and not ns.window.immersive)
ns.mega.Show()
Keys(GillMatesMegaAquarium)
fight = true
GillMatesMegaAquarium.scr.OnKeyDown(GillMatesMegaAquarium, "W")
fight = false
GillMatesMegaAquarium.scr.OnKeyDown(GillMatesMegaAquarium, "ESCAPE")
assert(not GillMatesMegaAquarium:IsShown() and not GillMatesMegaAquarium.keyboard)
print("OK: only Escape stays with the full-screen aquariums.")
