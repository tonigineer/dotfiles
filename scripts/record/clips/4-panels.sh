# Panels: the clock's and the system's, two notifications and the bell's
# panel, then the settings, with a switch turned from the command line.

msg clock open
pause 1.8
msg clock close
pause 0.4
msg system open
pause 1.8
msg system close
pause 0.4
# Do not disturb, which the recorder turns on, would keep the two quiet.
msg notifications dnd-off
msg notifications test
pause 1
msg notifications test
pause 1.5
msg notifications open
pause 2
msg notifications close
pause 0.4
msg settings open
pause 1.2
key "SUPER + SHIFT + semicolon"
pause 0.5
type "toggle widgets.capsule.show"
pause 0.6
enter
pause 1.5
