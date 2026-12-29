-- Writes every fish as the original atlas draws it, one table per state. Run from the repository root by build.py.
local out = arg[1]
local original = dofile
function dofile(path)
    if path == "bredder.lua" then return original("tests/bredder.lua") end
    return original(path)
end
dofile("tests/stub.lua")
local ns = Load({})
local parts = { "tail", "tline", "fin", "line", "back", "belly", "pattern", "nat", "det", "mouths", "eyes", "lids", "pec" }
local tint = { tail = 3, tline = 5, fin = 3, line = 5, back = 1, belly = 2, pattern = 4, pec = 3, lids = 1 }
local states = {
    base = {}, m2 = { mouth = 2 }, m3 = { mouth = 3 }, m4 = { mouth = 4 }, e2 = { eye = 2 }, e3 = { eye = 3 }, e4 = { eye = 4 },
    l1 = { lid = 1 }, l2 = { lid = 2 }, p1 = { pec = 1 }, p3 = { pec = 3 }, p4 = { pec = 4 }, fold = { fold = true },
}
local ids = {}
for id in pairs(ns.species) do ids[#ids + 1] = id end
table.sort(ids)
for name, state in pairs(states) do
    local file = assert(io.open(out .. "/" .. name .. ".tsv", "w"))
    for _, id in ipairs(ids) do
        local style, shape = ns.Style(id, "nat"), ns.Shape(ns.species[id].look, 4)
        for step = 1, 4 do
            file:write(table.concat({ "fish", id, step, shape.file, shape.w, shape.h }, "\t"), "\n")
            for _, part in ipairs(parts) do
                local slot = step
                if part == "mouths" then slot = state.mouth or 1 elseif part == "eyes" then slot = state.eye or 1 end
                if part == "pec" and not shape.anim then slot = state.pec or 2 end
                local cells = part == "pattern" and style.pattern and shape.pattern[ns.PATTERNS[style.pattern] or 0] or shape[part]
                local cell = cells and (cells[slot] or cells[1])
                if part == "lids" then cell = state.lid and shape.lids[state.lid] end
                if state.fold and shape.fold and (part == "fin" or part == "line") then cell = shape.fold[part == "fin" and 1 or 2] end
                if cell and cell[3] > 0 then
                    local c = tint[part] and style.colors[tint[part]] or { 1, 1, 1 }
                    file:write(table.concat({ "part", unpack(cell) }, "\t"), ("\t%d\t%d\t%d\n"):format(math.floor(c[1] * 255 + .5), math.floor(c[2] * 255 + .5), math.floor(c[3] * 255 + .5)))
                end
            end
        end
    end
    for key, cell in pairs(ns.art) do file:write(table.concat({ "decor", key, unpack(cell) }, "\t"), "\n") end
    file:close()
end
local file = assert(io.open(out .. "/shapes.tsv", "w"))
for _, id in ipairs(ids) do
    local s = ns.species[id]
    for stage = 1, 4 do
        local q = ns.Shape(s.look, stage)
        file:write(table.concat({ id, stage, q.w, q.h, q.half, q.up, q.down, q.mouth, q.len, ns.looks[s.look].weight or 0, s.trophy and 1 or 0, s.kin or id }, "\t"), "\n")
    end
end
file:close()
