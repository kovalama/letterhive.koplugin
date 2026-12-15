-- Letter Hive KOReader plugin entry point

local DataStorage = require("datastorage")
local Dispatcher = require("dispatcher")
local InfoMessage = require("ui/widget/infomessage")
local LuaSettings = require("luasettings")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("gettext")

local LetterHive = WidgetContainer:extend{
    name = "letterhive",
    is_doc_only = false,
}

function LetterHive:init()
    self.settings_file = DataStorage:getSettingsDir() .. "/letterhive.lua"
    self.settings = LuaSettings:open(self.settings_file)

    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end

function LetterHive:onDispatcherRegisterActions()
    Dispatcher:registerAction("letterhive_open", {
        category = "none",
        event = "OpenLetterHive",
        title = _("Letter Hive"),
        general = true,
    })
end

function LetterHive:addToMainMenu(menu_items)
    menu_items.letterhive = {
        text = _("Letter Hive"),
        sorting_hint = "more_tools",
        callback = function()
            self:onOpenLetterHive()
        end,
    }
end

function LetterHive:onOpenLetterHive()
    local ok, GameWidget = pcall(require, "letterhive.gamewidget")
    if not ok then
        logger.err("LetterHive: failed to load gamewidget:", GameWidget)
        UIManager:show(InfoMessage:new{
            text = "Letter Hive failed to load: " .. tostring(GameWidget),
        })
        return true
    end
    local widget = GameWidget:new{
        plugin = self,
    }
    UIManager:show(widget)
    return true
end

function LetterHive:getUILang()
    return self.settings:readSetting("ui_lang") or "en"
end

function LetterHive:setUILang(lang)
    self.settings:saveSetting("ui_lang", lang)
    self.settings:flush()
end

function LetterHive:getGameLang()
    return self.settings:readSetting("game_lang") or "en"
end

function LetterHive:setGameLang(lang)
    self.settings:saveSetting("game_lang", lang)
    self.settings:flush()
end

function LetterHive:getHiveSize()
    return self.settings:readSetting("hive_size") or "medium"
end

function LetterHive:setHiveSize(size_key)
    self.settings:saveSetting("hive_size", size_key)
    self.settings:flush()
end

function LetterHive:getSelectedDicts(lang)
    local map = self.settings:readSetting("selected_dicts") or {}
    return map[lang] or {}
end

function LetterHive:setSelectedDicts(lang, dict_ids)
    local map = self.settings:readSetting("selected_dicts") or {}
    map[lang] = dict_ids
    self.settings:saveSetting("selected_dicts", map)
    self.settings:flush()
end

function LetterHive:getSavedPuzzle(lang)
    local puzzles = self.settings:readSetting("saved_puzzles") or {}
    return puzzles[lang]
end

function LetterHive:savePuzzle(lang, state)
    local puzzles = self.settings:readSetting("saved_puzzles") or {}
    puzzles[lang] = state
    self.settings:saveSetting("saved_puzzles", puzzles)
    self.settings:flush()
end

return LetterHive
