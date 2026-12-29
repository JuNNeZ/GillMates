-- Writes every fish with measuring colours in place of its own, one table per question, so build.py can tell which part a pixel came from.
-- Run from the repository root by build.py.
local out = arg[1]
local original = dofile
function dofile(path)
    if path == "bredder.lua" then return original("tests/bredder.lua") end
    return original(path)
end
dofile("tests/stub.lua")
local ns = Load({})
local parts = { "tail", "tline", "fin", "line", "back", "belly", "pattern", "det", "mouths", "eyes", "lids", "pec" }
local role = { tail = "fin", tline = "line", fin = "fin", line = "line", back = "back", belly = "belly", det = "det", pec = "fin" }
local R, G, B, O, W = { 255, 0, 0 }, { 0, 255, 0 }, { 0, 0, 255 }, { 0, 0, 0 }, { 255, 255, 255 }
local runs = {
    a = { tint = { back = R, belly = G, fin = B } }, b = { tint = { line = R } }, c = { tint = { det = W } }, z = { tint = {} },
    r = { all = R },
    fa = { fold = true, tint = { back = R, belly = G, fin = B } }, fb = { fold = true, tint = { line = R } },
    fc = { fold = true, tint = { det = W } }, fz = { fold = true, tint = {} },
}
for i = 1, 4 do
    runs["p" .. i] = { all = R, show = "pec", slot = i, own = G }
    for part, short in pairs({ eyes = "e", mouths = "m" }) do
        runs[short .. i .. "c"] = { all = R, show = part, slot = i, own = O }
        runs[short .. i .. "n"] = { tint = {}, show = part, slot = i, own = W }
    end
end
for i = 0, 7 do runs["q" .. i] = { all = R, show = "pattern", slot = i, own = G } end
for i = 1, 2 do runs["l" .. i] = { all = R, show = "lids", slot = i, own = G } end
local ids = {}
for id in pairs(ns.species) do ids[#ids + 1] = id end
table.sort(ids)
local facts = assert(io.open(out .. "/facts.txt", "w"))
for _, id in ipairs(ids) do
    local s = ns.species[id]
    facts:write(id, " ", ns.Shape(s.look, 4).anim and 1 or 0)
    for i = 1, 4 do facts:write((" %d %d %d"):format(s.colors[i][1] * 255, s.colors[i][2] * 255, s.colors[i][3] * 255)) end
    facts:write("\n")
end
facts:close()
for name, run in pairs(runs) do
    local file = assert(io.open(out .. "/" .. name .. ".tsv", "w"))
    for _, id in ipairs(ids) do
        local shape = ns.Shape(ns.species[id].look, 4)
        for step = 1, 4 do
            file:write(table.concat({ "fish", id, step, shape.file, shape.w, shape.h }, "\t"), "\n")
            for _, part in ipairs(parts) do
                local cells, colour = shape[part], run.all or run.tint[role[part]] or O
                local cell = cells and (cells[step] or cells[1])
                if part == "pattern" then
                    cells = run.show == part and shape.pattern[run.slot]
                    cell, colour = cells and (cells[step] or cells[1]), run.own
                elseif part == run.show then
                    cell, colour = cells[part == "pec" and shape.anim and step or run.slot], run.own
                elseif part == "mouths" or part == "eyes" or part == "lids" or part == "pec" and not shape.anim then cell = nil end
                if run.fold and shape.fold and (part == "fin" or part == "line") then cell = shape.fold[part == "fin" and 1 or 2] end
                if cell and cell[3] > 0 then file:write(table.concat({ "part", unpack(cell) }, "\t"), "\t", table.concat(colour, "\t"), "\n") end
            end
        end
    end
    for key, cell in pairs(ns.art) do file:write(table.concat({ "decor", key, unpack(cell) }, "\t"), "\n") end
    file:close()
end
