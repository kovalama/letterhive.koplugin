-- Puzzle generator, validator, scorer, and state serializer for Letter Hive

local LangRules = require("letterhive.lang_rules")

local Puzzle = {}

-- Rank thresholds as percentage of max_score (10 levels matching Locale.ranks)
local RANK_THRESHOLDS = { 0, 2, 5, 8, 15, 25, 40, 55, 70, 100 }

local function wordPoints(word_len, is_pangram)
    local pts = (word_len == 4) and 1 or word_len
    if is_pangram then
        pts = pts + 7
    end
    return pts
end

-- Build a puzzle for a specific (center, outer[1..6]) from word_set
local function buildPuzzleFromLetters(center, outer, word_set)
    local allowed = { [center] = true }
    for _, ch in ipairs(outer) do
        allowed[ch] = true
    end

    local valid_words = {}
    local pangrams = {}
    local max_score = 0
    local word_count = 0

    for w in pairs(word_set) do
        local chars = LangRules.utf8Chars(w)
        if #chars >= 4 then
            local has_center = false
            local ok = true
            local used = {}
            local distinct = 0
            for _, ch in ipairs(chars) do
                if not allowed[ch] then
                    ok = false
                    break
                end
                if ch == center then
                    has_center = true
                end
                if not used[ch] then
                    used[ch] = true
                    distinct = distinct + 1
                end
            end
            if ok and has_center then
                local is_p = (distinct == 7)
                local pts = wordPoints(#chars, is_p)
                valid_words[w] = {
                    points = pts,
                    is_pangram = is_p,
                }
                if is_p then
                    pangrams[w] = true
                end
                max_score = max_score + pts
                word_count = word_count + 1
            end
        end
    end

    return {
        center = center,
        outer = outer,
        valid_words = valid_words,
        pangrams = pangrams,
        max_score = max_score,
        total_words = word_count,
        finished = false,
    }
end

-- Generate a new playable puzzle from word_set
function Puzzle.generate(word_set, lang)
    local pangram_candidates = {}
    for w in pairs(word_set) do
        local distinct_list, count = LangRules.distinctLetters(w)
        if count == 7 then
            pangram_candidates[#pangram_candidates + 1] = distinct_list
        end
    end

    if #pangram_candidates == 0 then
        return nil
    end

    math.randomseed(os.time())
    local n = #pangram_candidates
    local best_puzzle = nil
    local max_attempts = math.min(n, 16)

    for _ = 1, max_attempts do
        local letters = pangram_candidates[math.random(n)]
        local order = { 1, 2, 3, 4, 5, 6, 7 }
        for i = 7, 2, -1 do
            local j = math.random(i)
            order[i], order[j] = order[j], order[i]
        end

        for k = 1, 4 do
            local c_idx = order[k]
            local center = letters[c_idx]
            local outer = {}
            for i = 1, 7 do
                if i ~= c_idx then
                    outer[#outer + 1] = letters[i]
                end
            end

            local p = buildPuzzleFromLetters(center, outer, word_set)
            if p.total_words >= 15 and p.total_words <= 140 then
                p.lang = lang
                p.found_words = {}
                p.found_list = {}
                p.score = 0
                p.finished = false
                return p
            end
            if not best_puzzle or (p.total_words > best_puzzle.total_words and p.total_words >= 5) then
                best_puzzle = p
            end
        end
    end

    if best_puzzle and best_puzzle.total_words >= 5 then
        best_puzzle.lang = lang
        best_puzzle.found_words = {}
        best_puzzle.found_list = {}
        best_puzzle.score = 0
        best_puzzle.finished = false
        return best_puzzle
    end

    return nil
end

-- Restore a saved puzzle state
function Puzzle.restore(saved, word_set)
    if not saved or not saved.center or not saved.outer or #saved.outer ~= 6 then
        return nil
    end
    local p = buildPuzzleFromLetters(saved.center, saved.outer, word_set)
    p.lang = saved.lang
    p.found_words = {}
    p.found_list = {}
    p.score = 0
    p.finished = saved.finished == true

    if type(saved.found_list) == "table" then
        for _, w in ipairs(saved.found_list) do
            local entry = p.valid_words[w]
            if entry and not p.found_words[w] then
                p.found_words[w] = true
                p.found_list[#p.found_list + 1] = w
                p.score = p.score + entry.points
            end
        end
    end
    return p
end

-- Serialize minimal state for LuaSettings
function Puzzle.serialize(p)
    if not p then return nil end
    return {
        lang = p.lang,
        center = p.center,
        outer = p.outer,
        found_list = p.found_list,
        finished = p.finished == true,
    }
end

-- Shuffle outer 6 letters in place
function Puzzle.shuffleOuter(p)
    if not p or not p.outer then return end
    for i = #p.outer, 2, -1 do
        local j = math.random(i)
        p.outer[i], p.outer[j] = p.outer[j], p.outer[i]
    end
end

-- Submit a candidate word
function Puzzle.submitWord(p, raw_input)
    local word = LangRules.toUpper(raw_input or "", p.lang)
    local chars = LangRules.utf8Chars(word)

    if #chars < 4 then
        return "too_short", 0, false
    end

    local has_center = false
    for _, ch in ipairs(chars) do
        if ch == p.center then
            has_center = true
            break
        end
    end
    if not has_center then
        return "missing_center", 0, false
    end

    if p.found_words[word] then
        return "already_found", 0, false
    end

    local entry = p.valid_words[word]
    if not entry then
        return "not_in_list", 0, false
    end

    p.found_words[word] = true
    table.insert(p.found_list, 1, word)
    p.score = p.score + entry.points
    return "ok", entry.points, entry.is_pangram
end

-- Get current rank index (1..10)
function Puzzle.getRankIndex(p)
    if not p or p.max_score <= 0 then
        return 1
    end
    local pct = (p.score / p.max_score) * 100
    local rank = 1
    for i, threshold in ipairs(RANK_THRESHOLDS) do
        if pct >= threshold then
            rank = i
        end
    end
    return rank
end

return Puzzle
