-- Full-screen game UI for Letter Hive (v2)
-- E-reader optimized top-aligned layout with configurable hive size

local Blitbuffer = require("ffi/blitbuffer")
local Button = require("ui/widget/button")
local CenterContainer = require("ui/widget/container/centercontainer")
local ConfirmBox = require("ui/widget/confirmbox")
local Device = require("device")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InfoMessage = require("ui/widget/infomessage")
local InputContainer = require("ui/widget/container/inputcontainer")
local Menu = require("ui/widget/menu")
local Screen = Device.screen
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local Dictionary = require("letterhive.dictionary")
local HexHiveWidget = require("letterhive.hexwidget")
local LangRules = require("letterhive.lang_rules")
local Locale = require("letterhive.locale")
local Puzzle = require("letterhive.puzzle")

local HIVE_SCALES = {
    small = 0.56,
    medium = 0.72,
    large = 0.90,
}

local GameWidget = InputContainer:extend{
    plugin = nil,
    ui_lang = "en",
    game_lang = "en",
    hive_size = "medium",
    selected_dicts = nil,
    puzzle = nil,
    word_set = nil,
    using_fallback = false,
    used_dicts_count = 0,
    current_input = "",
    feedback_text = "",
}

function GameWidget:t(key)
    return Locale.get(self.ui_lang, key)
end

function GameWidget:init()
    self.dimen = Geom:new{
        x = 0,
        y = 0,
        w = Screen:getWidth(),
        h = Screen:getHeight(),
    }
    self.covers_fullscreen = true
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end

    self.current_input = ""
    self.feedback_text = ""

    self:_loadSettingsFromPlugin()
    self:_ensurePuzzleLoaded(false, false)
    if self.puzzle and self.puzzle.finished then
        self.feedback_text = self:t("msg_game_finished")
    end
    self:_buildUI()
end

function GameWidget:_loadSettingsFromPlugin()
    if self.plugin then
        self.ui_lang = self.plugin:getUILang()
        self.game_lang = self.plugin:getGameLang()
        self.hive_size = self.plugin:getHiveSize()
        self.selected_dicts = self.plugin:getSelectedDicts(self.game_lang)
    end
end

function GameWidget:_ensurePuzzleLoaded(force_new, force_rebuild_cache)
    local word_set, dict_count, using_fallback = Dictionary.loadWordSet(
        self.game_lang,
        self.selected_dicts,
        force_rebuild_cache
    )
    self.word_set = word_set
    self.used_dicts_count = dict_count
    self.using_fallback = using_fallback

    if not force_new and self.plugin then
        local saved = self.plugin:getSavedPuzzle(self.game_lang)
        if saved then
            local restored = Puzzle.restore(saved, word_set)
            if restored and restored.total_words >= 5 then
                self.puzzle = restored
                return
            end
        end
    end

    self.puzzle = Puzzle.generate(word_set, self.game_lang)
    if self.puzzle and self.plugin then
        self.plugin:savePuzzle(self.game_lang, Puzzle.serialize(self.puzzle))
    end
end

function GameWidget:_runWithLoading(fn)
    local loading_msg = InfoMessage:new{
        text = self:t("msg_loading"),
    }
    UIManager:show(loading_msg)
    UIManager:scheduleIn(0.05, function()
        fn()
        UIManager:close(loading_msg)
        self:_refreshUI()
    end)
end

