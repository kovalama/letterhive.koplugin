-- Custom 7-hexagon honeycomb widget for Letter Hive
-- Draws 1 center hexagon + 6 surrounding hexagons using fast scanline paintRect
-- and supports configurable scale_factor.

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local Font = require("ui/font")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local RenderText = require("ui/rendertext")
local Screen = Device.screen

local HexHiveWidget = InputContainer:extend{
    width = nil,
    height = nil,
    scale_factor = 0.72, -- "small" = 0.56, "medium" = 0.72, "large" = 0.90
    center_letter = "A",
    outer_letters = { "B", "C", "D", "E", "F", "G" },
    on_letter_tap = nil,
}

local SQRT3 = math.sqrt(3)

local function fillPointyHex(bb, cx, cy, r, color)
    local min_y = math.floor(cy - r)
    local max_y = math.ceil(cy + r)
    local half_r = r * 0.5
    local max_hw = r * SQRT3 * 0.5

    for y = min_y, max_y do
        local dy = math.abs(y - cy)
        if dy <= r then
            local hw
            if dy <= half_r then
                hw = max_hw
            else
                hw = SQRT3 * (r - dy)
            end
            local x1 = math.floor(cx - hw + 0.5)
            local x2 = math.floor(cx + hw + 0.5)
            if x2 > x1 then
                bb:paintRect(x1, y, x2 - x1, 1, color)
            end
        end
    end
end

function HexHiveWidget:init()
    self.dimen = Geom:new{
        x = 0,
        y = 0,
        w = self.width or math.floor(Screen:getWidth() * 0.88),
        h = self.height or math.floor(Screen:getHeight() * 0.44),
    }

    self.ges_events = {
        Tap = {
            GestureRange:new{
                ges = "tap",
                range = function() return self.dimen end,
            },
        },
    }

    self:_computeGeometry()
end

function HexHiveWidget:_computeGeometry()
    local w = self.dimen.w
    local h = self.dimen.h
    local scale = self.scale_factor or 0.72

    local r_by_w = w / (3 * SQRT3 + 0.6)
    local r_by_h = h / 5.3
    local base_r = math.min(r_by_w, r_by_h)
    self.hex_r = math.max(Screen:scaleBySize(22), math.floor(base_r * scale))
    self.hex_gap = math.max(Screen:scaleBySize(3), math.floor(self.hex_r * 0.14))
    self.border_w = math.max(2, math.floor(self.hex_r * 0.05))

    local d = SQRT3 * self.hex_r + self.hex_gap
    local dx = d * 0.5
    local dy = d * SQRT3 * 0.5

    self.cell_offsets = {
        { idx = 0, dx = 0,   dy = 0,   is_center = true },  -- Center
        { idx = 1, dx = -dx, dy = -dy, is_center = false }, -- Top-left
        { idx = 2, dx = dx,  dy = -dy, is_center = false }, -- Top-right
        { idx = 3, dx = -d,  dy = 0,   is_center = false }, -- Left
        { idx = 4, dx = d,   dy = 0,   is_center = false }, -- Right
        { idx = 5, dx = -dx, dy = dy,  is_center = false }, -- Bottom-left
        { idx = 6, dx = dx,  dy = dy,  is_center = false }, -- Bottom-right
    }

    local font_size = math.max(16, math.floor(self.hex_r * 0.60))
    self.letter_face = Font:getFace("cfont", font_size)
end

function HexHiveWidget:setLetters(center_letter, outer_letters)
    self.center_letter = center_letter
    self.outer_letters = outer_letters
end

function HexHiveWidget:getSize()
    return self.dimen
end

function HexHiveWidget:paintTo(bb, x, y)
    self.dimen.x = x
    self.dimen.y = y

    local w_cx = x + math.floor(self.dimen.w / 2)
    local w_cy = y + math.floor(self.dimen.h / 2)

    local is_color = Device:hasColorScreen()
    local border_color = Blitbuffer.COLOR_BLACK
    local center_fill = is_color and Blitbuffer.colorFromString("#F7DA21") or Blitbuffer.COLOR_GRAY_4
    local center_text = is_color and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_WHITE
    local outer_fill = Blitbuffer.COLOR_GRAY_E
    local outer_text = Blitbuffer.COLOR_BLACK

    for _, cell in ipairs(self.cell_offsets) do
        local cx = w_cx + cell.dx
        local cy = w_cy + cell.dy
        local fill = cell.is_center and center_fill or outer_fill
        local tcolor = cell.is_center and center_text or outer_text
        local letter = cell.is_center and self.center_letter or (self.outer_letters[cell.idx] or "")

        fillPointyHex(bb, cx, cy, self.hex_r, border_color)
        fillPointyHex(bb, cx, cy, self.hex_r - self.border_w, fill)

        if letter ~= "" then
            local metrics = RenderText:sizeUtf8Text(0, self.dimen.w, self.letter_face, letter, true, true)
            local tx = math.floor(cx - metrics.x / 2)
            local ty = math.floor(cy + (metrics.y_top - metrics.y_bottom) / 2)
            RenderText:renderUtf8Text(bb, tx, ty, self.letter_face, letter, true, true, tcolor)
        end
    end
end

function HexHiveWidget:onTap(_, ges)
    if not ges or not ges.pos then
        return false
    end
    local w_cx = self.dimen.x + math.floor(self.dimen.w / 2)
    local w_cy = self.dimen.y + math.floor(self.dimen.h / 2)
    local hit_r = self.hex_r * 0.90
    local hit_r2 = hit_r * hit_r

    for _, cell in ipairs(self.cell_offsets) do
        local cx = w_cx + cell.dx
        local cy = w_cy + cell.dy
        local dx = ges.pos.x - cx
        local dy = ges.pos.y - cy
        if (dx * dx + dy * dy) <= hit_r2 then
            local letter = cell.is_center and self.center_letter or self.outer_letters[cell.idx]
            if letter and letter ~= "" and self.on_letter_tap then
                self.on_letter_tap(letter)
            end
            return true
        end
    end
    return false
end

return HexHiveWidget
