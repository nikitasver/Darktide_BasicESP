local mod                = get_mod("Darktide_BasicESP")
local UIScenegraph       = require("scripts/managers/ui/ui_scenegraph")
local Drawer             = mod:io_dofile("Darktide_BasicESP/scripts/mods/Darktide_BasicESP/Darktide_BasicESPDrawer")

--[[
=== Target / Breed object structure ===

Each enemy unit has a `unit_data_system` extension that exposes its `breed` object.
The breed object is defined in `scripts/settings/breed/breeds/*/*_breed.lua`.
Key fields used by this mod:

  breed.name           -- internal id string, e.g. "renegade_sniper"
  breed.display_name   -- locale key, e.g. "loc_breed_display_name_renegade_sniper"
                         → pass through Localize() to get "Scab Sniper"
  breed.base_height    -- float, model height in meters, e.g. 2.0
  breed.tags           -- table of boolean flags, e.g.:
                         {
                             minion  = true,
                             sniper  = true,
                             special = true,
                         }
  breed.is_boss        -- boolean, true for monster-type bosses

Common tag flags found on breeds:
  .minion   – any enemy minion
  .special  – special enemy (sniper, trapper, flamer, bomber, hound, etc.)
  .elite    – elite enemy (rager, mauler, shotgunner, gunner, bulwark, crusher, reaper)
  .captain  – captain/boss with dialogues
  .monster  – monster boss (beast of nurgle, chaos spawn, plague ogryn, daemonhost)
  .disabler – special that disables players (hound, trapper)
  .sniper   – ranged special with sniper rifle

Classification priority used by this mod:
  1. .elite  + .captain   → Captain
  2. .elite               → Elite
  3. .special + .disabler → Disabler
  4. .special + .sniper   → Sniper
  5. .special             → Special
  6. .monster             → Monster
  7. (no match)           → All Enemy

To get the human-readable name from a breed:
  local name = Localize(breed.display_name)
--]]

local ENEMY_CLASS = {
    CAPTAIN   = { name = "Captain",   color = { 200, 180, 0,   255 }, box_color = { 200, 180, 0,   255 }, height = 2.2, setting = "show_captain" },
    ELITE     = { name = "Elite",     color = { 200, 255, 215, 0   }, box_color = { 200, 255, 215, 0   }, height = 2.0, setting = "show_elite" },
    DISABLER  = { name = "Disabler",  color = { 200, 255, 0,   180 }, box_color = { 200, 255, 0,   180 }, height = 1.5, setting = "show_disabler" },
    SNIPER    = { name = "Sniper",    color = { 200, 255, 180, 0   }, box_color = { 200, 255, 180, 0   }, height = 1.8, setting = "show_sniper" },
    SPECIAL   = { name = "Special",   color = { 200, 255, 50,  50  }, box_color = { 200, 255, 50,  50  }, height = 1.8, setting = "show_special" },
    MONSTER   = { name = "Monster",   color = { 200, 140, 0,   255 }, box_color = { 200, 140, 0,   255 }, height = 2.8, setting = "show_monster" },
    ALL_ENEMY = { name = "Enemy",     color = { 150, 180, 180, 180 }, box_color = { 150, 180, 180, 180 }, height = 1.8, setting = "show_all_enemy" },
}

local function classify_by_tags(tags)
    if not tags then return ENEMY_CLASS.ALL_ENEMY end
    if tags.elite then
        return tags.captain and ENEMY_CLASS.CAPTAIN or ENEMY_CLASS.ELITE
    end
    if tags.special then
        if tags.disabler then return ENEMY_CLASS.DISABLER end
        if tags.sniper then return ENEMY_CLASS.SNIPER end
        return ENEMY_CLASS.SPECIAL
    end
    if tags.monster then return ENEMY_CLASS.MONSTER end
    return ENEMY_CLASS.ALL_ENEMY
end

local unit_data_map      = {}
local tracked_list       = {}
local tracked_count      = 0

mod.enabled              = true

local show_captain       = true
local show_elite         = true
local show_disabler      = true
local show_sniper        = true
local show_special       = true
local show_monster       = true
local show_all_enemy     = false
local enable_esp_boxes   = true
local enable_nameplates  = true
local enable_lines       = false
local enable_health_bars = true
local max_distance       = 80
local box_thickness      = 3
local name_font_size     = 14
local hp_bar_height      = 3

