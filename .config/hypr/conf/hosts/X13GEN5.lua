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
}