function GameWidget:_buildUI()
    local sw = Screen:getWidth()
    local sh = Screen:getHeight()
    local pad_h = Screen:scaleBySize(14)
    local pad_top = Screen:scaleBySize(10)
    local pad_bottom = Screen:scaleBySize(12)
    local content_w = sw - 2 * pad_h

    local title_face = Font:getFace("tfont", Screen:scaleBySize(19))
    local sub_face = Font:getFace("smallinfofont", Screen:scaleBySize(13))
    local preview_face = Font:getFace("cfont", Screen:scaleBySize(21))
    local feedback_face = Font:getFace("smallinfofont", Screen:scaleBySize(14))

    -- 1. Top bar: Gear icon (left) | Title + [LANG] (center) | Close (right)
    local gear_btn = Button:new{
        text = "⚙",
        bordersize = 1,
        radius = Screen:scaleBySize(6),
        padding_h = Screen:scaleBySize(10),
        padding_v = Screen:scaleBySize(5),
        callback = function()
            self:showSettingsMenu()
        end,
    }

    local close_btn = Button:new{
        text = "✕",
        bordersize = 1,
        radius = Screen:scaleBySize(6),
        padding_h = Screen:scaleBySize(10),
        padding_v = Screen:scaleBySize(5),
        callback = function()
            self:onClose()
        end,
    }

    local title_str = string.format("%s [%s]", self:t("app_title"), string.upper(self.game_lang))
    local title_widget = TextWidget:new{
        text = title_str,
        face = title_face,
        bold = true,
        max_width = content_w - gear_btn:getSize().w - close_btn:getSize().w - Screen:scaleBySize(16),
    }

    local side_w = gear_btn:getSize().w + close_btn:getSize().w
    local spacer_w = math.max(Screen:scaleBySize(6), math.floor((content_w - side_w - title_widget:getSize().w) / 2))

    local top_bar = HorizontalGroup:new{
        align = "center",
        gear_btn,
        HorizontalSpan:new{ width = spacer_w },
        title_widget,
        HorizontalSpan:new{ width = spacer_w },
        close_btn,
    }

    -- 2. Status bar: Rank, Score, Found Words button
    local rank_idx = self.puzzle and Puzzle.getRankIndex(self.puzzle) or 1
    local ranks = self:t("ranks")
    local rank_name = (type(ranks) == "table" and ranks[rank_idx]) or ""
    local score_val = self.puzzle and self.puzzle.score or 0
    local max_score_val = self.puzzle and self.puzzle.max_score or 0
    local found_cnt = self.puzzle and #self.puzzle.found_list or 0
    local total_cnt = self.puzzle and self.puzzle.total_words or 0

    self.rank_text = TextWidget:new{
        text = string.format("%s  •  " .. self:t("score_fmt"), rank_name, score_val, max_score_val),
        face = sub_face,
        bold = true,
    }

    self.found_btn = Button:new{
        text = string.format(self:t("found_count_fmt"), found_cnt, total_cnt),
        bordersize = 1,
        radius = Screen:scaleBySize(6),
        padding_h = Screen:scaleBySize(9),
        padding_v = Screen:scaleBySize(3),
        text_font_size = 13,
        callback = function()
            self:showFoundWordsMenu()
        end,
    }

    local status_gap = math.max(
        Screen:scaleBySize(6),
        content_w - self.rank_text:getSize().w - self.found_btn:getSize().w
    )
    local status_bar = HorizontalGroup:new{
        align = "center",
        self.rank_text,
        HorizontalSpan:new{ width = status_gap },
        self.found_btn,
    }

    -- Dictionary source subtle indicator
    local dict_note_str
    if self.using_fallback then
        dict_note_str = self:t("dict_none_found")
    else
        dict_note_str = string.format("%s: %s", self:t("dict_auto_note"), string.format(self:t("dict_active_fmt"), self.used_dicts_count))
    end
    local dict_note = TextWidget:new{
        text = dict_note_str,
        face = Font:getFace("smallinfofont", Screen:scaleBySize(11)),
        fgcolor = Blitbuffer.COLOR_GRAY_4,
        max_width = content_w,
    }

    -- 3. Feedback banner
    local fb_display = self.feedback_text ~= "" and self.feedback_text or " "
    self.feedback_widget = TextWidget:new{
        text = fb_display,
        face = feedback_face,
        bold = true,
        max_width = content_w,
    }
    local feedback_box = CenterContainer:new{
        dimen = Geom:new{ w = content_w, h = Screen:scaleBySize(24) },
        self.feedback_widget,
    }

    -- 4. Word Preview Rectangle + Submit Button (ABOVE the hive)
    local submit_btn_w = Screen:scaleBySize(90)
    local gap_w = Screen:scaleBySize(10)
    local preview_w = content_w - submit_btn_w - gap_w
    local preview_h = Screen:scaleBySize(44)

    local preview_str = self.current_input ~= "" and self.current_input or self:t("tap_letters_hint")
    local preview_color = self.current_input ~= "" and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_GRAY_6
    self.preview_text = TextWidget:new{
        text = preview_str,
        face = preview_face,
        bold = self.current_input ~= "",
        fgcolor = preview_color,
        max_width = preview_w - Screen:scaleBySize(14),
    }

    local preview_rect = FrameContainer:new{
        bordersize = Screen:scaleBySize(2),
        radius = Screen:scaleBySize(6),
        color = Blitbuffer.COLOR_BLACK,
        background = Blitbuffer.COLOR_WHITE,
        padding = 0,
        CenterContainer:new{
            dimen = Geom:new{ w = preview_w - Screen:scaleBySize(4), h = preview_h },
            self.preview_text,
        },
    }

    local is_finished = self.puzzle and self.puzzle.finished
    local submit_btn = Button:new{
        text = self:t("btn_submit"),
        width = submit_btn_w,
        bordersize = Screen:scaleBySize(2),
        radius = Screen:scaleBySize(6),
        padding_v = Screen:scaleBySize(10),
        enabled = not is_finished,
        callback = function()
            self:onSubmitWord()
        end,
    }

    local preview_row = HorizontalGroup:new{
        align = "center",
        preview_rect,
        HorizontalSpan:new{ width = gap_w },
        submit_btn,
    }

    -- 5. Control buttons row (BOTTOM: Delete | Clear | Shuffle | Answers/New Game)
    local btn_gap = Screen:scaleBySize(8)
    local ctrl_btn_w = math.floor((content_w - 3 * btn_gap) / 4)

    local del_btn = Button:new{
        text = self:t("btn_delete"),
        width = ctrl_btn_w,
        bordersize = 1,
        radius = Screen:scaleBySize(6),
        padding_v = Screen:scaleBySize(9),
        enabled = not is_finished,
        callback = function()
            self:onDeleteLetter()
        end,
    }

    local clear_btn = Button:new{
        text = self:t("btn_clear"),
        width = ctrl_btn_w,
        bordersize = 1,
        radius = Screen:scaleBySize(6),
        padding_v = Screen:scaleBySize(9),
        enabled = not is_finished,
        callback = function()
            self:onClearInput()
        end,
    }

    local shuffle_btn = Button:new{
        text = "⟳ " .. self:t("btn_shuffle"),
        width = ctrl_btn_w,
        bordersize = 1,
        radius = Screen:scaleBySize(6),
        padding_v = Screen:scaleBySize(9),
        enabled = not is_finished,
        callback = function()
            self:onShuffleLetters()
        end,
    }

    local fourth_btn
    if is_finished then
        fourth_btn = Button:new{
            text = self:t("btn_new_game"),
            width = ctrl_btn_w,
            bordersize = Screen:scaleBySize(2),
            radius = Screen:scaleBySize(6),
            padding_v = Screen:scaleBySize(9),
            callback = function()
                self:confirmNewPuzzle()
            end,
        }
    else
        fourth_btn = Button:new{
            text = self:t("btn_answers"),
            width = ctrl_btn_w,
            bordersize = 1,
            radius = Screen:scaleBySize(6),
            padding_v = Screen:scaleBySize(9),
            callback = function()
                self:onShowAnswersPrompt()
            end,
        }
    end

    local controls_row = HorizontalGroup:new{
        align = "center",
        del_btn,
        HorizontalSpan:new{ width = btn_gap },
        clear_btn,
        HorizontalSpan:new{ width = btn_gap },
        shuffle_btn,
        HorizontalSpan:new{ width = btn_gap },
        fourth_btn,
    }

    local sp_sm = Screen:scaleBySize(6)
    local sp_md = Screen:scaleBySize(8)
    local fixed_h = pad_top
        + top_bar:getSize().h + sp_sm
        + status_bar:getSize().h + Screen:scaleBySize(2)
        + dict_note:getSize().h + sp_sm
        + feedback_box:getSize().h + sp_sm
        + preview_row:getSize().h + sp_md
        + controls_row:getSize().h + pad_bottom
        + sp_md

    local hex_h = math.max(Screen:scaleBySize(180), sh - fixed_h)
    local scale_factor = HIVE_SCALES[self.hive_size] or HIVE_SCALES.medium

    -- 6. 7-Hexagon Honeycomb
    local center_letter = self.puzzle and self.puzzle.center or "?"
    local outer_letters = self.puzzle and self.puzzle.outer or { "?", "?", "?", "?", "?", "?" }
    self.hex_widget = HexHiveWidget:new{
        width = content_w,
        height = hex_h,
        scale_factor = scale_factor,
        center_letter = center_letter,
        outer_letters = outer_letters,
        on_letter_tap = function(letter)
            self:onLetterTapped(letter)
        end,
    }

    local main_col = VerticalGroup:new{
        align = "center",
        top_bar,
        VerticalSpan:new{ width = sp_sm },
        status_bar,
        VerticalSpan:new{ width = Screen:scaleBySize(2) },
        dict_note,
        VerticalSpan:new{ width = sp_sm },
        feedback_box,
        VerticalSpan:new{ width = sp_sm },
        preview_row,
        VerticalSpan:new{ width = sp_md },
        self.hex_widget,
        VerticalSpan:new{ width = sp_md },
        controls_row,
    }

    self[1] = FrameContainer:new{
        width = sw,
        height = sh,
        bordersize = 0,
        padding_left = pad_h,
        padding_right = pad_h,
        padding_top = pad_top,
        padding_bottom = pad_bottom,
        background = Blitbuffer.COLOR_WHITE,
        main_col,
    }