local screen_center_x    = 960
local screen_center_y    = 540

local function refresh_settings()
    show_captain       = mod:get("show_captain")
    show_elite         = mod:get("show_elite")
    show_disabler      = mod:get("show_disabler")
    show_sniper        = mod:get("show_sniper")
    show_special       = mod:get("show_special")
    show_monster       = mod:get("show_monster")
    show_all_enemy     = mod:get("show_all_enemy")
    enable_esp_boxes   = mod:get("enable_esp_boxes")
    enable_nameplates  = mod:get("enable_nameplates")
    enable_lines       = mod:get("enable_lines")
    enable_health_bars = mod:get("enable_health_bars")
    max_distance       = mod:get("max_distance")
    box_thickness      = mod:get("box_thickness")
    name_font_size     = mod:get("name_font_size")
    hp_bar_height      = mod:get("hp_bar_height")
end

local function add_tracked(unit, data)
    if not tracked_list[unit] then
        tracked_count = tracked_count + 1
    end
    tracked_list[unit] = data
    unit_data_map[unit] = data
end

local function remove_tracked(unit)
    if tracked_list[unit] then
        tracked_list[unit] = nil
        tracked_count = math.max(tracked_count - 1, 0)
    end
end

local function draw_esp_for_unit(gui, camera, unit, data, screen_offset_x, screen_offset_y, ppos, camera_forward)
    if not HEALTH_ALIVE[unit] then
        remove_tracked(unit)
        return
    end

    local epos = Unit.world_position(unit, 1)
    if not epos then return end

    local in_frustum = Camera.inside_frustum(camera, epos) > 0
    local dist = Vector3.distance(epos, ppos)
    if dist > max_distance then return end

    local dir_to_target = epos - ppos
    local is_behind = Vector3.dot(camera_forward, dir_to_target) < 0

    if not in_frustum then
        if enable_lines then
            local screen_pos = Camera.world_to_screen(camera, epos)
            if screen_pos then
                local tx = screen_pos.x - screen_offset_x
                local ty = screen_pos.y - screen_offset_y
                if is_behind then
                    local camera_left = Vector3.cross(camera_forward, Vector3.up())
                    local left_dot = Vector3.dot(camera_left, dir_to_target)
                    if left_dot > 0 then
                        tx = 0
                    else
                        tx = screen_center_x * 2
                    end
                end
                tx = math.max(0, math.min(tx, screen_center_x * 2))
                ty = math.max(0, math.min(ty, screen_center_y * 2))
                Drawer.draw_line(gui, screen_center_x, screen_center_y, tx, ty, data.box_color, 1)
            end
        end
        return
    end

    local ez = epos.z
    local top_pos = Vector3(epos.x, epos.y, ez + data.height)
    local bot_pos = Vector3(epos.x, epos.y, ez + 0.05)
    local screen_top = Camera.world_to_screen(camera, top_pos)
    local screen_bot = Camera.world_to_screen(camera, bot_pos)
    if not screen_top or not screen_bot then return end

    local sx_top = screen_top.x - screen_offset_x
    local sy_top = screen_top.y - screen_offset_y
    local sx_bot = screen_bot.x - screen_offset_x
    local sy_bot = screen_bot.y - screen_offset_y

    local box_top = math.min(sy_top, sy_bot)
    local box_bot = math.max(sy_top, sy_bot)
    local box_height = box_bot - box_top
    if box_height < 4 then return end

    local box_width = box_height * 0.6
    local box_left = (sx_top + sx_bot) * 0.5 - box_width * 0.5

    if enable_esp_boxes then
        Drawer.draw_box(gui, box_left, box_top, box_width, box_height, data.box_color, box_thickness)
    end

    if enable_health_bars then
        local health_ext = ScriptUnit.has_extension(unit, "health_system")
        if health_ext then
            local ok, hp, max_hp = pcall(function()
                return health_ext:current_health(), health_ext:max_health()
            end)
            if ok and max_hp > 0 then
                Drawer.draw_health_bar(gui, box_left, box_bot + 2, box_width, hp_bar_height, hp / max_hp)
            end
        end
    end

    if enable_nameplates then
        local floor_dist = math.floor(dist)
        if floor_dist ~= data._last_dist then
            data._last_dist = floor_dist
            data._label = data.name .. " " .. floor_dist .. "m"
        end
        if data._label then
            Drawer.draw_centered_text(gui, box_left + box_width * 0.5, box_top - name_font_size - 2, data._label,
                data.color, name_font_size)
        end
    end

    if enable_lines then
        Drawer.draw_line(gui, screen_center_x, screen_center_y, box_left + box_width * 0.5, box_top + box_height * 0.5,
            data.box_color, 1)
    end
