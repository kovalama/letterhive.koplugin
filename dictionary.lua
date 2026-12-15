-- KOReader StarDict dictionary scanner, .idx reader, cache manager, and sdcv lookup

local DataStorage = require("datastorage")
local lfs = require("libs/libkoreader-lfs")
local LangRules = require("letterhive.lang_rules")
local FallbackWords = require("letterhive.fallback_words")

local Dictionary = {}

local function fileExists(path)
    if not path then return false end
    local attr = lfs.attributes(path)
    return attr and attr.mode == "file"
end

local function dirExists(path)
    if not path then return false end
    local attr = lfs.attributes(path)
    return attr and attr.mode == "directory"
end

local function ensureDir(path)
    if not dirExists(path) then
        lfs.mkdir(path)
    end
end

-- Parse StarDict .ifo file
local function parseIfo(ifo_path)
    local f = io.open(ifo_path, "r")
    if not f then return nil end
    local info = {
        ifo_path = ifo_path,
        bookname = nil,
        wordcount = 0,
        idxoffsetbits = 32,
    }
    for line in f:lines() do
        local k, v = line:match("^([^=]+)=(.*)$")
        if k and v then
            v = v:match("^%s*(.-)%s*$")
            if k == "bookname" then
                info.bookname = v
            elseif k == "wordcount" then
                info.wordcount = tonumber(v) or 0
            elseif k == "idxoffsetbits" then
                info.idxoffsetbits = tonumber(v) or 32
            end
        end
    end
    f:close()

    local base = ifo_path:sub(1, -5) -- strip .ifo
    local idx_path = base .. ".idx"
    if fileExists(idx_path) then
        info.idx_path = idx_path
    else
        info.idx_path = nil
    end
    info.dir = ifo_path:match("^(.*)/[^/]+$")
    info.id = ifo_path
    if not info.bookname or info.bookname == "" then
        info.bookname = ifo_path:match("([^/]+)%.ifo$") or "Dictionary"
    end
    return info
end

