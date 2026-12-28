# Colours follow the wallpaper: with the scheme skwd-wall makes, tonish, kitty
# and Zed take their colours from each wallpaper as it is set.

terminal info --hold fastfetch
pause 0.5
run zeditor -n "$REPO"
pause 1
key "SUPER + SHIFT + semicolon"
pause 0.6
type "scheme skwd-wall"
pause 0.8
enter
pause 2
wall "${RECORD_WALLPAPER_KEYS[0]}"
pause 4.5
wall "${RECORD_WALLPAPER_KEYS[1]}"
pause 4.5
