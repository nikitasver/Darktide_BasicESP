return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`Darktide_BasicESP` mod requires the Darktide Mod Framework!")
        new_mod("Darktide_BasicESP", {
            mod_script       = [[Darktide_BasicESP/scripts/mods/Darktide_BasicESP/Darktide_BasicESP]],
            mod_data         = [[Darktide_BasicESP/scripts/mods/Darktide_BasicESP/Darktide_BasicESP_data]],
            mod_localization = [[Darktide_BasicESP/scripts/mods/Darktide_BasicESP/Darktide_BasicESP_localization]],
        })
    end,
    packages = {},
}