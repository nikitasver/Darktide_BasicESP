local UIFonts = require("scripts/managers/ui/ui_fonts")

local Drawer = {}

local function ensure_color(c)
    if type(c) == "table" then
        return Color(c[1], c[2], c[3], c[4])
    end
    return c
end

local function get_font(font_type)
    local font_data = UIFonts.data_by_type(font_type or "arial")
    return font_data and font_data.path or "fonts/fonts_arial/fonts_arial_16"
end

function Drawer.draw_box(gui, x, y, w, h, color, thickness)
    thickness = thickness or 2
    Drawer.draw_filled_box(gui, x, y, w, thickness, color)
    Drawer.draw_filled_box(gui, x, y + h - thickness, w, thickness, color)
    Drawer.draw_filled_box(gui, x, y + thickness, thickness, h - thickness * 2, color)
    Drawer.draw_filled_box(gui, x + w - thickness, y + thickness, thickness, h - thickness * 2, color)
end

function Drawer.draw_filled_box(gui, x, y, w, h, color)
    Gui.rect(gui, Vector3(x, y, 0), Vector3(w, h, 0), ensure_color(color))
end

function Drawer.draw_centered_text(gui, x, y, text, color, font_size, font_type)
    font_size = font_size or 16
    local font = get_font(font_type)
    local c = ensure_color(color)
    local min, max = Gui.text_extents(gui, text, font, font_size)
    local tw = max and (max.x - min.x) or 0
    Gui.slug_text(gui, text, font, font_size, Vector3(x - tw * 0.5, y, 0), nil, c)
end

function Drawer.draw_line(gui, x1, y1, x2, y2, color, thickness)
    thickness = thickness or 2
    local xd = x2 - x1
    local yd = y2 - y1
    local angle = -math.atan2(yd, xd)
    local len = math.sqrt(xd * xd + yd * yd)
    local size = Vector2(len, thickness)
    local transform = Rotation2D(Vector2(x1, y1), angle)
    Gui.rect_3d(gui, transform, Vector2(0, 0), 0, size, ensure_color(color))
end

function Drawer.draw_health_bar(gui, x, y, w, h, health_pct)
    Gui.rect(gui, Vector3(x, y, 0), Vector3(w, h, 0), Color(160, 0, 0, 0))
    if health_pct > 0 then
        Gui.rect(gui, Vector3(x, y, 0), Vector3(w * math.min(health_pct, 1), h, 0), Color(255, 50, 200, 50))
    end
end

return Drawer