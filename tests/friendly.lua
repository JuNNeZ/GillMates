-- 1.17: both aquariums on a visit, weights, treats, answers, who has GillMates, Battle.net friends and the album search.
LANG, SW, SH = arg[1] or "en", tonumber(arg[2]) or 1920, tonumber(arg[3]) or 1080
local originalDofile = dofile
function dofile(path)
    if path == "demo.lua" or path == "stub.lua" or path == "bredder.lua" then return originalDofile("tests/" .. path) end
    return originalDofile(path)
end
dofile("demo.lua")
setmetatable(ADV, { __index = function(_, code) return code >= 0x2E80 and 1 or nil end })
Start(true)
local db, W, S, V, L = ns.db, ns.window, ns.scene, ns.visit, ns.L
db.sights = {}
for _, s in ipairs(ns.SIGHTS) do db.sights[s[1]] = 1 end
local sent, result, bnResult = {}, {}, 0
C_ChatInfo = { RegisterAddonMessagePrefix = function() end, SendAddonMessage = function(prefix, text, how, to)
    assert(prefix == "GillMates" and #text <= 255); sent[#sent + 1] = { text, to, how }
    return table.remove(result, 1) or 0
end }
local friends, listed = { Dora = true, Anna = true }, { "Anna", "Dora" }
C_FriendList = { GetFriendInfo = function(n) return friends[n] end, GetNumFriends = function() return #listed end,
    GetFriendInfoByIndex = function(i) return { connected = true, name = listed[i] } end }
WOW_PROJECT_ID, BNET_CLIENT_WOW = 99, "WoW"
local games = {
    { gameAccountID = 71, isOnline = true, clientProgram = "WoW", wowProjectID = 99, characterName = "Bodil", realmName = "Far Shore", isInCurrentRegion = true },
    { gameAccountID = 72, isOnline = true, clientProgram = "WoW", wowProjectID = 1, characterName = "Retail", realmName = "Test" },
    { gameAccountID = 73, isOnline = true, clientProgram = "App" },
    { gameAccountID = 74, isOnline = true, clientProgram = "WoW", wowProjectID = 99, characterName = "Anna", realmName = "Test" },
}
function BNGetNumFriends() return #games end
C_BattleNet = { GetFriendNumGameAccounts = function() return 1 end, GetFriendGameAccountInfo = function(i) return games[i] end,
    SendGameData = function(id, prefix, text) assert(type(id) == "number" and prefix == "GillMates"); sent[#sent + 1] = { text, id, "BN" }; return bnResult end }
local said = {}
ns.On("say", function(text) said[#said + 1] = text end)
local function Said(text) for _, t in ipairs(said) do if t:find(text, 1, true) then return true end end end
local function Hear(text, from) if type(from) == "number" then Event("BN_CHAT_MSG_ADDON", "GillMates", text, "WHISPER", from) else Event("CHAT_MSG_ADDON", "GillMates", text, "WHISPER", from) end end
local function Count(text, to) local n = 0; for _, m in ipairs(sent) do if m[1] == text and (not to or m[2] == to) then n = n + 1 end end return n end
local function Parts() local out = {}; for _, m in ipairs(sent) do if m[1]:find("^%d+/%d+:") then out[#out + 1] = m[1] end end return out end
local function Row(rows, want) for i, r in ipairs(rows) do for _, k in ipairs({ "title", "sub", "text", "head" }) do if r[k] and r[k]:find(want, 1, true) then return r, i end end end end
local function Tool(text) for _, o in ipairs(objs) do if rawget(o, "Set") and type(o.text) == "table" and o.text.text == text and o:IsVisible() then return o end end end
W.Show("big"); Tick(30)

---------------------------------------------------------------- the host: both aquariums, only for those who may visit
db.view = "F"
local fish
for _, f in ipairs(db.fish) do if f.tank == "F" then fish = f end end
fish.w = 12.34
Hear("LOOK,S", "Stranger"); Tick(200); assert(Count("NO,known") == 1 and #Parts() == 0)
sent = {}; Hear("ASK", "Dora"); Tick(400); local fresh = Parts(); assert(fresh[1]:find(":T,1,F,", 1, true))
sent = {}; Hear("LOOK,S", "Dora"); Hear("LOOK,S", "Dora"); Tick(400); local salt = Parts()
assert(salt[1]:find(":T,1,S,", 1, true) and Count("NO,wait") == 1, "the other aquarium once in a while")
assert(#salt == tonumber(salt[1]:match("^%d+/(%d+)")), "sent twice")
assert(#db.guests == 1 and db.view == "F")
db.opts.visits = false; sent = {}; Tick(500); Hear("LOOK,S", "Dora"); Tick(200); assert(Count("NO,off") == 1 and #Parts() == 0); db.opts.visits = true
for _, bad in ipairs({ "LOOK,G", "LOOK,", "LOOK,S;x", "GOT,", "GOT,nothing", "HERE,x" }) do sent = {}; Hear(bad, "Dora"); Tick(100); assert(#sent == 0, bad) end

---------------------------------------------------------------- the guest: Fresh and Salt, fetched once
sent = {}; V.Ask("Dora"); for _, p in ipairs(fresh) do Hear(p, "Dora") end
local guest = assert(ns.guest); assert(guest.both and guest.water == "F")
local heavy
for _, f in ipairs(guest.fish) do if f.w == 12.34 then heavy = f end end
assert(heavy and Row({ V.Card(heavy)[2] }, ns.Weight(12.34)), "the weight is not on the card")
Tick(20); local button = assert(Tool(ns.WaterName("S")), "no button for the other aquarium"); assert(not button.off)
sent = {}; V.Look("F"); assert(#sent == 0); V.Look("S"); V.Look("S"); assert(Count("LOOK,S", "Dora") == 1)
for _, p in ipairs(salt) do Hear(p, "Dora") end
assert(ns.guest ~= guest and ns.guest.water == "S" and #ns.guest.fish == ns.CountIn("S"))
sent = {}; V.Look("F"); assert(ns.guest == guest); V.Look("S"); assert(ns.guest.water == "S" and #sent == 0, "fetched again")
-- the wrong water, going home on the way, and silence
guest.other = nil; ns.guest = guest; V.Look("S"); for _, p in ipairs(fresh) do Hear(p, "Dora") end assert(ns.guest == guest and guest.other == nil)
V.Look("S"); ns.guest = nil; for _, p in ipairs(salt) do Hear(p, "Dora") end assert(ns.guest == nil, "dragged back to the visit")
ns.guest = guest; V.Look("S"); ns.guest = nil; ns.Fire("size"); said = {}; Tick(700); assert(not Said("Dora"), "a message about a visit that is over")

---------------------------------------------------------------- hearts, greetings and treats are answered, or said to be lost
ns.guest = guest; ns.Fire("size"); said, sent = {}, {}
V.Heart(); V.Heart(); assert(Count("HEART", "Dora") == 1 and guest.marks.liked and not Said(L("%s har fået dit hjerte.", "%s got your heart."):format("Dora")))
Hear("GOT,heart", "Anna"); assert(not Said(L("%s har fået dit hjerte.", "%s got your heart."):format("Dora")), "somebody else answered")
Hear("GOT,heart", "Dora"); assert(Said(L("%s har fået dit hjerte.", "%s got your heart."):format("Dora")))
Tick(900); assert(guest.marks.liked, "a delivered heart came back")
sent = {}; V.Treat(); V.Treat(); assert(Count("TREAT", "Dora") == 1, "one treat a day"); said = {}
Tick(900); assert(Said(L("Det nåede ikke frem til %s. Besøg igen om lidt, og prøv en gang til.", "It did not reach %s. Visit again in a moment and try once more."):format("Dora")))
sent = {}; V.Treat(); assert(Count("TREAT", "Dora") == 1, "a lost treat can be sent again"); Hear("GOT,treat", "Dora")
ns.guest = nil; ns.Fire("size")

-- the host's side of a treat: one pearl a guest and day, five a day, and only from somebody who has been here
db.guests, db.hearts = nil, nil
local pearls = db.pearls
Hear("TREAT", "Anna"); assert(db.pearls == pearls and not db.guests, "a treat without a visit")
for i = 1, 7 do
    local n = "Guest" .. string.char(64 + i); friends[n] = true
    Hear("ASK", n); Tick(200); sent = {}; Hear("TREAT", n); Hear("TREAT", n); assert(Count("GOT,treat", n) == 2 and db.guests[1].g)
end
assert(db.pearls == pearls + 5, "treats gave " .. db.pearls - pearls)
assert(Row(V.BookRows(), L("gav en godbid", "gave a treat")))
assert(ns.copy.Load(ns.copy.Text()), "the guest book cannot be copied")

---------------------------------------------------------------- a slow line is retried, a refusal is not
sent, result = {}, { 3, 8, 0 }
Hear("ASK", "Anna"); Tick(600)
local had = {}; for _, p in ipairs(Parts()) do had[p:match("^%d+")] = true end
for i = 1, tonumber(Parts()[1]:match("/(%d+)")) do assert(had[tostring(i)], i) end
assert(#Parts() == tonumber(Parts()[1]:match("/(%d+)")) + 2)
sent, result = {}, { 12 }; Hear("HEART", "Anna"); Tick(400); assert(Count("GOT,heart") == 1)

---------------------------------------------------------------- Battle.net: characters in this game only, and a visit all the way
local list = V.Online()
local bodil, anna = nil, 0
for _, e in ipairs(list) do if e[1] == "Bodil-FarShore" then bodil = e end if e[1] == "Anna" then anna = anna + 1 end assert(e[1] ~= "Retail") end
assert(bodil and bodil[3] == "bn:71" and anna == 1)
sent = {}; V.Ask(bodil[1], bodil[3]); assert(sent[1][1] == "ASK" and sent[1][2] == 71 and sent[1][3] == "BN")
Hear(fresh[1], "Bodil"); for _, p in ipairs(fresh) do Hear(p, 71) end
assert(ns.guest and ns.guest.name == "Bodil-FarShore"); sent = {}; V.Look("S"); assert(sent[1][2] == 71)
for _, p in ipairs(salt) do Hear(p, 71) end assert(ns.guest.water == "S"); ns.guest = nil; ns.Fire("size")
sent = {}; Hear("ASK", 71); Tick(400); assert(#Parts() > 0 and sent[1][3] == "BN" and db.guests[1].n == "Bodil-FarShore")
for _, id in ipairs({ 72, 999 }) do sent = {}; Hear("ASK", id); assert(Count("NO,known") == 1 and #Parts() == 0) end
sent = {}; V.Ask("bn:71"); assert(#sent == 0, "a typed name is a name")
games[1].isOnline = false; Hear("HEART", 71); assert(not db.guests[1].h); games[1].isOnline = true

---------------------------------------------------------------- who has GillMates: a hello, answers, and those first
Tick(1200)
IsInGuild = function() return true end GetNumGuildMembers = function() return 2 end
GetGuildRosterInfo = function(i) return ({ "Aage", "Zille" })[i], nil, nil, nil, nil, nil, nil, nil, true end
sent = {}; W.OpenTab("besoeg"); Tick(400)
local guild = 0; for _, m in ipairs(sent) do if m[1] == "HI" and m[3] == "GUILD" then guild = guild + 1 end end
assert(guild == 1 and Count("HI", 71) <= 1 and Count("HI") <= 6)
Hear("HERE", "Zille"); Hear("HERE", "Stranger"); Tick(60)
local rows = ns.pages.besoeg()
local zille, z = Row(rows, "Zille"); local _, a = Row(rows, "Aage")
assert(z < a and zille.sub:find(L("har GillMates", "has GillMates"), 1, true) and not Row(rows, "Stranger"))
sent = {}; for _ = 1, 5 do Hear("HI", "Aage") end Tick(200); assert(Count("HERE", "Aage") == 1)
sent = {}; Hear("HI", "Stranger"); Hear("HI", UnitName("player")); Tick(200); assert(Count("HERE") == 0)
Tick(1200); db.opts.visits = false; sent = {}; Hear("HI", "Aage"); Tick(200); assert(Count("HERE") == 0, "visits are off"); db.opts.visits = true

---------------------------------------------------------------- the album search
W.OpenTab("album"); Tick(5)
local function Seek(text)
    local r = assert(Row(ns.pages.album(), L("Find en art", "Find a species"))); r.buttons[1][2]()
    for _, o in ipairs(objs) do if o.objectType == "EditBox" and o:IsVisible() then o:SetText(text); o.scr.OnEnterPressed(o) end end
    local out = ns.pages.album(); Tick(3); return out
end
local function Clear() ns.pages.album()[1].buttons[1][2]() end
local function Found(rows) local n = 0; for _, r in ipairs(rows) do if r.fish then n = n + 1 end n = n + (r.cells and #r.cells or 0) end return n end
local all = Found(ns.pages.album())
local name = ns.species[6291].name
local out = Seek(name:upper()); assert(Found(out) >= 1 and Found(out) < 6 and (Row(out, name) or out[3].cells)); Clear()
out = Seek("Winterspring"); assert(Found(out) >= 1 and Found(out) < all / 2); Clear()
out = Seek("qqqq"); assert(Found(out) == 0 and Row(out, L("Ingen arter passer. Prøv en del af navnet eller et sted.", "No species match. Try part of the name or a place."))); Clear()
out = Seek("%d(["); assert(Found(out) == 0); Clear()
assert(Found(ns.pages.album()) == all)

-- The buttons for a guest fit in every language
for _, code in ipairs({ "da", "en", "cn", "de", "es", "fr", "it", "jz", "ko", "nb", "pt", "ru", "sv", "tw" }) do
    db.opts.lang = code; ns.guest = guest; W.Show("big"); ns.Fire("size"); Tick(5)
    local l, _, w = rect(GillMatesWindow)
    for _, o in ipairs(objs) do if rawget(o, "Set") and type(o.text) == "table" and o:IsVisible() then
        local x, _, wide = rect(o); assert(x >= l - 1 and x + wide <= l + w + 1, code .. ": " .. tostring(o.text.text))
    end end
    ns.guest = nil
end
print(("OK: %s both aquariums, weights, treats, answers, Battle.net, who has GillMates and album search."):format(LANG))
