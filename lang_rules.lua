-- Language-specific orthography, UTF-8 case folding, and word validation rules

local LangRules = {}

-- Iterate UTF-8 characters in a string
function LangRules.utf8Chars(str)
    local chars = {}
    if not str or str == "" then
        return chars
    end
    for ch in str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        chars[#chars + 1] = ch
    end
    return chars
end

function LangRules.utf8Len(str)
    if not str or str == "" then
        return 0
    end
    local _, count = str:gsub("[^\128-\191]", "")
    return count
end

-- Exact uppercase mappings per language
local UPPER_MAPS = {
    tr = {
        ["a"] = "A", ["b"] = "B", ["c"] = "C", ["ç"] = "Ç", ["d"] = "D",
        ["e"] = "E", ["f"] = "F", ["g"] = "G", ["ğ"] = "Ğ", ["h"] = "H",
        ["ı"] = "I", ["i"] = "İ", ["j"] = "J", ["k"] = "K", ["l"] = "L",
        ["m"] = "M", ["n"] = "N", ["o"] = "O", ["ö"] = "Ö", ["p"] = "P",
        ["r"] = "R", ["s"] = "S", ["ş"] = "Ş", ["t"] = "T", ["u"] = "U",
        ["ü"] = "Ü", ["v"] = "V", ["y"] = "Y", ["z"] = "Z",
    },
    de = {
        ["ä"] = "Ä", ["ö"] = "Ö", ["ü"] = "Ü", ["ß"] = "ß",
    },
    fr = {
        ["à"] = "A", ["â"] = "A", ["ä"] = "A", ["é"] = "E", ["è"] = "E",
        ["ê"] = "E", ["ë"] = "E", ["î"] = "I", ["ï"] = "I", ["ô"] = "O",
        ["ö"] = "O", ["ù"] = "U", ["û"] = "U", ["ü"] = "U", ["ÿ"] = "Y",
        ["ç"] = "C",
        ["À"] = "A", ["Â"] = "A", ["Ä"] = "A", ["É"] = "E", ["È"] = "E",
        ["Ê"] = "E", ["Ë"] = "E", ["Î"] = "I", ["Ï"] = "I", ["Ô"] = "O",
        ["Ö"] = "O", ["Ù"] = "U", ["Û"] = "U", ["Ü"] = "U", ["Ÿ"] = "Y",
        ["Ç"] = "C",
    },
    es = {
        ["á"] = "A", ["é"] = "E", ["í"] = "I", ["ó"] = "O", ["ú"] = "U",
        ["ü"] = "U", ["ñ"] = "Ñ",
        ["Á"] = "A", ["É"] = "E", ["Í"] = "I", ["Ó"] = "O", ["Ú"] = "U",
        ["Ü"] = "U",
    },
}

local LOWER_MAPS = {
    tr = {
        ["A"] = "a", ["B"] = "b", ["C"] = "c", ["Ç"] = "ç", ["D"] = "d",
        ["E"] = "e", ["F"] = "f", ["G"] = "g", ["Ğ"] = "ğ", ["H"] = "h",
        ["I"] = "ı", ["İ"] = "i", ["J"] = "j", ["K"] = "k", ["L"] = "l",
        ["M"] = "m", ["N"] = "n", ["O"] = "o", ["Ö"] = "ö", ["P"] = "p",
        ["R"] = "r", ["S"] = "s", ["Ş"] = "ş", ["T"] = "t", ["U"] = "u",
        ["Ü"] = "ü", ["V"] = "v", ["Y"] = "y", ["Z"] = "z",
    },
    de = {
        ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü",
    },
    fr = {
        ["À"] = "à", ["Â"] = "â", ["Ä"] = "ä", ["É"] = "é", ["È"] = "è",
        ["Ê"] = "ê", ["Ë"] = "ë", ["Î"] = "î", ["Ï"] = "ï", ["Ô"] = "ô",
        ["Ö"] = "ö", ["Ù"] = "ù", ["Û"] = "û", ["Ü"] = "ü", ["Ÿ"] = "ÿ",
        ["Ç"] = "ç",
    },
    es = {
        ["Á"] = "á", ["É"] = "é", ["Í"] = "í", ["Ó"] = "ó", ["Ú"] = "ú",
        ["Ü"] = "ü", ["Ñ"] = "ñ",
    },
}

-- Allowed uppercase letters for each game language
local ALPHABETS = {
    en = "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
    tr = "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ",
    de = "ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜ",
    fr = "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
    es = "ABCDEFGHIJKLMNOPQRSTUVWXYZÑ",
}

local ALPHABET_SETS = {}
for lang, letters in pairs(ALPHABETS) do
    local set = {}
    for _, ch in ipairs(LangRules.utf8Chars(letters)) do
        set[ch] = true
    end
    ALPHABET_SETS[lang] = set
end

-- Normalize a word to canonical uppercase form for the given game language
function LangRules.toUpper(str, lang)
    if not str or str == "" then
        return ""
    end
    local lang_map = UPPER_MAPS[lang]
    local out = {}
    for _, ch in ipairs(LangRules.utf8Chars(str)) do
        if lang_map and lang_map[ch] then
            out[#out + 1] = lang_map[ch]
        elseif #ch == 1 then
            local b = string.byte(ch)
            if b >= 97 and b <= 122 then
                out[#out + 1] = string.char(b - 32)
            else
                out[#out + 1] = ch
            end
        else
            out[#out + 1] = ch
        end
    end
    return table.concat(out)
end

-- Convert canonical uppercase or mixed-case word to lowercase for dictionary lookup
function LangRules.toLower(str, lang)
    if not str or str == "" then
        return ""
    end
    local lang_map = LOWER_MAPS[lang]
    local out = {}
    for _, ch in ipairs(LangRules.utf8Chars(str)) do
        if lang_map and lang_map[ch] then
            out[#out + 1] = lang_map[ch]
        elseif #ch == 1 then
            local b = string.byte(ch)
            if b >= 65 and b <= 90 then
                out[#out + 1] = string.char(b + 32)
            else
                out[#out + 1] = ch
            end
        else
            out[#out + 1] = ch
        end
    end
    return table.concat(out)
end

-- Check whether a raw dictionary headword is clean and valid for the game
function LangRules.normalizeDictionaryWord(raw_word, lang)
    if not raw_word or raw_word == "" then
        return nil
    end
    -- Trim leading/trailing whitespace
    raw_word = raw_word:match("^%s*(.-)%s*$")
    if raw_word == "" then
        return nil
    end
    -- Skip multi-word phrases, hyphenated words, numbers, punctuation
    if raw_word:find("[%s%-%_%.%,%;%:%!%?%'%\"%/%(%)%[%]0-9]") then
        return nil
    end

    -- Skip all-caps acronyms (e.g., "NATO", "HTTP") of length >= 2
    -- If every ASCII letter is uppercase and no lowercase exists, likely an acronym
    if raw_word:match("^[A-Z]+$") and #raw_word >= 2 then
        return nil
    end

    local upper = LangRules.toUpper(raw_word, lang)
    local chars = LangRules.utf8Chars(upper)
    if #chars < 4 then
        return nil
    end

    local allowed = ALPHABET_SETS[lang] or ALPHABET_SETS.en
    for _, ch in ipairs(chars) do
        if not allowed[ch] then
            return nil
        end
    end

    return upper
end

-- Return sorted list of distinct uppercase letters and count
function LangRules.distinctLetters(upper_word)
    local seen = {}
    local list = {}
    for _, ch in ipairs(LangRules.utf8Chars(upper_word)) do
        if not seen[ch] then
            seen[ch] = true
            list[#list + 1] = ch
        end
    end
    table.sort(list)
    return list, #list
end

-- Dictionary name / path heuristics to match KOReader dictionaries to game language
local DICT_HINTS = {
    tr = { "turk", "türk", "tdk", "tr-", "-tr", "_tr", "turkish", "türkçe", "sozluk", "sözlük" },
    en = { "eng", "english", "oxford", "merriam", "webster", "wordnet", "cambridge", "longman", "collins", "wiktionary-en", "en-" },
    de = { "deu", "deutsch", "german", "duden", "wahrig", "de-", "-de", "_de" },
    fr = { "fra", "français", "francais", "french", "larousse", "robert", "littre", "fr-", "-fr", "_fr" },
    es = { "spa", "español", "espanol", "spanish", "rae", "es-", "-es", "_es" },
}

function LangRules.matchesDictLanguage(bookname, path, lang)
    local hints = DICT_HINTS[lang]
    if not hints then
        return false
    end
    local hay = ((bookname or "") .. " " .. (path or "")):lower()
    for _, hint in ipairs(hints) do
        if hay:find(hint, 1, true) then
            return true
        end
    end
    return false
end

return LangRules