end

function GameWidget:_refreshUI()
    self:_buildUI()
    UIManager:setDirty(self, function()
        return "ui", self.dimen
    end)
end

function GameWidget:onLetterTapped(letter)
    if not self.puzzle or self.puzzle.finished then return end
    if LangRules.utf8Len(self.current_input) >= 18 then
        return
    end
    self.current_input = self.current_input .. letter
    self.feedback_text = ""
    self:_refreshUI()
end

function GameWidget:onDeleteLetter()
    if self.puzzle and self.puzzle.finished then return end
    if self.current_input == "" then return end
    local chars = LangRules.utf8Chars(self.current_input)
    table.remove(chars)
    self.current_input = table.concat(chars)
    self.feedback_text = ""
    self:_refreshUI()
end

function GameWidget:onClearInput()
    if self.current_input == "" then return end
    self.current_input = ""
    self.feedback_text = ""
    self:_refreshUI()
end

function GameWidget:onShuffleLetters()
    if not self.puzzle or self.puzzle.finished then return end
    Puzzle.shuffleOuter(self.puzzle)
    if self.plugin then
        self.plugin:savePuzzle(self.game_lang, Puzzle.serialize(self.puzzle))
    end
    self:_refreshUI()
end

function GameWidget:onSubmitWord()
    if not self.puzzle or self.puzzle.finished or self.current_input == "" then
        return
    end

    local status, pts, is_pangram = Puzzle.submitWord(self.puzzle, self.current_input)
    if status == "ok" then
        if is_pangram then
            self.feedback_text = string.format(self:t("msg_pangram"), pts)
        else
            self.feedback_text = string.format(self:t("msg_word_accepted"), pts)
        end
        self.current_input = ""
        if self.plugin then
            self.plugin:savePuzzle(self.game_lang, Puzzle.serialize(self.puzzle))
        end
    elseif status == "too_short" then
        self.feedback_text = self:t("err_too_short")
        self.current_input = ""
    elseif status == "missing_center" then
        self.feedback_text = self:t("err_missing_center")
        self.current_input = ""
    elseif status == "already_found" then
        self.feedback_text = self:t("err_already_found")
        self.current_input = ""
    else
        self.feedback_text = self:t("err_not_in_list")
        self.current_input = ""
    end

    self:_refreshUI()
