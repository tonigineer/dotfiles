--
-- conf/hosts/X13GEN5.lua
-- Host profile: ThinkPad X13 Gen 5 notebook
--

return {
    monitors = {
        notebook_main = {
            desc     = "AU Optronics 0x6693",
            mode     = "highres@highrr",
            position = "auto",
            scale    = "1.25",
            role     = "primary",
        },
    },
    -- PrtSc sits between right Alt and right Ctrl on this keyboard, where it
    -- is pressed by accident. SUPER + SHIFT + S still takes a screenshot.
    print_key = false,
    -- The default of 8 is too small to read on a 13-inch panel at scale 1.25.
    notification_font_size = 16,
    -- Intel graphics only, so conf/nvidia.lua neither looks for an Nvidia GPU
    -- nor warns at every start that there is none.
    nvidia = false,
}
