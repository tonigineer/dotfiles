# Windows: three open and tile, the layout changes and comes back, one floats
# and is pinned, and the scratchpad comes over them.

terminal info --hold fastfetch
pause 1
# btop wants 80 columns and 24 rows, and half the stack beside the master has
# 73 and 22 of them at kitty.conf's font size.
terminal monitor -o font_size=9 btop
pause 1
run zeditor -n "$REPO"
pause 1.5
key "SUPER + S"
pause 1.5
key "SUPER + S"
pause 1
key "SUPER + F"
pause 1.5
key "SUPER + P"
pause 1.5
key "SUPER + space"
pause 1.5
key "SUPER + space"
pause 1