end

function GameWidget:_showWordDefinition(word)
    local def = Dictionary.lookupDefinition(word, self.game_lang)
    local text = def and (word .. "\n\n" .. def) or (word .. "\n\n" .. self:t("definition_not_found"))
    UIManager:show(InfoMessage:new{
        text = text,
    })
end

function GameWidget:showFoundWordsMenu()
    if not self.puzzle then return end
    local items = {}
    for _, w in ipairs(self.puzzle.found_list) do
        local entry = self.puzzle.valid_words[w]
        local suffix = entry and entry.is_pangram and " ★" or ""
        local pts = entry and entry.points or 0
        items[#items + 1] = {
            text = string.format("%s%s (%d %s)", w, suffix, pts, self:t("points_short")),
            callback = function()
                self:_showWordDefinition(w)
            end,
        }
    end
    if #items == 0 then
        UIManager:show(InfoMessage:new{
            text = self:t("found_words_empty"),
            timeout = 2,
        })
        return
    end
    UIManager:show(Menu:new{
        title = string.format(self:t("found_words_title"), #items),
        item_table = items,
    })
end

function GameWidget:onShowAnswersPrompt()
    if not self.puzzle then return end
    UIManager:show(ConfirmBox:new{
        text = string.format(self:t("answers_confirm"), self.puzzle.total_words),
        ok_callback = function()
            self.puzzle.finished = true
            self.current_input = ""
            self.feedback_text = self:t("msg_game_finished")
            if self.plugin then
                self.plugin:savePuzzle(self.game_lang, Puzzle.serialize(self.puzzle))
            end
            self:_refreshUI()
            self:showAllAnswersMenu()
        end,
    })
end

function GameWidget:showAllAnswersMenu()
    if not self.puzzle then return end
    local words = {}
    for w in pairs(self.puzzle.valid_words) do
        words[#words + 1] = w
    end
    table.sort(words)

    local items = {}
    for _, w in ipairs(words) do
        local entry = self.puzzle.valid_words[w]
        local found_mark = self.puzzle.found_words[w] and "✓ " or "   "
        local pangram_mark = entry.is_pangram and " ★" or ""
        items[#items + 1] = {
            text = string.format("%s%s%s (%d)", found_mark, w, pangram_mark, entry.points),
            callback = function()
                self:_showWordDefinition(w)
            end,
        }
    end

    UIManager:show(Menu:new{
        title = string.format(self:t("answers_title"), #self.puzzle.found_list, self.puzzle.total_words),
        item_table = items,
    })
end

function GameWidget:_getHiveSizeLabel()
    if self.hive_size == "small" then
        return self:t("size_small")
    elseif self.hive_size == "large" then
        return self:t("size_large")
    end
    return self:t("size_medium")
end

function GameWidget:showSettingsMenu()
    local menu
    local items = {
        {
            text = string.format("%s: %s", self:t("setting_ui_lang"), Locale.getLanguageName(self.ui_lang)),
            callback = function()
                UIManager:close(menu)
                self:showUILanguageMenu()
            end,
        },
        {
            text = string.format("%s: %s", self:t("setting_game_lang"), Locale.getLanguageName(self.game_lang)),
            callback = function()
                UIManager:close(menu)
                self:showGameLanguageMenu()
            end,
        },
        {
            text = string.format("%s: %s", self:t("setting_hive_size"), self:_getHiveSizeLabel()),
            callback = function()
                UIManager:close(menu)
                self:showHiveSizeMenu()
            end,
        },
        {
            text = self:t("setting_dicts"),
            callback = function()
                UIManager:close(menu)
                self:showDictionarySelectorMenu()
            end,
        },
        {
            text = self:t("setting_new_puzzle"),
            callback = function()
                UIManager:close(menu)
                self:confirmNewPuzzle()
            end,
        },
        {
            text = self:t("setting_rebuild_cache"),
            callback = function()
                UIManager:close(menu)
                self:_runWithLoading(function()
                    self:_ensurePuzzleLoaded(false, true)
                    self.feedback_text = self:t("dict_cache_rebuilt")
                end)
            end,
        },
        {
            text = self:t("setting_how_to_play"),
            callback = function()
                UIManager:close(menu)
                UIManager:show(InfoMessage:new{
                    text = self:t("how_to_play_text"),
                })
            end,
        },
    }

    menu = Menu:new{
        title = self:t("settings_title"),
        item_table = items,
    }
    UIManager:show(menu)
end

function GameWidget:showHiveSizeMenu()
    local menu
    local sizes = {
        { key = "small",  label = self:t("size_small") },
        { key = "medium", label = self:t("size_medium") },
        { key = "large",  label = self:t("size_large") },
    }
    local items = {}
    for _, s in ipairs(sizes) do
        local mark = (s.key == self.hive_size) and "✓ " or "   "
        items[#items + 1] = {
            text = mark .. s.label,
            callback = function()
                UIManager:close(menu)
                self.hive_size = s.key
                if self.plugin then
                    self.plugin:setHiveSize(s.key)
                end
                self:_refreshUI()
            end,
        }
    end
    menu = Menu:new{
        title = self:t("setting_hive_size"),
        item_table = items,
    }
    UIManager:show(menu)
end

function GameWidget:showUILanguageMenu()
    local menu
    local items = {}
    for _, lang in ipairs(Locale.SUPPORTED_UI_LANGUAGES) do
        local mark = (lang.code == self.ui_lang) and "✓ " or "   "
        items[#items + 1] = {
            text = mark .. lang.name,
            callback = function()
                UIManager:close(menu)
                self.ui_lang = lang.code
                if self.plugin then
                    self.plugin:setUILang(lang.code)
                end
                if self.puzzle and self.puzzle.finished then
                    self.feedback_text = self:t("msg_game_finished")
                end
                self:_refreshUI()
            end,
        }
    end
    menu = Menu:new{
        title = self:t("setting_ui_lang"),
        item_table = items,
    }
    UIManager:show(menu)
end

function GameWidget:showGameLanguageMenu()
    local menu
    local items = {}
    for _, lang in ipairs(Locale.SUPPORTED_GAME_LANGUAGES) do
        local mark = (lang.code == self.game_lang) and "✓ " or "   "
        items[#items + 1] = {
            text = mark .. lang.name,
            callback = function()
                UIManager:close(menu)
                if lang.code ~= self.game_lang then
                    self.game_lang = lang.code
                    if self.plugin then
                        self.plugin:setGameLang(lang.code)
                        self.selected_dicts = self.plugin:getSelectedDicts(lang.code)
                    end
                    self.current_input = ""
                    self:_runWithLoading(function()
                        self:_ensurePuzzleLoaded(false, false)
                        if self.puzzle and self.puzzle.finished then
                            self.feedback_text = self:t("msg_game_finished")
                        else
                            self.feedback_text = self.puzzle
                                and string.format(self:t("msg_puzzle_ready"), self.puzzle.total_words)
                                or self:t("msg_no_puzzle")
                        end
                    end)
                end
            end,
        }
    end
    menu = Menu:new{
        title = self:t("setting_game_lang"),
        item_table = items,
    }
    UIManager:show(menu)
end

function GameWidget:showDictionarySelectorMenu()
    local all_dicts = Dictionary.listInstalledDictionaries()
    local current_sel = self.selected_dicts or {}
    local is_auto = (next(current_sel) == nil)
    local menu

    local list = {
        {
            text = (is_auto and "✓ " or "   ") .. self:t("dict_all_auto"),
            callback = function()
                self.selected_dicts = {}
                if self.plugin then
                    self.plugin:setSelectedDicts(self.game_lang, {})
                end
                UIManager:close(menu)
                self.current_input = ""
                self:_runWithLoading(function()
                    self:_ensurePuzzleLoaded(true, false)
                    self.feedback_text = self.puzzle
                        and string.format(self:t("msg_puzzle_ready"), self.puzzle.total_words)
                        or self:t("msg_no_puzzle")
                end)
            end,
        },
    }
    for _, d in ipairs(all_dicts) do
        local checked = current_sel[d.id] == true
        list[#list + 1] = {
            text = string.format("%s%s (%d)", checked and "✓ " or "   ", d.bookname, d.wordcount or 0),
            callback = function()
                if current_sel[d.id] then
                    current_sel[d.id] = nil
                else
                    current_sel[d.id] = true
                end
                self.selected_dicts = current_sel
                if self.plugin then
                    self.plugin:setSelectedDicts(self.game_lang, current_sel)
                end
                UIManager:close(menu)
                self.current_input = ""
                self:_runWithLoading(function()
                    self:_ensurePuzzleLoaded(true, false)
                    self.feedback_text = self.puzzle
                        and string.format(self:t("msg_puzzle_ready"), self.puzzle.total_words)
                        or self:t("msg_no_puzzle")
                end)
            end,
        }
    end

    menu = Menu:new{
        title = self:t("dict_select_title"),
        item_table = list,
    }
    UIManager:show(menu)
end

function GameWidget:confirmNewPuzzle()
    if self.puzzle and not self.puzzle.finished and #self.puzzle.found_list > 0 then
        UIManager:show(ConfirmBox:new{
            text = self:t("new_game_confirm"),
            ok_callback = function()
                self.current_input = ""
                self:_runWithLoading(function()
                    self:_ensurePuzzleLoaded(true, false)
                    self.feedback_text = self.puzzle
                        and string.format(self:t("msg_puzzle_ready"), self.puzzle.total_words)
                        or self:t("msg_no_puzzle")
                end)
            end,
        })
    else
        self.current_input = ""
        self:_runWithLoading(function()
            self:_ensurePuzzleLoaded(true, false)
            self.feedback_text = self.puzzle
                and string.format(self:t("msg_puzzle_ready"), self.puzzle.total_words)
                or self:t("msg_no_puzzle")
        end)
    end
end

function GameWidget:onClose()
    if self.puzzle and self.plugin then
        self.plugin:savePuzzle(self.game_lang, Puzzle.serialize(self.puzzle))
    end
    UIManager:close(self)
    UIManager:setDirty("all", "full")
    return true
end

return GameWidget
