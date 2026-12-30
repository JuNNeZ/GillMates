-- Visits both ways: why a door stays shut, hearts, the guest book, comparing collections, old versions, chat and captions.
LANG = arg[1] or "en"
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, code) return code >= 0x2E80 and 1 or nil end }) -- Asian characters are as wide as they are high
Start(true)
local db, W, S, V, L = ns.db, ns.window, ns.scene, ns.visit, ns.L
db.view = "F"
db.sights = {}
for _, s in ipairs(ns.SIGHTS) do db.sights[s[1]] = 1 end -- nothing else to say in this test
W.Show("big")
local sent, friend = {}, true
C_ChatInfo = { SendAddonMessage = function(prefix, text, how, to)
    assert(prefix == "GillMates" and how == "WHISPER" and #text <= 255, #text)
    sent[#sent + 1] = { text, to }
end, RegisterAddonMessagePrefix = function() end }
C_FriendList = { GetFriendInfo = function() return friend or nil end, GetNumFriends = function() return 0 end, GetFriendInfoByIndex = function() end }
local said
ns.On("say", function(text) said = text end)
local function Hear(text, from) V.OnMessage("GillMates", text, "WHISPER", from) end
local function Knock(from) sent = {}; Hear("ASK", from); Tick(400); return sent end
local function Find(rows, want) for i, row in ipairs(rows) do for _, key in ipairs({ "title", "sub", "text", "head" }) do if row[key] and row[key]:find(want, 1, true) then return row, i end end end end

-- A shut door says why, once, and never sends the aquarium along
db.opts.visits = false
assert(#Knock("Anna") == 1 and sent[1][1] == "NO,off" and sent[1][2] == "Anna")
db.opts.visits, friend = true, false
assert(#Knock("Berta") == 1 and sent[1][1] == "NO,known")
sent = {}; for _ = 1, 20 do Hear("ASK", "Berta") end assert(#sent <= 1, "a stranger can make this end talk")
assert(not db.guests, "someone who was not let in is in the guest book")
friend = true
Tick(400)
local parts = Knock("Cleo")
assert(#parts >= 1 and parts[1][1]:find("^1/%d+:T,1,F,"))
sent = {}; Hear("ASK", "Cleo"); assert(#sent == 1 and sent[1][1] == "NO,wait")
assert(#db.guests == 1 and db.guests[1].n == "Cleo")

-- The other side of the door: each reason has its own words, and an old version is simply silent
for _, r in ipairs({ { "NO,off", L("%s har slået besøg fra.", "%s has turned visits off.") }, { "NO,known", L("%s lukker kun venner, guildet og gruppen ind.", "%s only lets in friends, guild mates and the group.") } }) do
    V.Ask("Dora"); Hear(r[1], "Eve"); assert(said ~= r[2]:format("Dora"), "somebody else answered")
    Hear(r[1], "Dora"); assert(said == r[2]:format("Dora"), said)
    said = nil; Tick(500); assert(not said, "the reason is followed by a second message")
end
V.Ask("Dora"); Hear("NO,nonsense", "Dora"); Hear("1/3:T,1,F,1,soe", "Dora"); Tick(900)
assert(said == L("Forbindelsen til %s blev afbrudt. Prøv igen.", "The connection to %s was lost. Try again."):format("Dora"), said)
V.Ask("Dora"); Tick(500); assert(said:find("Dora", 1, true) and not ns.guest)

-- A visit to somebody with the same version: hearts, book and comparison
local function Visit(pack, name)
    V.Ask(name)
    local n = math.ceil(#pack / 230)
    for i = 1, n do Hear(("%d/%d:%s"):format(i, n, pack:sub((i - 1) * 230 + 1, i * 230)), name) end
    return ns.guest
end
db.hearts = 3
local pack = V.Pack("F")
assert(#pack <= 230 * 20)
local here = {}
for id in pairs(db.album) do if not ns.species[id].trophy then here[#here + 1] = id end end
table.sort(here)
local lost, new = here[1], nil
for id, s in pairs(ns.species) do if not s.trophy and not db.album[id] and (not new or id < new) then new = id end end
local kept = db.album[lost]
db.album[lost] = nil; if new then db.album[new] = { 1, 0, 0, 0, 0 } end -- now the two collections differ
local guest = assert(Visit(pack, "Dora"))
assert(guest.hearts == 3 and guest.album[lost] and not guest.album[new or 0])
local both, mine, theirs = V.Compare(guest)
assert(#both == #here - 1 and theirs[1] == lost and #theirs == 1 and (not new or mine[1] == new and #mine == 1))
local rows = V.Rows()
assert(Find(rows, L("Jeres samlinger", "Your collections")) and Find(rows, L("%d arter, du mangler:", "%d species you are missing:"):format(1)))
W.Show("big"); W.Layout(); Tick(20)
sent = {}
V.Heart(); V.Heart(); assert(#sent == 1 and sent[1][1] == "HEART" and sent[1][2] == "Dora", "more than one heart a visit")
V.Write()
for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() then o:SetText("Fine fish; 100% |cffff0000red|r, æøå"); o.scr.OnEnterPressed(o) end end
assert(#sent == 2 and sent[2][1]:find("^BOOK,") and not sent[2][1]:find("|", 1, true))
local greeting = sent[2][1]
db.album[lost] = kept; if new then db.album[new] = nil end
ns.guest = nil; ns.Fire("size")

-- What arrives: only from someone who has just been here, one heart a day, and the text is clean
db.hearts, db.guests = nil, nil
Hear("HEART", "Stranger"); Hear(greeting, "Stranger"); assert(not db.guests and not db.hearts)
Knock("Finn")
Hear("HEART", "Finn"); Hear("HEART", "Finn"); assert(db.hearts == 1)
Hear(greeting, "Finn"); assert(#db.guests == 1 and db.guests[1].t:find("Fine fish; 100%", 1, true) and not db.guests[1].t:find("|", 1, true))
for _, bad in ipairs({ "BOOK,", "BOOK,%7C%7C", "BOOK,%0A", "BOOK," .. ("x"):rep(200), "BOOK,a,b;c" }) do Tick(700); Hear(bad, "Finn"); assert(db.guests[1].t:find("Fine fish", 1, true), bad) end
friend = false; Tick(700); Hear("BOOK,later", "Finn"); assert(db.guests[1].t:find("Fine", 1, true), "no longer a friend"); friend = true
for i = 1, 45 do Knock("Guest" .. string.char(64 + i % 26 + 1) .. i) end
assert(#db.guests == 30, "the book grows without end")
rows = V.BookRows(); assert(#rows == 32)
rows[3].buttons[1][2](); assert(#db.guests == 30); V.BookRows()[3].buttons[1][2](); assert(#db.guests == 29) -- asks first
W.OpenTab("besoeg"); Tick(5)

-- 1.9 and older: their aquariums open as before, only without hearts and comparison
local old = pack:gsub(";V,2,%d+;C,%d+,[%d.]+", "")
assert(old ~= pack)
guest = assert(Visit(old, "Gerd"))
assert(not guest.hearts and not guest.album and #guest.fish == ns.CountIn("F"))
sent = {}; V.Heart(); V.Write(); assert(#sent == 0)
Tick(20); W.Layout()
for _, o in ipairs(objs) do if rawget(o, "Set") and type(o.text) == "table" and o.text.text == L("Send et hjerte", "Send a heart") and o:IsVisible() then assert(o.off) end end
ns.guest = nil; ns.Fire("size")
-- damaged comparisons do no harm
for _, bad in ipairs({ "V,2,-5;C,900,1.1.1", "V,2,x;C,x,x", "V;C", "C,1," .. ("1."):rep(300) }) do assert(V.Unpack("T,1,F,1,soe;" .. bad, "x"), bad) end

-- A fish in the chat box: plain text, never sent by itself
local typed
ChatFrameUtil = { OpenChat = function(text) typed = text end }
sent = {}
local f = db.fish[1]
f.name, f.w, f.z = "Finley", 12.3, "Darkshore"
assert(ns.ShowInChat(f) and #sent == 0)
assert(typed:find("Finley", 1, true) and typed:find(ns.species[f.id].name, 1, true) and typed:find("Darkshore", 1, true))
assert(not typed:find("[|\n]") and #typed <= 255, typed)

-- A caption: written, drawn inside the picture, gone with the photo tools
f.tank = "F"; W.Show("big"); W.Photo()
W.PhotoText()
for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() then o:SetText("My best day"); o.scr.OnEnterPressed(o) end end
local text
for _, o in ipairs(objs) do if o.text == "My best day" and o:IsVisible() and o.objectType ~= "EditBox" then text = o end end
assert(text, "the caption is not drawn")
local x, y, w, h = rect(text.parent)
local l, t, ww, hh = rect(S.water)
assert(x >= l and x + w <= l + ww and y >= t and y + h <= t + hh, "the caption is outside the picture")
W.photoOptions.mode = "square"; W.PhotoReframe()
x, y, w = rect(text.parent); l, t, ww = rect(S.water); assert(x >= l and x + w <= l + ww)
W.Hide(); assert(not text:IsVisible())
W.Show("big"); W.Photo(); assert(not text:IsVisible())
W.Hide()

-- The buttons for a guest fit in every language
for _, code in ipairs({ "da", "en", "cn", "de", "es", "fr", "it", "jz", "ko", "nb", "pt", "ru", "sv", "tw" }) do
    db.opts.lang = code
    Visit(pack, "Dora"); W.Show("big"); ns.Fire("size"); Tick(5)
    local l, _, w = rect(GillMatesWindow)
    for _, o in ipairs(objs) do if rawget(o, "Set") and type(o.text) == "table" and o:IsVisible() then
        local x, _, wide = rect(o); assert(x >= l - 1 and x + wide <= l + w + 1, code .. ": " .. tostring(o.text.text))
    end end
    ns.guest = nil
end
print(("OK: %s refusals, hearts, guest book, comparison, older versions, chat line and photo captions."):format(LANG))
