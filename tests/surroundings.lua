-- The backgrounds and decorations: every water has its sand line, and every picture lies inside its file without touching another.
local original = dofile
function dofile(p) if p == "bredder.lua" then return original("tests/" .. p) end return original(p) end
dofile("tests/stub.lua")
local ns = Load({})
local waters, pictures = 0, 0
for _, theme in ipairs(ns.themes) do
    local bed = assert(ns.beds[theme.key], theme.key)
    waters = waters + 1
    assert(bed.line[1] == 0 and bed.line[#bed.line - 1] == 319)
    for i = 3, #bed.line, 2 do assert(bed.line[i] > bed.line[i - 2] and bed.line[i + 1] > 115 and bed.line[i + 1] < 176) end
    local file = assert(io.open("GillMates/Media/Bag_" .. theme.key .. ".tga", "rb"))
    assert(#file:read("*a") == 18 + 512 * 256 * 3)
    file:close()
end
local seen = {}
for name, a in pairs(ns.art) do
    pictures = pictures + 1
    assert(a[1] >= 0 and a[2] >= 0 and a[1] + a[3] <= 512 and a[2] + a[4] <= 512, name)
    for other, b in pairs(seen) do
        assert(a[1] + a[3] <= b[1] or b[1] + b[3] <= a[1] or a[2] + a[4] <= b[2] or b[2] + b[4] <= a[2], name .. " lies on top of " .. other)
    end
    seen[name] = a
end
for _, d in ipairs(ns.decor) do if not d.plant then local a = ns.art["d_" .. d.key]; assert(a[3] == d.w and a[4] == d.h, d.key) end end
print(("OK: %d waters with their own sand and %d pictures."):format(waters, pictures))
