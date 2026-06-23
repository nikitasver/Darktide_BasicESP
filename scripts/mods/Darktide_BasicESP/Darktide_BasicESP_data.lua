local mod = get_mod("Darktide_BasicESP")
return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            { setting_id = "show_captain",     type = "checkbox", default_value = true,
              group = "enemy_classes", group_name = mod:localize("group_enemy_classes") },
            { setting_id = "show_elite",       type = "checkbox", default_value = true,
              group = "enemy_classes" },
            { setting_id = "show_disabler",    type = "checkbox", default_value = true,
              group = "enemy_classes" },
            { setting_id = "show_sniper",      type = "checkbox", default_value = true,
              group = "enemy_classes" },
            { setting_id = "show_special",     type = "checkbox", default_value = true,
              group = "enemy_classes" },
            { setting_id = "show_monster",     type = "checkbox", default_value = true,
              group = "enemy_classes" },
            { setting_id = "show_all_enemy",   type = "checkbox", default_value = false,
              group = "enemy_classes" },
            { setting_id = "enable_esp_boxes",   type = "checkbox", default_value = true },
            { setting_id = "enable_nameplates",  type = "checkbox", default_value = true },
            { setting_id = "enable_lines",       type = "checkbox", default_value = false },
            { setting_id = "enable_health_bars", type = "checkbox", default_value = true },
            { setting_id = "max_distance",       type = "numeric",  default_value = 80,  range = {10,200}, decimals_number = 0 },
            { setting_id = "box_thickness",      type = "numeric",  default_value = 3,  range = {1,5},    decimals_number = 0 },
            { setting_id = "name_font_size",     type = "numeric",  default_value = 14, range = {8,32},   decimals_number = 0 },
            { setting_id = "hp_bar_height",      type = "numeric",  default_value = 3,  range = {1,10},   decimals_number = 0 },
            { setting_id = "toggle_key",         type = "keybind",  keybind_trigger = "pressed", keybind_type = "function_call",
              default_value = {}, function_name = "toggle_esp" },
        }
    }
}