-- Recursively collect all .ifo files in a directory
local function scanDirRecursive(dir, results, depth)
    depth = depth or 0
    if depth > 4 or not dirExists(dir) then
        return
    end
    for entry in lfs.dir(dir) do
        if entry ~= "." and entry ~= ".." then
            local full = dir .. "/" .. entry
            local attr = lfs.attributes(full)
            if attr then
                if attr.mode == "directory" then
                    scanDirRecursive(full, results, depth + 1)
                elseif attr.mode == "file" and entry:sub(-4):lower() == ".ifo" then
                    local info = parseIfo(full)
                    if info and info.idx_path then
                        results[#results + 1] = info
                    end
                end
            end
        end
    end
end

-- Discover all installed KOReader StarDict dictionaries
function Dictionary.listInstalledDictionaries()
    local dirs = {}
    local data_dict = DataStorage:getDataDir() .. "/data/dict"
    dirs[data_dict] = true

    if G_reader_settings then
        local extra = G_reader_settings:readSetting("dictionaries_dirs")
        if type(extra) == "table" then
            for _, d in ipairs(extra) do
                if type(d) == "string" and d ~= "" then
                    dirs[d] = true
                end
            end
        end
    end

    local dicts = {}
    for d in pairs(dirs) do
        scanDirRecursive(d, dicts, 0)
    end
    table.sort(dicts, function(a, b)
        return (a.bookname or "") < (b.bookname or "")
    end)
    return dicts
end

-- Filter dictionaries for a given game language
function Dictionary.getDictionariesForLanguage(lang, custom_selected_ids)
    local all_dicts = Dictionary.listInstalledDictionaries()
    if custom_selected_ids and next(custom_selected_ids) ~= nil then
        local selected = {}
        for _, d in ipairs(all_dicts) do
            if custom_selected_ids[d.id] then
                selected[#selected + 1] = d
            end
        end
        if #selected > 0 then
            return selected, false
        end
    end

    local matched = {}
    for _, d in ipairs(all_dicts) do
        if LangRules.matchesDictLanguage(d.bookname, d.ifo_path, lang) then
            matched[#matched + 1] = d
        end
    end
    return matched, true
end

-- Fast pre-check + StarDict .idx reader (512 KB buffered, early reject short/multi-word)
local function extractWordsFromIdx(idx_path, idxoffsetbits, lang, word_set)
    local f = io.open(idx_path, "rb")
    if not f then return 0 end

    local trailer_len = (idxoffsetbits == 64) and 12 or 8
    local chunk_size = 524288 -- 512 KB
    local buf = ""
    local pos = 1
    local added = 0
    local str_find = string.find
    local str_sub = string.sub

    while true do
        local chunk = f:read(chunk_size)
        if not chunk then break end
        if pos > 1 then
            buf = str_sub(buf, pos) .. chunk
            pos = 1
        else
            buf = buf .. chunk
        end

        local buf_len = #buf
        while true do
            local nul_pos = str_find(buf, "\0", pos, true)
            if not nul_pos then
                break
            end
            if nul_pos + trailer_len > buf_len then
                break
            end
            local raw_len = nul_pos - pos
            -- Fast byte-length pre-filter: >= 4 bytes and <= 40 bytes
            if raw_len >= 4 and raw_len <= 40 then
                local raw_word = str_sub(buf, pos, nul_pos - 1)
                if not str_find(raw_word, "[%s%-%_0-9%.%,%/%(%)]") then
                    local norm = LangRules.normalizeDictionaryWord(raw_word, lang)
                    if norm and not word_set[norm] then
                        local _, distinct_count = LangRules.distinctLetters(norm)
                        if distinct_count <= 7 then
                            word_set[norm] = true
                            added = added + 1
                        end
                    end
                end
            end
            pos = nul_pos + 1 + trailer_len
        end
    end

    f:close()
    return added
end

local function getCachePath(lang, dicts)
    local cache_dir = DataStorage:getDataDir() .. "/cache"
    ensureDir(cache_dir)
    local parts = { lang }
    for _, d in ipairs(dicts) do
        parts[#parts + 1] = tostring(d.wordcount or 0) .. "_" .. (d.bookname or ""):gsub("[^%w]", "")
    end
    local key = table.concat(parts, "_"):sub(1, 80)
    return cache_dir .. "/letterhive_" .. key .. ".txt"
end

-- Load word set for a game language from KOReader dictionaries (with disk cache)
function Dictionary.loadWordSet(lang, custom_selected_ids, force_rebuild)
    local dicts = Dictionary.getDictionariesForLanguage(lang, custom_selected_ids)
    local word_set = {}

    if #dicts > 0 then
        local cache_path = getCachePath(lang, dicts)
        if not force_rebuild and fileExists(cache_path) then
            local cf = io.open(cache_path, "r")
            if cf then
                local content = cf:read("*a")
                cf:close()
                local count = 0
                if content and content ~= "" then
                    for line in content:gmatch("[^\r\n]+") do
                        word_set[line] = true
                        count = count + 1
                    end
                end
                if count >= 20 then
                    return word_set, #dicts, false
                end
            end
        end

        local total = 0
        for _, d in ipairs(dicts) do
            total = total + extractWordsFromIdx(d.idx_path, d.idxoffsetbits, lang, word_set)
        end

        if total >= 20 then
            local cf = io.open(cache_path, "w")
            if cf then
                local buf_out = {}
                for w in pairs(word_set) do
                    buf_out[#buf_out + 1] = w
                end
                cf:write(table.concat(buf_out, "\n"), "\n")
                cf:close()
            end
            return word_set, #dicts, false
        end
    end

    -- Graceful fallback to built-in starter vocabulary if no KOReader dict matched
    local list = FallbackWords.LISTS[lang] or FallbackWords.LISTS.en
    for _, w in ipairs(list) do
        local norm = LangRules.normalizeDictionaryWord(w, lang)
        if norm then
            word_set[norm] = true
        end
    end
    return word_set, 0, true
end

-- Look up a word's definition using KOReader's bundled sdcv binary
function Dictionary.lookupDefinition(upper_word, lang)
    local lower_word = LangRules.toLower(upper_word, lang)
    local dict_dir = DataStorage:getDataDir() .. "/data/dict"
    if not dirExists(dict_dir) then
        return nil
    end

    local safe_word = lower_word:gsub("[\"\\$`]", "")
    local cmd = string.format(
        './sdcv --utf8-input --utf8-output --non-interactive --data-dir %q %q 2>/dev/null',
        dict_dir,
        safe_word
    )
    local pipe = io.popen(cmd, "r")
    if not pipe then
        return nil
    end
    local out = pipe:read("*a")
    pipe:close()
    if not out or out == "" or out:find("Nothing similar to", 1, true) then
        return nil
    end
    out = out:gsub("<[^>]+>", " ")
    out = out:gsub("[ \t]+", " "):gsub("\n%s*\n+", "\n\n")
    out = out:match("^%s*(.-)%s*$")
    if #out > 1200 then
        out = out:sub(1, 1200) .. "..."
    end
    return out
end

return Dictionary
