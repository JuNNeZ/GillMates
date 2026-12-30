-- Shared basics: languages, a tiny event bus and names that every file uses.
local _, ns = ...

ns.MEDIA = "Interface\\AddOns\\GillMates\\Media\\"
ns.VERSION = "1.17.5"

---------------------------------------------------------------- languages
-- Danish and English stand side by side in the code: ns.L("dansk", "english").
-- The other languages look the English text up in Sprog/. JuNNeZsk is a language of its own,
-- grown from Danish and English stems: things take -s for many and -en for "the", verbs end in -a now and -ed before.
ns.LANGS = { -- code, own name, English name, script (when it is not Latin)
    { "da", "Dansk", "Danish" }, { "en", "English", "English" }, { "sv", "Svenska", "Swedish" }, { "nb", "Norsk", "Norwegian" }, { "jz", "JuNNeZsk", "JuNNeZsk" },
    { "de", "Deutsch", "German" }, { "fr", "Français", "French" }, { "es", "Español (EU)", "Spanish (EU)" }, { "mx", "Español (AL)", "Spanish (AL)" },
    { "it", "Italiano", "Italian" }, { "pt", "Português", "Portuguese" }, { "ru", "Русский", "Russian", "ru" }, { "ko", "한국어", "Korean", "ko" },
    { "cn", "简体中文", "Chinese (Simplified)", "cn" }, { "tw", "繁體中文", "Chinese (Traditional)", "tw" },
}
local LOCALES = { daDK = "da", svSE = "sv", nbNO = "nb", deDE = "de", frFR = "fr", esES = "es", esMX = "mx", itIT = "it", ptBR = "pt", ptPT = "pt", ruRU = "ru", koKR = "ko", zhCN = "cn", zhTW = "tw" }
local FONTS = { ru = "Fonts\\FRIZQT___CYR.TTF", ko = "Fonts\\2002.TTF", cn = "Fonts\\ARKai_T.ttf", tw = "Fonts\\blei00d.TTF" }
ns.T = {} -- [code] = { [english] = text }

function ns.ClientLang() return LOCALES[GetLocale and GetLocale() or ""] or "en" end
function ns.Lang()
    local l = ns.db and ns.db.opts.lang
    if not l or l == "auto" then return ns.ClientLang() end
    return l
end

function ns.L(da, en)
    local l = ns.Lang()
    if l == "da" then return da elseif l == "en" then return en end
    local t = ns.T[l]
    return t and t[en] or en
end

-- The game's own font covers its own language. Another alphabet needs that alphabet's font.
function ns.Font()
    local l = ns.Lang()
    return l ~= ns.ClientLang() and FONTS[l] or STANDARD_TEXT_FONT
end

-- Lower case also for the letters outside a-z that names use: Ø, É, Я.
function ns.FoldName(name)
    return (name:lower():gsub("Œ", "œ"):gsub("Ÿ", "ÿ"):gsub("Ё", "ё"):gsub("\195([\128-\158])", function(c)
        local b = c:byte()
        return "\195" .. string.char(b == 151 and b or b + 32)
    end)
        :gsub("\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end)
        :gsub("\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end))
end

---------------------------------------------------------------- events
local listeners = {}
function ns.On(event, fn)
    listeners[event] = listeners[event] or {}
    table.insert(listeners[event], fn)
end

function ns.Fire(event, ...)
    local list = listeners[event]
    if not list then return end
    for i = 1, #list do list[i](...) end
end

function ns.Say(text, keep) ns.Fire("say", text, keep) end -- keep: worth reading, not to be talked over

---------------------------------------------------------------- numbers
function ns.Clamp(v, a, b)
    if v < a then return a elseif v > b then return b end
    return v
end

-- What stands between thousands, and before decimals
local MARKS = { en = { ",", "." }, mx = { ",", "." }, ko = { ",", "." }, cn = { ",", "." }, tw = { ",", "." }, fr = { " ", "," }, sv = { " ", "," }, nb = { " ", "," }, ru = { " ", "," } }
local function Marks() local m = MARKS[ns.Lang()]; if m then return m[1], m[2] end return ".", "," end

function ns.Num(n)
    local s = tostring(math.floor(n + 0.5))
    local sep = Marks()
    local out = s:reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
    if out:sub(1, 1) == sep then out = out:sub(2) end
    return out
end

function ns.Weight(w)
    if not w or w <= 0 then return nil end
    local _, point = Marks()
    return (("%.2f"):format(w):gsub("%.", point)) .. " lb"
end
