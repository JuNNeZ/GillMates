-- Every text the addon can show must exist in every language, with the same %s and %d in the same order.
local _, ns = nil, { T = {} }
for _, code in ipairs({ "cn", "de", "es", "fr", "it", "jz", "ko", "mx", "nb", "pt", "ru", "sv", "tw" }) do ns.T[code] = {} end
assert(loadfile("GillMates/Sprog.lua"))("GillMates", ns)
local function Specs(s)
    local found = {}
    for spec in s:gmatch("%%[%d%.]*[%a%%]") do found[#found + 1] = spec end
    return table.concat(found)
end
local texts, count, faults = {}, 0, 0
local function Need(quoted, file)
    local text = assert(loadstring("return " .. quoted))()
    if text ~= "english" and text ~= "×" and text ~= "<" and text ~= ">" then texts[text] = file end
end
for line in io.lines("GillMates/GillMates.toc") do
    local name = line:match("^(%w+%.lua)")
    if name and name ~= "Sprog.lua" and name ~= "Billeder.lua" then
        local file = assert(io.open("GillMates/" .. name, "rb"))
        local source = file:read("*a"):gsub('\\"', "\1")
        file:close()
        source = " " .. source
        for _, pattern in ipairs({ '%WL%(%s*"[^"\n]*",%s*("[^"\n]*")', 'Label%([^"\n]*"[^"\n]*",%s*("[^"\n]*")',
            'TargetField%("[^"\n]*",%s*("[^"\n]*")', '%f[%w]title = {%s*"[^"\n]*",%s*("[^"\n]*")', '%f[%w]label = {%s*"[^"\n]*",%s*("[^"\n]*")' }) do
            for text in source:gmatch(pattern) do Need(text:gsub("\1", '\\"'), name) end
        end
    end
end
for text, file in pairs(texts) do
    count = count + 1
    for code, list in pairs(ns.T) do
        local own = list[text]
        if not own then faults = faults + 1; print("MISSING", code, file, text)
        elseif Specs(own) ~= Specs(text) then faults = faults + 1; print("FORMAT", code, file, text) end
    end
end
assert(count > 500, count)
assert(faults == 0, faults .. " texts are missing or wrong. Add them to Source/text and run build.py.")
print(("OK: %d texts are translated in every language."):format(count))