end

local function class_enabled(class_data)
    local s = class_data.setting
    if s == "show_captain" then return show_captain
    elseif s == "show_elite" then return show_elite
    elseif s == "show_disabler" then return show_disabler
    elseif s == "show_sniper" then return show_sniper
    elseif s == "show_special" then return show_special
    elseif s == "show_monster" then return show_monster
    elseif s == "show_all_enemy" then return show_all_enemy end
    return true
end

local function rescan_tracked()
    for unit, data in pairs(unit_data_map) do
        local alive = HEALTH_ALIVE and HEALTH_ALIVE[unit]
        local enabled = class_enabled(data)
        local tracked = tracked_list[unit] ~= nil
        if tracked and (not alive or not enabled) then
            remove_tracked(unit)
        elseif not tracked and alive and enabled then
            add_tracked(unit, data)
        end
    end
end

local function add_esp_for_unit(unit)
    local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
    if not unit_data then return end
    local breed = unit_data:breed()
    if not breed then return end
    local tags = breed.tags
    local class = classify_by_tags(tags)
    if not class_enabled(class) then return end
    local data = table.clone(class)
    data.name = breed.display_name and Localize(breed.display_name) or data.name
    if breed.base_height and breed.base_height > 0 then
        data.height = breed.base_height
    end
    data.breed = breed
    add_tracked(unit, data)
end

mod.toggle_esp = function()
    mod.enabled = not mod.enabled
    mod:echo("BasicESP: " .. (mod.enabled and "ON" or "OFF"))
    if not mod.enabled then
        table.clear(tracked_list)
        tracked_count = 0
    else
        rescan_tracked()
    end
end

mod.on_setting_changed = function(setting_id)
    if not mod.enabled then return end
    if not setting_id then return end
    refresh_settings()
    rescan_tracked()
end

mod:command("esp", "Toggle ESP", mod.toggle_esp)

mod:hook_safe("HudElementWorldMarkers", "_draw_markers",
    function(self, dt, t, input_service, ui_renderer, render_settings)
        if not mod.enabled then return end
        if tracked_count <= 0 then return end

        local camera = self:_get_camera()
        if not camera then return end

        local player = Managers.player and Managers.player:local_player(1)
        if not player or not player.player_unit or not ALIVE[player.player_unit] then return end
        local ppos = Unit.world_position(player.player_unit, 1)
        if not ppos then return end

        local rl = RESOLUTION_LOOKUP
        if rl then
            screen_center_x = rl.width * 0.5
            screen_center_y = rl.height * 0.5
        end

        local gui = ui_renderer.gui
        local scale = ui_renderer.scale
        local screen_offset_x, screen_offset_y = 0, 0
        if self._ui_scenegraph then
            local spos = UIScenegraph.world_position(self._ui_scenegraph, "screen", scale)
            screen_offset_x, screen_offset_y = Vector3.to_elements(spos)
        end

        local camera_forward = Quaternion.forward(Camera.local_rotation(camera))

        for unit, data in pairs(tracked_list) do
            draw_esp_for_unit(gui, camera, unit, data, screen_offset_x, screen_offset_y, ppos, camera_forward)
        end
    end)

mod:hook_safe("HealthExtension", "init", function(self, extension_init_context, unit)
    if not mod.enabled then return end
    add_esp_for_unit(unit)
end)

mod:hook_safe("HuskHealthExtension", "init", function(self, extension_init_context, unit)
    if not mod.enabled then return end
    add_esp_for_unit(unit)
end)

refresh_settings()
mod:echo("Darktide_BasicESP loaded. /esp to toggle.")