# Extras: another tonish profile and back, the glass look, and the DVD bounce
# over cmatrix as the background.

terminal info --hold fastfetch
# btop wants 80 columns, which the master's half only just has at kitty.conf's
# font size.
terminal monitor -o font_size=10 btop
pause 0.5
key "SUPER + SHIFT + semicolon"
pause 0.5
type "profile Island"
pause 0.6
enter
pause 1.5
key "SUPER + SHIFT + semicolon"
pause 0.5
type "profile $RECORD_PROFILE"
pause 0.6
enter
pause 0.8
key "SUPER + F6"
pause 1.2
key "SUPER + F6"
pause 0.5
key "CTRL + ALT + M"
pause 0.8
key "SUPER + F3"
pause 2
key "SUPER + F3"
key "CTRL + ALT + M"
pause 0.5
